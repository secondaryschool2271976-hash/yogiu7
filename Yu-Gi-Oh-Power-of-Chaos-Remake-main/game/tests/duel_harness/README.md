# Headless duel harness (dev tool)

> **Read before quoting any `auto_dlg` flip result (2026-12-07, driver `211189c2`).** Of the 58 manifest cells: **EXERCISED 8,
> VACUOUS 35, NOT JUDGEABLE 15.** All 35 VACUOUS cells carry `AUTO_TIMEOUT`, and so do the cells where a dialog did open, so
> `AUTO_TIMEOUT` is a clock, not a verdict: those 35 are **unjudged**, not "the card has no prompt". Only a re-run at 600
> frames can tell them apart. The 600-frame run is complete and changed nothing: the same 34 cells open no dialog at 600 as at
> 200, and no cell's dialog count and no cell's verdict moved (entry 55). The 15 are a move to `--game=joey`, which both files
> already carry the keys for (entry 53). See entries 49, 52, 53, 54 and 55.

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

**Before you believe a red, import the tree once:** an unimported worktree boots a dead autoload and every
`class_name` reference fails, so run `bash tests/duel_harness/bootstrap_class_cache.sh <godot> game` (or just use
`run_scenarios.sh`, which now does it for you) before you read any verdict from that tree - entry 38.

`--data` is the folder that holds `common/bin/card_id.bin`, `card_intid.bin`, `card_prop.bin`,
`card_pack.bin` and `common/duel/yugi_image.bin` (in the bundled pack these live under `res://data/`).
Exit code is 1 if any `expect` check fails.

Exit code 3 means the run refused to start: another Godot process was alive when it launched. The log then
holds the process table and no `SPEED`/`elapsed`/`TRAILER` line, so there is nothing in it to quote as a pass,
a failure or a cost. Kill the other Godot and run again. A run that ends with a Godot it did not start still
prints its verdict, but its timing numbers are stamped `CONTENDED` (`== TIMING CONTENDED`, `SPEED TOTAL ...
| timing=CONTENDED`, `elapsed=... CONTENDED`, `TRAILER ... | timing=CONTENDED`) and may not be quoted as cost.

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
`expect_fail_ran=` counts the `expect_fail` scenarios that RAN - not the ones that failed. (`excluded=` is the
failed checks a control absorbed, `broken=` is a control that unexpectedly passed, which is a red of its own.)
**Logs dated before 2026-12-06 print `controls_fail=` for the same number**; it was renamed because a field
whose name reads as failures while it counts executions nearly cost a green its citation.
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
   - Where a Spell/Trap goes: in the scenario `field` array, at zone 5. A top-level `trap` key is in `KNOWN_KEYS`
     but is consumed only inside one specific act, so anywhere else it silently places nothing. Same shape as the
     field spell rule: a Field Spell goes at zone 10 (`fspell`), not in a monster zone.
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
   - An ACT key an act kind does not read is named and RED now, for the six keys measured on `attack_declare`
     (`ATTACK_DECLARE_UNREAD` in the driver): `expect_can`, `turn`, `turn_p`, `counters`, `zflag`, and the SCENARIO key
     `clear_engine_dialog`. The act prints `!! HARNESS: act kind attack_declare does not honour ... key 'X'` and the cell
     is a red: before this, a cell that declared one was green for a gate nobody set. The cells that prove it are in
     `ad_unread_keys.proof.txt` - a `.txt` on purpose, because the pre-flight walks every `*.json` in this directory and
     those cells red by design on a guarding driver. One key per commit, one cell per key.
   - Do not mirror an answer fix from one act kind to another without a control. The activate path's `auto_answer`
     trap does not exist on `attack_declare`: a 2509 cell that declares nothing still opens its ask with
     `auto_answer` at 0 (`PROMPT LEFT OPEN ... literal "Choose the target"`), so setting it to -1 changes nothing,
     and a pump added there grabs the ask mid-act and answers a target dialog as if it were a declare picker.
     Measured on 2509: it consumed `list_picks` where the cell had declared `answers`, and the state assertion still
     failed. A wrong answer delivered earlier is not progress.
   - Where the `auto_answer` flag actually reaches, counted 2026-12-06 over every `*.json` in this directory:
     73 declaration sites sit on act kinds with no own branch, so they fall through to the generic block and are
     honoured there (duel_harness.gd:7040-7044 sets `auto_answer = -1` when the act declares `answers` or
     `list_picks`); 4 sit on `p16_steps`, which has its own step loop (:5685-5690); 2 sit on `card_action`, which
     consumes a declared `answers` array itself (:3410-3421). Unhandled: 0. An act kind that returns before the
     generic block inherits nothing from this count and needs its own answer path, or a cell showing it needs none.
   - NAMED GAP, not fixed: `attack_declare` does not drive every card's attack-declaration effect to its choice.
     `kt_attack_declare_targeted_set_spell` and `kc_attack_declare_targeted_set_trap` (leg_all.json) and
     `kh_attack_declare_copy_chick_ignition_then_summon_red_eyes` (leg_kh.json) call
     `CustomEffectsMonsters1.on_attack_declare(eng, p, z, 1-p, dz)` and expect `p0.field.5 == 2655` / `2521` and
     `p0.field.0 == 81`. Neither log shows a prompt, a list window or a choice line before or after the act, so the
     effect never reaches its choice and their declared `answers`/`list_picks` can never be consumed: the two PUMP
     GAP guards per cell are a symptom, not the fault. Two candidate causes are eliminated by measurement:
     `auto_answer` is not the gate on this act (the 2509 control above), and there was no engine dialog to clear
     (honouring scenario `clear_engine_dialog` inside the branch changed nothing and its clearing line never
     printed). What is left is a card-effect question: does that direct hook call with those arguments reach the
     card's target selection at all. It belongs to whoever owns `on_attack_declare`, not to the harness.
   - A rig that taps a hand card by id and then clicks without reading the cursor action sets the card face-down
     instead of activating it: a hand Spell in Main Phase 1 offers Set (action 4) FIRST. The run returns rc=0 and
     measures the wrong action. Read the offered mask (`0xa1340a`) and the cursor action (bits 2-5 of `0xa13408`)
     and cycle to Activate before clicking. (Measured on the activate lane.)
   - The Yugi starter deck contains no Elemental HERO, so a HERO card that needs a HERO in the Deck legitimately
     reports `can_activate` false, and the fixture needs `deck_p`. (Measured on the activate lane.)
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

## The opening deal SHUFFLES `deck_only`, so deck position cannot keep a card out of a hand

Measured three times on driver 07914f8, seed 1234, same fixture shape (the Brain Controller cell):
- `deck_top [[2522]]`: 2522 in P0's opening hand, deck came out `[1,47,2523,81,34,552]`.
- 2522 last of a ten-card `deck_only` `[34,47,81,5,1,73,552,500,34,2522]`: 2522 STILL in hand
  (`[2523,5,34,34,500,2522]`), deck `[552,1,73,81,47]` - not a prefix of the declared list, with both
  copies of 47 and of 1 straddling the split.
- 2522 last of an eleven-card `deck_only`: 2522 still in hand, deck=6.
`_scenario()` only assembles the deck list (duel_harness.gd:1997-2001); nothing in the harness sets the draw
order. **A card's position in `deck_only` therefore says nothing about whether it is dealt**, and a cell that
needs a card to be in the deck when the act runs cannot get that from where it put it.

What does remove the dependence: `clear_hand: <p>` empties that player's hand at act time (duel_harness.gd:2695),
so whatever the deal drew is gone before the act, and declaring the card twice in `deck_only` leaves a copy in the
deck to be found. The Brain Controller cell uses that shape, with a control cell next to it that proves the hand
stays empty and the card stays in the deck when the effect does not search. Measured: before the act hand=[] and
deck=15, after hand=[2522] and deck=14.

## "PROMPT LEFT OPEN" means the cell was never told what to press - not that the card failed

An act that opens an activation prompt needs its answer in the cell (`answers: [1]` for "Activate the effect of
X?"), or the act ends with the dialog still open and the effect never resolves. Measured: the Brain Controller cell
without `answers` came back RED with `!! PROMPT LEFT OPEN ... "Activate the effect of Brain Controller?"` and an
empty hand, while the card itself was fine; with `answers: [1]` the same cell went GREEN and the card moved.
So a RED carrying PROMPT LEFT OPEN is a statement about the CELL, and today a reader cannot tell it from a card
that did not work. Recommendation (not implemented): the census should count cells that ended with a prompt open
as their own bucket, the way it counts `no_declared_claim`, so "the harness was not told what to press" stops
arriving as a card verdict.

## A red is a question about the CELL before it is a verdict about the card

Three separate ways a cell has been red tonight for a reason that was not the game, all measured, all in this file's
own history:
1. A MISSING ANSWER. An act that opens an activation prompt needs `answers: [1]` in the cell, or the dialog stays open
   and the effect never resolves. The Brain Controller cell came back RED with `!! PROMPT LEFT OPEN ... "Activate the
   effect of Brain Controller?"` and an empty hand while the card was fine; with the answer it went GREEN and the card
   moved.
2. A DECLARED ANSWER FOR A DIALOG THAT NEVER COMES. The opposite fault: `auto_dlg: true` / `ui_ans` / `jdlg` on an act
   that meets no dialog prints `!! NO AUTO DIALOG`, which charges a failure event and a guard and reddens the cell
   BEFORE its expect is read. The Tornado Bird flip looked like a card red; the board showed 2631 already back in P0's
   hand and the claim was never evaluated. Removing the three keys made it GREEN with the same board.
3. A CHECK THAT COULD NOT EXPRESS THE THING. PF20 rejected three token cells for expecting 1924/1920 in a field slot,
   because a token is CREATED by the act and starts in no pile, so no declaration could ever name it. The fixtures were
   right and the check was wrong; the fix is the token exemption, not an invented declaration.
So when a cell goes red, read the log for these three before concluding anything about a card: a prompt left open, an
answer declared for a dialog that never came, and a reject that says an id is declared nowhere. Each of them has
already cost a night's worth of "the card is broken" that was not true.

A fourth shape does not change a verdict but does make the log lie, and it is worth knowing before it is quoted: a
handler that does its work and then FALLS THROUGH to the end of the chain has its claim read by the generic activate
path, which prints `can_activate: false` and `.. act REFUSED (can_activate=false): reading the expect against the
refused board` for a cell that was never refused. The attack_declare cells did exactly this: same board, same asserts,
same GREEN on both sides of the fix, but six cells printed a refusal that never happened. A line that says an act was
refused is evidence only if the handler actually refused it.

## The rendering driver under xvfb: measure it in your own log, do not assume the flag helps

Corrected 2026-12-06. An earlier version of this section claimed xvfb's default driver cost ~62x per frame. That was
wrong, and the way it went wrong is worth keeping: the run it was inferred from had been killed before it finished, and
the frame count came from counting `JB f` lines - which print only when the engine's state CHANGES, not once per frame.
Counting print lines is not counting frames.

Measured on one box, the reference joey battle cell (`ojama_plain_joey.json` cell 2, verbatim), 6 frames, 0 live Godot
before and after each run, every configuration printing the same line: `OpenGL API 4.5 (Core Profile) Mesa
23.2.1-1ubuntu3.1~22.04.3 - Compatibility - Using Device: Mesa - llvmpipe (LLVM 15.0.7, 256 bits)`.

| configuration | act time for 6 frames | per frame |
| --- | --- | --- |
| xvfb, default driver | 2955ms | 0.49s |
| xvfb, `--rendering-driver opengl3` | 4347ms | 0.72s |
| headless | 4102ms | 0.68s |

On this box the flag switches nothing, because the default under xvfb is already OpenGL llvmpipe. The three numbers are
within run-to-run variance of each other and the flag is not a speedup. A second lane measured the same thing
independently: its default under xvfb is already OpenGL, and the same cell ran 46.3s with the flag against 32.9s
without - variance, not a path.

So the rule is not "always pass the flag". The rule is: read the renderer line in your own log before you attribute a
per-frame cost to anything, and if your default is already OpenGL, say so rather than quoting a speedup you did not get.
Where a box does fall back to a non-OpenGL driver under xvfb, the flag is the thing that brings it back to llvmpipe - but
that is a per-box fact to measure, not a rule to copy.

## act kind "joey_battle": the direct call only reaches the battle table when the act supplies the tap

Swept all 25 joey_battle cells in the corpus (one process per cell, 12 frames each, results in `sweep/results.jsonl`,
2026-12-06). 17 advanced past step 1, 8 stalled at step 1, and the rule below matches all 25.

The rule the 24 well-formed cells follow: the table moves past step 1 if the attacker is fixture player 1, OR if the act
carries `ui_target`. Measured, cell by cell:
- `p: 0` with no `ui_target` -> stalls at step 1: ojama_plain_joey#1, #2, #4, #5, ojama_plain_joey_dlg#0, #1,
  swords_woman_joey#0, #1. `probe` alone does NOT save it - the two `dlg` cells carry `probe: true` and still stall.
- `p: 0` with `ui_target` -> advances: jb5#0, jb7#0-2, leg_joey_battle#0, leg_joey_battle_kc#0, ojama_joey_battle#0-3,
  ojama_plain_joey_ctrl#0, #1, pr3272_joey#0.
- `p: 1` with no UI keys -> advances: ss_cards_c16_joey#1 (step 4), ss_mrs_joey#2 (step 7), #3 (step 4).
- wr3315_joey#0 first came back with no state lines at all, and that was the sweep's own per-cell `timeout 50`: the cell's
  setup_tail is 39s and the whole run is 54s, so it was killed before its act ran. At `timeout 95` it advances to step 4.
  A cell that prints nothing is not evidence about the game until the budget that killed it is named.

So a joey_battle cell whose attacker is fixture player 0 and whose act does not set `ui_target` measures a table that
never leaves step 1: it writes the pair register, calls f5a4090, and waits for a tap nobody sends. That is the gap
`joey_pbattle` fills - it supplies the touch on the attacker, and the same table then walks steps 1 to 11.

## A cell that needs more frames than one run allows is not scoped yet

Do not raise a cap to fit a cell. Measure the frame count at which the battle actually resolves, cut the cell to that
count, and put the measured count in the cell and in the message that quotes it. The reference joey battle resolves by
frame 29 (damage at f24, the destroyed monster in the GY at f28, the table back at step 1 at f29), so the 200 frames the
reference cell asks for are ~170 frames of nothing. Setup alone is ~38s (setup_idle 12.7s + setup_tail 27.0s), which is
why a 200-frame cell cannot fit a single call: 38 + 144 = 182s at 0.72s/frame.
A pile assert is not evidence of absence below ~250 frames. Measured 2026-12-06 on three p_attack cells on yugi and
kaiba: at 80 frames the battle damage has already landed (the lp moves) and the destroyed card is NOT yet in the
graveyard; at 250 frames it is. So `grave.has` / `banish.has` taken at fewer than ~250 frames after a battle reports a
short budget, not a missing card - a false "the defender never reaches the GY" came out of exactly this.

## act kind "p_jst": the Joey S/T set declared by the INPUT, with jst as the control

`jst` (and `jst_up`) put a card into an S/T zone by calling `CustomDuelOps.set_st_from_pile`, which moves
hand -> zone through the engine's own placement primitive with no menu action, no action cost and no turn. A cell
that goes green on that board has proved the zone, not the route a player takes to put a card there.

`p_jst` writes none of `0xa57802`, `0xa5780b`, `0xa5780c`, `0xa5780e` and never writes bits 3-6 of `0xa57804`. It
turns on JoeyPortZJ's own human-input layer (`ui_enabled`, `ui_set_cursor`, `ui_press` through the adapter's
`set_frame_input`), puts the cursor on the hand card and presses it; the engine's own hand menu (`f5b8910` over the
`0x5dd980` action table) offers the actions, and the confirm is pressed on the action the fixture names. The engine
then writes the slot registers itself and the Set is READ BACK from the board.

Keys: `card` (id, must be in that player's hand), `p` (scenario player), `frames` (default 240), `action` (the action
code the fixture expects the engine to offer; **4** is what the engine offers for a hand S/T under mask bit 0x10,
**11** is "place in defence" for a monster), `settle` (frames after the set, default 120), `answer` (for a dialog the
Set opens; an undeclared dialog is a PUMP GAP, not a silent answer).

What it asserts by itself: nothing. The claim is the cell's `expect` (`p0.field.5`, `p0.hand.has:<id>`), and the act
fails with a guard when the engine never takes the Set from the press - that guard is a statement about the route,
not about the card.

Measured (2026-12-06, driver md5 46aac12f59f84a977572770cb612cec2, Godot 4.7.stable.official.5b4e0cb0f, yugi data
pack, `--game=joey`, xvfb + `--rendering-driver opengl3`, no Godot process before or after): `pjst_joey.json`, three
cells, rc=0, executed=3 asserted=6 failed=0 guards=0, `expect_fail_ran=1` `excluded=2`.
- p_jst, 2780 Dragon's Bead in hand: press 0x201 on the hand card at f0 -> menu 0x10 action 4; confirm 0x200 at f4 ->
  `field={5: "2780(fd)"}`, hand 6 -> 5, `SET BY INPUT zone=5 face_up=false`. GREEN on `p0.field.5 == 2780` and
  `p0.hand.has:2780 == false`.
- control, the same board seeded by `jst` with no press: GREEN on the same two keys. The expects describe the board,
  so they cannot tell the route by themselves - which is why the next cell exists.
- negative control, the same board and the same expects with NO press and no `jst`: RED on both keys
  (`expected (CONTROL, must fail) p0.field.5 == 2780.0, got 0`), `expect_fail_ran=1`. The cell can fail.
- `--control` on the p_jst cell alone: rc=0, controls=2 caught=2 holes=0 - both flipped expects were rejected.

Limits: Joey only (there is no Core arm; the act refuses on Core by name). It drives the hand menu, so it measures
the menu entry and the placement - not a turn, not the set-turn mask, and not a chain. `jst` remains the seeding
path for fixtures that only need a card in a zone.

## Trap register: forty-eight ways this instrument has returned a false result

Scope: driver md5 `086eba6e00fb76f4702ea1aa92b6037a`, 11,854 lines, branch `record-only-harness`
at `48eab53`, corpus 411 `.json` / 409 fixtures / 2,249 cells. Every line number below is on that
md5. A line number from another lineage is not this document's evidence.

**Driver identity, as of entry 33.** Entries 1-32 and every table above were measured on
`086eba6e00fb76f4702ea1aa92b6037a` (11,854 lines). The branch then moved twice, and none of the earlier numbers
is restated on a later md5:
- `f4e39128d8035257d1c54af1e6a2230b` (12,180 lines): the widened undeclared-answer guard of entry 31 and the
  control fixture `ctl_dlg_pair.json`, landed as `aecbcd9`.
- `19e318e4c95906b83c7c3500824cac7d` (12,198 lines): the prompt-open change of entry 33, hand-applied on top of
  `f4e39128` and landed on top of `aecbcd9`.
- `38c6c79524d84bc905ee75888cda588b` (12,203 lines): the pump provenance-label fix of entry 35 - landed as `75d2d44`,
  withdrawn as `53f20e3` on a bad comparison, re-landed as `350e7ef`. Entry 35's own line numbers are on this md5, and
  they are +5 against `19e318e4` below the edit.
- `211189c221fe1199c4395b90b06c346b` (12,216 lines): `tp` on the `st_native` `end_phase` step, landed as `e223cb3`.
  Everything above line 7216 reads the same as on `38c6c795`; everything below it is +13.
Every finding from entry 31 on is attributed to the md5 it names, and a census taken on one of these drivers is
not a census on another. The prompt-open change of entry 33 is **measured across the lineage**: the new verdict word
`PROMPT LEFT OPEN, NOT A DEAD CARD` printed on the Blazeman cell with `19e318e4` in that log, and the green control in
`stratos_deckpath_38c6c795.log` on `38c6c795`. No single log carries both, and that is acceptable here because the
change is the same lines on both drivers: the only difference between the two driver files is entry 35's hunk inside
`_pump_choices` (8 insertions, 3 deletions at 9590-9610), which sits below the prompt-open edit and touches none of it,
so neither driver's run contradicts the other. A change is still never called green because it applies or because its
branches read correctly.

**Standing rule, because most of these produce the same shape: a run with no guard and no trailer is
UNMEASURED, never red.** A red at least names something. A log that stops without `== TRAILER` has
not judged the cell, and must not be quoted as a failure or a pass.

**Standing rule on every check this register adds: the entry says which run proves the check fires.** A check with no
proof that it can fail is the disease itself, in the one place that is supposed to cure it. Three entries now share
this shape - 92 a control that never failed, 93 a count that nothing charged, 95 a commit that nothing loaded - and
each carries the run that makes it fail: 92 the re-aimed control that does fail on the buggy side (corpus lane), 93
the injected break recorded in that entry, 95 the parse error that stopped the file. A rule stated without its failing
run is a rule this register has not tested on itself.

All forty-eight are one defect wearing forty-eight coats: **the instrument accepts a declaration it does not
read on the path the cell takes**, or **a guard fires on a board that is correct**. Neither one is
rejected, so both are silent. Three are not that defect and are here because they produce the same shape: 38 is the
tree (it measures nothing and the wrapper reads that as a red), 39 is a key no fixture can use at all, and 40 is an
instrument that answers YES to a question the engine answers NO. Entry 41 is the first one that is a missing route
rather than a wrong answer: a prompt the harness cannot answer at all. Entry 42 is a route that does not exist for
one engine's board, and entry 43 is the counting side of entry 7: a cell whose own declaration was never consumed.
Entry 44 is not a trap in the instrument at all: it is the rule that keeps this register's own completeness claims
honest, and it is here because a completeness claim that reads clean is the most quotable false result in the
document. Entry 45 is the green side of entry 43: there a declared answer was dropped, here the answer the cell wanted
never had to be given, because a CPU gave it. Entry 46 is entry 19 with a direction: the build tree carries a key the
corpus instrument does not, so a control written there cannot run here. Entry 47 is entry 45 at the size of the corpus:
fifty-eight committed cells declare a dialog answer, and every one of them flips p1's card with p1 a CPU. Entry 48 is
the same fact measured from the other end: the sweep that produced the corpus's green never opened a dialog at all.

Entries 10 and 11 are mirrors of entry 3 (the unused declared answer), found by the traps lane after
the first nine: one is an answer declared where none is consumed, the other an answer consumed where
none is declared.

**What "unread" means in this document: unread on the path the cell takes, never unread anywhere.** The
six keys the driver already refuses by name on `attack_declare` (`ATTACK_DECLARE_UNREAD`, line 170:
`expect_can`, `turn`, `turn_p`, `counters`, `zflag`, and the scenario key `clear_engine_dialog`) are
every one of them read elsewhere in the driver - `turn` at four sites, `turn_p` at five, `counters` at
two, `zflag` at eight, `clear_engine_dialog` at two, `expect_can` at eleven - and on that kind the act
prints a red rather than ignoring them. So a table row that says a key is read on some kinds and
dropped on the rest is a statement about **reachability**, not about the key. A lane that flattens it
into "the driver does not read X" will go and repair a path that works.

## What the corpus says: the live count behind each entry

Read this before the entries. It is the whole register in one table: what was scanned, and what the
scan found in this corpus. An entry with a zero is as much a result as an entry with a number, because
it tells a reader where the checking stopped.

A register that says "watch out for this" is weaker than one that says "this exists in 0 of 411
files". Every entry where a corpus-wide scan can settle whether the trap is live has been scanned at
this tree (48eab53, driver `086eba6e`, 411 json, 2249 cells):

| Entry | Scan | Result |
|---|---|---|
| 1, `drive`/`post_frames` inside `act` | cells carrying either inside `act`, against the kinds that read them | 18 declarations: `drive` in 7 cells, all `activate`, which reads it; `post_frames` in 11 cells, all 11 also declare `picks` or `dlg_answer`, which is the guard on its only reader (4862-4867). **Zero exposed today.** |
| 13, wrong dialect | cells declaring `jfield`/`jplace`/`jgy`/`jst`/`jst_up` with no `field` | **249 cells in 92 files**, about 11% of the corpus, all silently `not_judgeable` in a core sweep. The trap is not a corner: it is one cell in nine. |
| 14, duplicate JSON key | all 411 files parsed with a duplicate-key hook | **0 duplicates, 0 parse failures.** An apply-script hazard, not a live defect. |
| 12, response window | cells declaring no `answers` and no `list_picks` | **2162 of 2249 cells** (96%). The pump returns before touching any dialog when both are empty (9239), so those cells cannot decline the window by declaration and no fixture edit can close it for them. |
| 16, `record_red` | cells carrying `record_only` and a claim | **17 cells.** PF28 refuses the combination when the pre-flight runs, which is why the hole shows on runs without it. |
| 3, reverse drift | cells declaring `jdlg` / `no_click`, at any depth | `jdlg` **64 cells in 18 files, all act-level**, so the scenario guard at 1796 never sees them and none is refused; it is also mandatory on the auto-dialog kinds (`_dlg_answer_for`, 7619), 35 of the 64 declaring `jdlg: 0`. `no_click` 0 cells (read at 9300 from the scenario dict, so the first one declared is refused). |
| 17, field-entry keys | every field entry in the corpus, key set against `{card, zone, c}` | **5710 entries, 0 with an unknown key** (latent), and **305 with no `c`**, which default to face-up attack with no warning. |
| 44, a completeness claim against a moved schema | `KNOWN_KEYS` name list on `211189c2` diffed against the rows of the key sweep below | **157 names, 156 rows**: `block_screen` was accepted and unaudited, added in `aecbcd9` and first present on `f4e39128`, with nothing else added or removed across the lineage. Row added. Scanned on `211189c2`, not at `48eab53` like the rest of this table. |
| 48, a green that never asked a question | every slice log of the sweep: `DIALOG`, `DLG GUARD` and `dlg_fallbacks=` | **231 scenarios, 308 cells, 77 slices, all rc=0 with a trailer: zero `DIALOG` lines, zero `DLG GUARD` lines, `dlg_fallbacks=0` in every trailer.** The sweep's green is a green over the non-choice half of the game. Denominator for the rest: 1,010 `st_native` cells, three bundles still to run. |
| 47, a committed `auto_dlg` declaration nothing exercises | every cell declaring `act.auto_dlg`, its `act.p`, and whether it sets `hot_seat` | **58 cells in 15 files, all `act.p: 1`, none with `hot_seat`**. The lane measured 4 of them RED on build-100 (`p20_native_drive.json`) plus `flip_y1` 6 red of 12; the neighbouring green files declare no `auto_dlg` at all, so their greens are the same class unasked. Sixteen are measured (4 in `p20_native_drive`, 12 in `flip_y1`); the other 42 are unmeasured as of this entry. |
| 46, a control written on the build tree cannot run on the corpus instrument | every act and scenario key the lane's `traps_native_flip_sep.json` declares, grepped against the corpus driver | `pick_ids` **0 occurrences on `211189c2`**, 4 of 6 cells declare it, so the file lands guarded on four cells with its named pick never applied. The lane measured it 6/6 green on build-100 `82c0b8f2`, where the key exists. |
| 45, a choice-subject cell green without the choice | cells declaring `hot_seat`, and cells whose expects are board-only where the fixture's own note says the difference is a window | `hot_seat` in **1 file, 2 cells** (`oc_1520_hotseat.json`), and its two cells carry identical board expects with `hot_seat` true and false: the expect block cannot tell the two states apart. The lane's `traps_native_flip_sep.json`, GREEN 4/4 on four trees, **exists in no commit on any branch** and is not in this corpus. |

**One cell apart on the same files, and the definition is the whole difference.** This row counts 249 cells in 92 files. The corpus
lane's reproduction on the same tree (`f3c7dad`, driver `14e1419482b8856ee3c63b8e6a9e6c05`) gives 248 in the same 92 files. Recounted
independently on that tree: 2,254 cells in 411 files, of which **250 declare one of the five j-keys, 249 of those carry no `field` key
at all, none carries an empty `field`, and one carries a nonempty `field`** - so the register's 249 reproduces exactly under "no
`field` key", and the lane's 248 is one under on the same 92 files. The obvious candidate, a cell whose `field` is present but empty,
does not exist in this corpus: there are zero. The row keeps 249 with its rule attached rather than being corrected to a number
nobody can reproduce, and the one-cell gap is recorded as open. The current tree gives the same 250 / 249 / 0 / 1 over 2,276 cells in
416 files, so the corpus growth since `f3c7dad` did not touch this population.



### 1. `drive` and `post_frames` inside `act` are silently ignored

**Looks like.** The act runs, prints a state, reads its expect, and the cell is green. Nothing in
the log says the drive never happened.

**Why it is dangerous.** `drive` is read from the scenario dict in the special-summon branch
(`sc.get("drive", 0)`, line 7403) and from the act dict on the generic activate path
(`act.get("drive", 0)`, line 7574). A cell of any other kind that puts `drive` in `act` is declaring
a key nothing reads. `post_frames` is worse: it is read at exactly one site (line 4867, `menu_sweep`,
as `act.get("post_frames", 300)`) and it is **not in `KNOWN_KEYS`**, so at scenario level it is
refused as an unknown key and inside `act` it is dropped by every other kind. The cost or target
prompt the drive was meant to answer stays open, and the expect is read against a board where the
effect never finished.

**Check.** `grep -n 'DRIVE' log` for the cell. A cell whose act declares `drive` and whose log has
no `DRIVE n frames` line under it was not driven.

**Worked example.** `{"act": {"kind": "special_summon", "card": 2680, "drive": 60}}`: the special
summon runs, the cost pick opens, nothing answers it, and the expect measures the pre-cost board.
The same key written one level up (`"drive": 60` beside `act`) works on that path.

`post_frames` is read on `menu_sweep` and nowhere else, so it is not an unread key: it is a key whose
reader is one branch. That distinction is the whole entry - the trap is the other 98 kinds, not the
key.

### 2. A missing `hand` declaration kills a grave Special Summon with no guard

**Looks like.** The control cell is red (`can_special_summon: false`) and its negative twin is
green. The pair looks like a measured refusal.

**Why it is dangerous.** `_board_guard` (line 8821) builds `field_keys` from `field`, `jfield`,
`jplace`, `jst`, `jst_up` only, and the entire `zones == 0` check sits inside
`if not field_keys.is_empty()`. The hand check runs only when `hand_declared > 0`. A cell that
declares a card in `grave` and nothing else has neither, so **no load check runs at all**: the
control's red cannot be told apart from "the card was never loaded", and the negative is true for
that reason rather than for the card's.

**Check.** Does the log carry `FIELD CHECK` or `BOARD SETTLE` for the cell? If neither appears, the
board was never checked and the pair proves nothing.

**Worked example.** A `special_summon` cell with `"grave": [[2680], []]` and no `hand`/`field`: no
guard line, control red, negative green.

### 3. A wrong `--path` makes the harness idle with no output

**Looks like.** Nothing. No first line, no trailer, no error, and the process sits until the
timeout. It is indistinguishable from a hang, and it cost five minutes of nothing today.

**Why it is dangerous.** `run_scenarios.sh` does `cd "$(dirname "$0")/../.."` and passes `--path .`;
every fixture and every engine path is a `res://` path resolved against that directory. Launching
from the repo parent resolves `res://tests/duel_harness/...` somewhere that does not exist, and
Godot has nothing to say about it.

**Check.** The first line of any real log is `== ACT_KINDS n=...` (line 2206). A log with no line
starting `== ` measured nothing, whatever its exit code.

### 4. `--headless` manufactures red cells on every prompt cell

**Looks like.** `!! this scenario needs a prompt, but the display server is headless ...` and a red
on a cell that is green under `xvfb`.

**Why it is dangerous.** Optional prompts are never queued headless, so the effect takes its
automatic option and the cell's claim describes a board no player chose. The driver refuses those
cells by name (lines 2318-2325) and appends them to `headless_prompt_cells` (line 2317), which is the
honest behaviour; the trap is a reader taking the red as a card finding.

**Check.** `TRAILER display=headless` plus the cell named in `headless_prompt_cells=` means the red
is the display, not the card. Re-run under `xvfb-run -a` before reading it.

### 5. The filler deck deals the hand to six

**Looks like.** A cell declares `"hand": [[2530]]` and asserts `p0.hand.count == 1`. The log says 6.

**Why it is dangerous.** `_filler()` (line 2295) builds 40 Trap fillers; the declared cards are
appended to them and the deal takes 5 plus the turn-1 draw. Measured on this driver (comment at
line 2410): `hand [[2530]]` gives hand 6 deck 35, pool 41; six declared cards give 46. So **no cell
can declare an empty hand**, and every "should not activate because the hand lacks X" negative is
unfalsifiable, because the hand always holds six cards including five fillers.

**Check.** Any `hand.count` or `deck.count` expect prints `handcount_warn` / `deckcount_warn` in the
trailer and the number is `5 + declared + delta`, never a fixed count. `seed_deck40` (line 2419)
builds a real 40-card pool and is the path to migrate to.

### 6. A fixture that moves its own declared cards out of a pile trips the guard

**Looks like.** `!! BOARD NOT LOADED: the fixture declares N hand card(s) and the engine holds none
of them` on a board that is exactly what the fixture declared.

**Why it is dangerous.** `moved_ids` (line 8842) excludes declared hand cards that the fixture
itself places through `jfield`/`jplace`/`jgy`/`jst`/`jst_up`. It does not cover `grave`, `deck_top`
or `banish`. A Core cell that declares the same id in `hand` and `grave` therefore counts it as a
missing hand card, `hand_missing == hand_declared`, and a correct board reads as unmeasured. A patch
that later removes the false guard can then be credited with a fix the card never needed.

**Check.** `BOARD NOT LOADED` on the hand while `_state` shows the card in the pile the fixture
declared it in (`grave`) means the guard, not the board.

### 7. Placeholder rows: no catalog row, and a level-0 mask of 0x0

**Looks like.** A save_data-only card is rejected as an unknown id (`PF12`), or a legality read on a
placeholder returns `0x0` no matter how much tribute material is on the board.

**Why it is dangerous.** `_pf_catalog_row` (line 595) needs `internal_id`, `id` or a numeric key. A
card that exists only in save data contributes no row, so PF12 (line 960-962) refuses the cell on
"not in either catalog on this tree". And a placeholder whose property row has level 0 reports a
legality mask of `0x0` for every board: `expect_can: true` on such a card can never pass, and
`expect_can: false` can never fail.

**Check.** Print the card's level from the property table before trusting a legality read. Level 0
means the mask is a constant, not a measurement.

### 8. A pick is consumed when the state changes, not when it is recorded

**Looks like.** `PICK 0`, `PICK 1`, then nothing, on a card that needs three tributes. The card
never leaves the hand.

**Why it is dangerous.** The pick loop (line 4904) advances on `if st1 != st0 or st1 == 0: pi += 1`.
`48eab53` removed the `and st1 != 6` so a two-tribute summon completes; the same line still advances
when the engine enters `0x60`, a state only a three-tribute card reaches. The pick that enters it is
burned without being recorded, so the third pick is never sent and the summon stalls in a state that
looks like a card failure.

**Check.** A cell with three entries in `act.picks` on a three-tribute card: the log shows
`PICK 2 ... st 6 -> 96` and no `PICK 3`.

### 9. The fixture's bytes are never hashed

**Looks like.** A clean run against a copy of the fixture directory instead of the repo path. The
cells are the ones the file says and the file is the one the lane edited, but nothing in the log
proves which bytes were parsed.

**Why it is dangerous.** It undermines every other entry. The identity lines this driver prints are
`== HARNESS md5=` (line 2159, the instrument), `== PACK extra_cards.json rows/bytes/sha256`
(line 2190), `== GAME ... md5=` / `== ENGINE IMAGE ... md5=` (line 2344-2360) and
`== GAME_LOADED ... md5=` (line 9124, the data). None of them hashes the fixture. `== FILE <path>
scenarios=N` (line 1678) carries a path and no hash. **So a stale copy is indistinguishable from the
repo copy, and no run on this tree can prove which cells it actually parsed.** Two lanes' verification
claims today were made on this tree; their greens are as good as the harness md5 and no better. They
are not void, but a run cannot prove them.

**Check, today, by hand.** Run from the repo path and never from a copy, and put the fixture's
identity in the log yourself: `md5sum <fixture>` before and after the run, both lines pasted into the
log you keep. The fix is commit `f3cb564` on the build lane's `native_flip` branch, which prints a
`FIXTURE` path and md5 per file. It is a driver change and is not in this pass.

### 10. A one-candidate DECLARE dialog takes the option itself, so a declared pick is never consumed

**Looks like.** Red, with `N declared declare_picks were never used (no declare dialog took one)` on a
card whose declare dialog had exactly one candidate.

**Why it is dangerous.** The engine takes the only candidate without a pick. `_answer` (line 7635) is
the only consumer of `_declare_picks`, and it pops one only when a dialog carrying `declare_holder`
is answered through it. The verdict at line 1893 then reports the declaration as unused. The red
names the cell's declaration while the card was never asked anything.

**Check.** `grep -n 'DECLARE pick' log` for the cell. No such line plus the "never used" gap means the
dialog had a single candidate and the declaration was the error.

### 11. A one-candidate LIST window still wants `list_picks: [0]`

**Looks like.** `PUMP GAP: list window #1 opened with no declared list_picks entry; row 0 was picked
by default` (line 9285). The cell reads as an unanswered prompt while the engine did get its answer.

**Why it is dangerous.** The pump takes row 0 by default and then flags the gap, so the default and
the warning contradict each other: the answer was supplied and the log says none was. A lane reading
the gap as "the prompt was never answered" will rewrite a cell that was already correct.

**Check.** A cell whose only list window has one row: without `list_picks` it takes row 0 and prints
the gap; with `list_picks: [0]` it takes row 0 and prints nothing.

### 12. The prompt left open at the end of a cell is usually the RESPONSE WINDOW, not the card

**Looks like.** `!! PROMPT LEFT OPEN at scenario end in '<cell>' (a dialog is still open: ...msg: 204...)`
followed by `!! UNDECLARED GUARD`, on a cell whose effect assertions were all satisfied first.

**Why it is dangerous.** msg 204 is the response window, the "do you want to respond" question,
opened by the act of activation itself. Measured by the sweep lane: it opens even when
`skip_resolve` is true and the act is only a `can_activate` predicate on a face-down SET Trap, so it
is not the card's message. The driver's end-of-cell rule (1927-1952) exempts exactly one id, msg 22,
the engine's turn/phase dialog, and charges every other open dialog as "the resolution stopped
waiting for an answer". For this prompt that statement is false: nothing stopped, the window is open
because the activation happened. The pump is called at 3276, 5501, 5534, 6096, 6294 and 9373 and
never at the end of a cell, so a window that opens after the last pump is answered by nobody.

**Can a cell decline it.** Only by declaring an `answers` entry that the pump consumes while the
window is open, and the pump returns before touching any dialog when `answers` and `list_picks` are
both empty (9239). So a cell that declares neither has no way to decline it, and for a cell that
does, the entries are positional: which answer lands on the response window depends on every prompt
before it. That is why five different cards red the same way, and why one fixture-shaped fix cannot
close them.

**Independently sighted three times on the night of 6 Dec by three lanes**, on cards that resolve
normally and leave only this prompt behind, which is what makes it the most common red of this family:
a reader who treats it as a card finding will chase cards that are working.

**Check.** `grep -n 'msg: 204' log` for the cell, then check whether it declares `answers`. No
`answers` means no fixture edit can close the window.

**Fix (routed, out of scope for this pass).** Pump once before the guard at 1927 and answer the
phase-window and response-window ids there, with a trailer counter for prompts auto-answered, and
leave msg 22 exempted as it is. An exemption list for 204 was considered and rejected: it buys a
green by excusing a line, which is the shape of an absorbed guard.

**The counter is blind on the route the sweep takes, and that is the same defect from the other side.** Measured by the
sweep lane on `211189c2`: `prompt_open` reads **0 in all 77 CENSUS lines**, while **five slice logs - 18, 90, 102, 141
and 201 - carry `PROMPT LEFT OPEN`**, each of them a response window (msg 204, `response_prompt` true) and each also
carrying `UNDECLARED GUARD`. The `DIALOG` print exists only on the answer paths (4972, 5211, 5225 and 5237 on
`211189c2`), and the `st_native` sweep route never takes them, so a window that opens and is never answered is counted
nowhere but the per-cell verdict line. The true shape of that sweep is therefore **226 of 231 scenarios with no prompt
ever up, and 5 that had one and left it open, unanswered and charged** - and nothing in those five is green.

A counter that reads zero while five logs say otherwise is this entry's defect wearing a number: the census reports the
count it can see rather than the count that happened, and a reader quoting `prompt_open=0` is quoting a blind spot. The
fix above does not touch this; a counter for prompts left open has to be charged where the window is *seen*, not only
where it is answered.


**Built on `211189c2`, unrun, on its own branch.** `entry-12-open-prompt-pump`, commit `ff646a2`, driver md5
`ffb3e27dd9813f65bb3745e34bd9661f`, 12,253 lines, off `record-only-harness` at `c36d4f8`. Not merged: the sweep holds
the base driver, and there is no engine on the register's box, so this is an unrun change and not a green. Three
pieces, in the order ruled. A fifth route in `_pump_live`, gated on `stp["end_pump"]`, for a plain literal dialog -
type 1, msg -1, a literal and buttons, and no `declare_holder` / `custom_yes` / `custom_done` - which matched none of
the four branches that existed, so a pump there would run its sixty iterations and answer nothing. Two counters and
never one, `open_prompt_answered_declared` and `open_prompt_answered_default`, on the TRAILER and on the CENSUS line,
plus one `OPEN-PROMPT ANSWER` print per window with msg, type, literal and the answer used. And one call before the
rule at 1980, for any `dialog_open` that is not msg 22 and not a declare picker; list windows and `ui_pending` are
deliberately not pumped, because widening this to them would change boards this entry never measured.

**Shape A: the end-of-cell answer is not exempt from the DLG GUARD.** An answer nobody declared is charged, so a
pumped cell is measurable and never quietly green. The basis is a count: **783 cells across the four sweep files
(231 + 192 + 93 + 267) declare no `answers` and no `list_picks` at all**, so a pump answering by default moves reds
from PROMPT LEFT OPEN to DLG GUARD without one cell meaning more. The blast radius is bounded by the rule itself - a
cell that ends with a non-22 dialog open was already charged PROMPT LEFT OPEN, so no cell can go from green to red on
this.

**SD1's own dict decides its route, and it is not the new branch.** The verbatim line carries `{"type": 1, "msg": -1,
"literal": "Choose the target", "subs": [], "buttons": 2, "default": -1, "custom_yes": ...}` - truncated at 120
characters by `str(oc_d).substr(0, 120)` at 1949, so no full dump exists in any log and nothing should be designed
around getting one. `custom_yes` is set, so SD1 goes through the custom branch that already existed; the fifth route
covers the plain-literal shape, which is a real shape but not this cell's. What SD1 becomes on the branch, stated
before any run: the window is answered 0 with nothing declared, so it charges a PUMP GAP and a DLG GUARD and the
resolution runs on. It measures the card. It does not go green, and it should not, because the answer is the runner's
default. Its green needs the cell to declare which of the two buttons is the target - a corpus change, authorised,
held until the sweep is off `211189c2`, and a separate item from this fix.

**Control.** `tools/entry12_gap_control.py` reads the driver's own text rather than a description of it: it walks
`_pump_live`'s dialog branches and the call-site guard and reports, per shape, whether the pump is called and which
branch answers. On `211189c2` the call site is absent and no shape is pumped; on the branch the SD1 shape is pumped
into the custom branch, the plain-literal shape into the new one, and the msg 22 and declare-picker shapes are not
pumped. It was shown failing on the old driver first, which is the only reason to believe it on the new one.


**Amendment: why pumping every non-22 dialog is not a blanket exemption.** A later reader will see "pumps any
`dialog_open` except msg 22 and the declare picker" and read it as the guard being relaxed. It is not, and the counters
are the evidence: every pumped shape still charges. A plain literal dialog with nothing declared goes through
`_answer(duel, 0, "")`, and `_answer` at 7945 charges a DLG GUARD for an answer no scenario declared; a custom dialog
with nothing declared charges a PUMP GAP and the same DLG GUARD. The pump decides *whether a question is answered*, not
*whether the answer counts as the cell's own*. So a pumped cell measures the card - the resolution runs on instead of
stopping - and still reports that the answer was the runner's default. `open_prompt_answered_declared` and
`open_prompt_answered_default` are the two numbers that make that visible, and a run where the second is non-zero is a
run whose greens are not certified by their own declarations.

**The control covers the call site, not only the branches.** `tools/entry12_gap_control.py` reads the call-site guard
line out of the driver and evaluates it per shape, so the two negative cases are asserted rather than asserted-about:
the engine turn/phase dialog (msg 22) reports `pumped=False`, and the declare picker reports `pumped=False`. On
`211189c2` the same control reports `end-of-cell pump call: ABSENT` and `pumped=False` for every shape, including the
SD1 shape - that is the failing line, and it is the whole reason the entry exists. A control that could not fail on the
old driver would prove nothing about the new one.

### 13. A joey-dialect fixture in the default sweep judges nothing and exits 0

**Looks like.** `== NOT JUDGEABLE IN THIS SWEEP (wrong dialect ...): N cells :: <names>`, then
`== DONE ... not-judgeable` per cell, `not_judgeable=N` in the trailer, and the last line
`== EXIT code=0`. No red line anywhere.

**Why it is dangerous.** The exit code is built from failed claims, and a cell this sweep cannot judge
is deliberately kept out of that count (2054-2055 sets the verdict, 8534 keeps it out of
`_sc_failed`). So a run over a joey fixture without `--game=joey` measures nothing and exits 0. The
danger is not that the driver is silent: it prints the bucket. The danger is that **the exit code is
not evidence**. `rc=0` says "no claim failed", and "no claim was tested" says exactly the same thing.
Every joey fixture in the corpus is exposed, e.g. `god_fix_joey` (`joey_hand_action`).

**Check.** Read `executed=`, `judged_passed=` and `not_judgeable=` from the trailer, never the exit
code: `executed` can be greater than zero while nothing was judged. A joey fixture needs
`--game=joey`.

**Fix (routed to the build lane, item 8).** The exit expression at 2235 reads
`failures > 0 or _sc_unasserted_cells > 0 or _sc_ctl_broken > 0 or (_strict and prompt cells)`. Add a
fourth term: nonzero when `not_judgeable > 0` **and** the judged count is zero, where judged is
`_sc_passed + _census_rejected`. Not "judged count is zero" alone, because a record-only batch
legitimately judges nothing - `record=N` with no claim is a result, not a failure - and a blanket rule
would redden every record-only run and teach every lane to ignore the code again. With the
`not_judgeable` term, a wrong-dialect run goes red and a record-only run stays green. The EXIT NONZERO
breakdown (2245-2251) should gain its own line for this case, naming `not_judgeable=N of executed=M`,
so the reason is on the same page as the code.

### 14. A duplicate JSON key deletes the claim and the fixture still parses

**Looks like.** Nothing. The file parses, the cells run, and the claim is not there. A `grep` for the
key still finds it twice in the text, which reads as present.

**Why it is dangerous.** JSON resolves a duplicated key last-wins, so an apply script that appends
`"expect": {...}` to a cell that already carries one leaves whichever object came last, often `{}`.
The cell then declares nothing, and a fixture whose cells all lose their claims in this way parses
and runs as an empty sweep. Nothing in the driver or the pre-flight compares key counts: the
duplicate is legal JSON, so no parser will tell you.

**Check.** Load and re-dump the fixture and compare against what you meant to write, or scan the raw
text for duplicate keys before running. **NEVER CONFIRM AN INSERTION BY GREPPING FOR THE KEY.**

**Swept at this tree.** All 411 json files were parsed with a duplicate-key hook: zero duplicate keys,
zero parse failures. So this is a hazard for apply scripts, not a live defect in the corpus.

### 15. A slow cell killed mid-run is UNMEASURED, not red

**Looks like.** A log that stops before `== TRAILER`, no `== EXIT code=` line at the end, or a clean
trailer followed by rc=124.

**Why it is dangerous.** Joey-dialect cells cost about 55 s against about 8 s for a core cell
(measured by the sweep lane), so a four-cell joey fixture does not fit a 110 s window and the run is
killed mid-fixture. A run that ends without its trailer judged nothing, and counting it as a failure
blames the card for the clock. The driver already prints `<-- SLOW` on any cell over `SLOW_MS`
(10 000 ms, 8025); a lane that ignores that flag is the one that miscounts a timeout as a red.

**Check.** The last line of the log must be `== EXIT code=`. Run with `--cell-budget=<seconds>` so a
stalled cell reports a named budget red instead of the run being killed, and give a joey fixture a
window of about 60 s per cell.

### 16. `record_red` can mean the reader never evaluated the cell

**Looks like.** `!! NO EXPECTATION REGISTERED: act kind 'X' declared an expect and returned without
checking one, so this cell cannot go red`, and then the cell's own line:
`== CELL '<name>' RECORD (record-only: <reason> - never a pass, never a card finding; 1 failure
event(s) inside it)`. The board printed above it can match the claim exactly.

**Why it is dangerous.** `record_red` is the bucket a lane learns to skip: a record-only cell recorded
something and was not judged, so nothing there is the card's fault. A cell that DECLARED a claim and
returned without comparing it is a different thing - it is a defect - and it lands in the same bucket
(2038-2046 files any record-only cell into `record`, and counts the failure event into
`record_red`). The printed board makes it worse: a board that matches the claim is exactly what a
correct cell looks like, so a reader who skips the guard line concludes the cell was right. The
pre-flight refuses this combination when it runs (PF28, 885: a `record_only` marker on a cell that
declares a claim), which is why the hole only shows up on runs without the pre-flight: 17 cells in
this corpus carry both.

**The smallest instance: a cell with an expect and no act.** `act kind '?'` in that same print is a
cell that declares a claim and has nothing to run, so nothing can ever be compared. It is the whole
trap in one line, and it needs no fixture marker to land in `record_red`.

**Check.** Grep the cell's block for `NO EXPECTATION REGISTERED` above its `== CELL` line. If that
line is there, the claim was never compared and the cell is a finding whatever its board says - do not
read `record_red` as benign for that cell.

**Fix (routed to the build lane, item 9).** A cell that declares a claim and returns without
asserting must be `failed`, not folded into `record_red`, and the marker must not cover it: the driver
should not depend on the pre-flight to catch what its own guard already detected.

### 17. A field entry is rebuilt from three keys, so a fourth is dropped and a missing `c` is a face-up attack

**Looks like.** Nothing. The board loads, the card is in the zone the cell named, and the position or
the property the fourth key described is not there.

**Why it is dangerous.** The loader rebuilds every entry from exactly three keys - `card`, `zone`, `c`
(2501, and again at 10588 and 11182) - so any other key in the entry is dropped with no line in the
log. The pre-flight does check the three it knows (PF04 requires `card`; PF05 keeps `zone` in 0..10;
PF06 refuses a `c` outside 0/1/11; PF07 refuses two entries in one zone; PF08 compares the card's
category with the zone), so this is not an unvalidated schema - it is a validated schema with **no
check for keys it does not know**, which is the same hole as the act-level expect keys one layer
down. The unknown-key guard at 1790 walks the scenario dict only and never looks inside a field
entry. A missing `c` is worse than a wrong one: a wrong `c` is refused (PF06), while a missing `c`
defaults to 0, face-up attack, with no warning at all (only a missing `zone` warns, W09).

**Check.** Read the entry back from the log or from `_state` rather than trusting the fixture: a card
printed as `2558@800` with no `(fd)` is face-up, whatever the cell meant. Before a run, load the
fixture and assert every entry's key set is exactly `{card, zone, c}`.

**Swept at this tree.** 5710 field entries across the corpus: **0** carry a key outside
`{card, zone, c}`, so the trap is latent for apply scripts. **305** entries declare no `c`, so 305
cards are placed face-up attack by default, which is the silent half and the one that could be
hiding a wrong board today.

### 18. The state line prints ATK, not position

**Looks like.** `field={0: "2558@800"}` in a `_state` line, read as "2558 in attack position with 800
ATK".

**Why it is dangerous.** `_state` (9010-9026) prints, per occupied zone, the card id, `(fd)` when the
card is face down, and `@<effective ATK>` for the five monster zones (9020). The number after `@` is
ATK, not a position code. Position is a separate reader, `p0.atkpos.<zone>` (8641, 8676, through
`CustomDuelOps.is_atk_pos`). A cell that asserts position from the state line is asserting nothing,
and a lane that edits a cell to "fix" the position it read there reverts a cell that was right: that
is what happened to the traps lane.

**Check.** A position claim must name `pN.atkpos.<zone>` (or `pN.up.<zone>` for face-up). Read the
state line for the board, never for the position.

### 19. Two copies of the harness are two instruments, and a number from one is not a number about the other

**Looks like.** A key one lane measures with does not exist in the tree another lane greps. Nobody is
lying; the two files simply are not the same file.

**Why it is dangerous.** Every count in this register, and every rate any lane quotes, is a statement
about one driver at one md5. When the trees differ, a rate measured on one is not a rate about the
other's pool, and a fix written against one may be a no-op in the other. This is the class the whole
register exists to prevent, one level up: not a wrong number inside an instrument, but two instruments
wearing one name.

**Measured, fetching each branch's `duel_harness.gd` today:**

| Branch | Lines | md5 (first 12) | `KNOWN_KEYS` | `record_only` | PF27/PF28 | `guards_absorbed` | `block_screen` |
|---|---|---|---|---|---|---|---|
| `record-only-harness` 48eab53 | 11854 | `086eba6e00fb` | 156 | 18 refs | present | present | 0 |
| build tree e0bbb4f3 | 10858 | `69ff8afd32a0` | 151 | **0 refs** | **absent** | **absent** | 0 |
| `merged-harness-12-06-r5` | 11582 | `c949c5456375` | - | - | - | - | 0 |
| `record-only-v2` | 11854 | `3051e4aa03bd` | - | - | - | - | 0 |
| `harness-lane-1205` | 8251 | `c450f23b1614` | - | - | - | - | 0 |
| `main` | 1751 | `15f45baeba72` | - | - | - | - | 0 |

48eab53 against e0bbb4f3 is 1080 changed lines, five fewer `KNOWN_KEYS`, and no record-only accounting
at all: no `record_only` marker, no PF27/PF28, no `guards_absorbed`. A register written against
48eab53 describes an instrument the build tree does not have, which is why every finding in this
document names its md5.

`block_screen` appears in **none** of the six drivers. Nine cells measured in that shape therefore
came from a local working copy that is on no branch of this repository, so no count from it can be
attributed to any of the trees above. The fix is procedural and cheap: a lane quotes the md5 it
measured with, and a register entry that cannot name one is not an entry.

**The `KNOWN_KEYS` comparison is one-way, and that is why the swap is safe.** 48eab53 has 156 keys and
the build tree has 151, with **zero** keys the build tree has that 48eab53 lacks. The five it is
missing are `record_only`, `record_reason`, `hot_seat`, `expect_noclaim_class` and `seed_deck40`, so
merging onto the canonical line needs no key work in either direction.

**The carry list, as of this writing.** The canonical line is ahead of the other five in accounting,
and it is behind the build tree in three capabilities that exist only in that working copy: the
pick-record fix, the all-zones and hand snapshot probes, and the left-pick-state signal (reported at
harness md5 `4714a25c`). So the move onto the canonical line is a union, not a takeover: the target
file is built once, its md5 reported before anything lands, and the swap is one commit to a known
file rather than a merge. The acceptance test is that the first run on the new line is loud in exactly
the ways the rest of this register predicts - PF27 refusing claimless cells with no marker, PF28
refusing a marker on a cell that claims, the unknown-key guard walking every scenario key, five more
`KNOWN_KEYS` accepted, and the 249 wrong-dialect cells going red until they run with `--game=joey`. A
quiet first run means the swap did not fully take.

### 20. `record_red` and "no claim" are only as good as the detector, and the detector under-counts

**Looks like.** A cell the queue generator filed as record-only comes out GREEN when it is actually
run. Four `phoenix_2630` cells did exactly that: the generator's `claim()` detector did not see their
claims, so a lane's "39 record-only" was 35 record-only plus 4 asserting cells silently demoted - and
all four passed, which is why nobody noticed.

**Why it is dangerous.** A demoted cell is never judged, so it is invisible in the same way the
record-only bucket is invisible: it neither passes nor fails, it is simply not read. And the number
the record-only workstream is sized on - 1,012 no-claim cells - comes from that same detector. If the
detector under-counts, **1,012 is an upper bound and nobody knows by how much.** A workstream sized on
a wrong denominator is worse than an unsized one, because it looks finished when it is not.

**Check.** The evidence is already on disk: every cell the detector called record-only that has since
produced a verdict is a detector miss with a log attached. Count those, and read a sample of the
remaining no-claim cells by hand against what their title promises. Until that pass is done, quote
1,012 as "at most 1,012".

**Fix (routed to the build lane).** The detector is the queue generator's, not the driver's, so the
driver cannot repair it; what the driver can do is refuse to accept the label silently - entry 16 is
the same fact from the other side.

**The corrected number, with its method.** The instrument's own counter (`_count_declared`, 8133-8230)
is the definition the cell verdict uses, so it was re-implemented and run over all 2249 cells:

- **1,008 cells declare nothing in any counted form.** The generator's 1,012 differs by 4, and the 4
  are the `phoenix_2630` cells whose claims are per-step (`act.steps[].expect`) - a form the counter
  counts and the generator evidently does not. That is the blind spot, and it is one shape.
- **Composition:** 871 of the 1,008 carry `"expect": {}` - the key present and empty - and 137 carry
  no `expect` key at all.
- **Concentration:** 861 of the 1,008 are `st_native` cells, 25 `ai_battle`, 23 `joey_hand_action`,
  14 with no `act` at all, then a long tail (`core_menu` 13, `joey_battle` 9, `core_hand_action` 8).
- **Blind spots checked:** no zero-declared cell carries `expect_pass`, `expect_text`,
  `expect_ids_dead` or a scenario-level `expect_can`, so the four other claim forms are not hiding in
  the set.
- **The method's limit:** this is a re-implementation of the driver's counter, not the driver's own
  run. It inherits that counter's blind spots and cannot see a claim expressed in a form neither the
  counter nor those four checks name. It is a point estimate with a named method, not a range.

So the no-claim workstream is not 1,012 individual cells. **86% of it is one mechanical class: an
`st_native` cell whose `expect` object is present and empty**, which a lane can find and fill in one
pass, and the generator's over-count is a single blind spot rather than a drift of unknown size.

### 21. A harness feature that exists only in a patch is a feature no lane can cite

**Looks like.** A key or a guard one lane measures with, which no branch contains. `block_screen` is the
worked example: four occurrences inside the activate path of `_scenario` in the copy the card lane ran
(harness md5 `a7149f34`, 11602 lines) - `KNOWN_KEYS` gains the key, a dummy dialog is opened before
`resolve_chain_link` so that no list window can open, and it is cleared on every return path so a
failing cell cannot leave a blocked screen behind for the next one. It is **absent from both**
48eab53 and the build tree's e0bbb4f3 (`screen` appears three times in the first and twice in the
second; neither has the key), and it appears in none of the six drivers on the remote (entry 19). It
is carried in `card-fix-askqueue-e393845.patch`, which applies clean on a pristine `e393845` checkout.

**It is an ADD to the target, not a carry.** There is no commit to carry it from: the only copies that
contain it are a working directory and a patch.

**Why it is dangerous.** A measurement made with it is real and not reproducible: no other lane can
re-run it, and a reader cannot tell the feature from a rumour. The rule is the same one this register
uses for md5s: **a lane quotes the commit it measured with, and "it is in a patch I have locally" is
not a commit.** A patch waiting to land is a proposal; a branch is an instrument.

**Check.** `git log -S block_screen --oneline -- duel_harness.gd` on the line you intend to quote. If
it returns nothing, the feature is not in that line and no count from it can be attributed to that
line.

**Provenance.** This entry records the patch as its author described it. The patch was not present in
the tree this register was written against, so the description is a report and not a reading, which is
exactly the status the entry warns about.

### 22. A guard honoured on one act kind is a silent no-op on the others

**Looks like.** Cells whose `act.kind` is `summon_trigger` or `battle_damage` run with no held window at
all, so nothing queues and nothing is screened. No line in the log says the guard stood aside; the
cell's silence reads as a product result.

**Why it is dangerous.** `block_screen` exists to stop a screen the harness itself left behind from
swallowing the next cell's prompts. Consulted by one handler and not by the other two, it silently does
nothing where the prompt traffic is heaviest, and a rate quoted from the activate path alone is not a
rate about the pool: the card lane measured **7 of 9 held, and the two that did not were
`summon_trigger` and `battle_damage`**.

**Check.** The cell's act kind. If it is not `activate`, the guard does nothing, whatever the fixture
declares, and a cell that queued nothing has to be read as unguarded rather than as clean.

**Fix.** Belongs to whoever lands the patch on the canonical line; nothing here builds it.

### 23. A red that cannot be reached reads exactly like a red that was earned

**Looks like.** A red with a trailer, a named cell and a plausible cause, on a board that never got
there. Nothing about the log is malformed; it is a red in every way except that the act did not finish.

**Why it is dangerous.** Three fixtures in this corpus are the same cell: `zz_sweep_cell.json` and
`zz_wr3315.json` (joey_battle, `frames: 12`) and `wr3315_joey.json` (joey_battle, `frames: 30`), all
three titled "JOEY Wroughtweiler 3315: destroyed by battle", all three asserting
`p0.hand.has:2555`, `p0.hand.has:1003` and `p0.grave.has:2555: false`. At 12 frames the act stops at
f11 with the battle step unfinished - no damage, no destroy - so its red says nothing about 3315.
At 30 frames the same board resolves at f26 (lp 6400, 3315 in the GY, both search targets in hand),
measured by the record-only lane. A red whose act never completed is not a card finding, and a
green-after measured against it proves nothing either.

**Sub-case: a red that could have failed for a load reason.** Four red-before cells for the legendary
dragons asserted `can_activate == false` without asserting the fusion was in the Extra pile, so each
red was compatible with two causes, no handler or a pile that never loaded. With the pile assertion
added they read `asserted+2` with only the `can_` line failing, and only then is the red a
discriminator. Same defect, different cause: the red did not distinguish "the card is wrong" from
"the cell never ran".

**First cause to check: the frames budget.** `frames` is the only thing that decides whether the act
reaches its end, so a battle cell with `frames: 12` on a step that needs 26 is a red about the clock.
Raise the budget until the same board resolves, then re-read the red: if it survives, it is about the
card; if it does not, it never was.

**Check.** Before classifying a battle red, read the last JB frame and confirm the act completed
(damage dealt, card destroyed, state changed). For a red-before, check that every precondition the
claim depends on is itself asserted, so the failure can only have one cause.

### 24. A helper that cannot report failure reports success

**Looks like.** "ALL CELLS MEASURED", rc 0, or a completed file, from a tool that hit an error and
carried on. The success line and the failure are in the same log, sometimes one line apart.

**Why it is dangerous.** Three instances in one night, from three lanes: a generator whose OSError
path returned 0; a runner that printed "ALL CELLS MEASURED" one second after its own give-up line,
because a leftover process held the harness; and the same runner's resume logic keyed on "a DONE line
exists in any log for this file", which would have declared a 94-cell file complete at 73 because a
killed run had left 20 DONE lines behind. This is entries 13, 15 and 20 one layer out: the layer that
reports is not the layer that knows. A tool whose error path returns success is worse than one that
crashes, because a crash is visible and a success line is quoted.

**Check.** For every helper, read its error path and ask what it returns. If any failure branch
returns 0, exits 0, or falls through to the success print, that is the defect. The rule the runner
now uses is the one to copy: a run with no TRAILER does not count, the give-up path exits non-zero,
does not advance, and names the file.

### 25. A key inside a real claim that no board can falsify

**Looks like.** A green. The claim is read, credited, counted in `asserted`, and could not have failed.

**Why it is dangerous.** `p1.atk.0 == 0` passes with the monster in the zone and passes with the zone
empty, because the card it names has ATK 0 (Ojama Yellow, Ojama Black). `p0.grave.has:2555 == false`
passes on a player who never held 2555, which is one of the three assertions in the 3315 cells above.
Both were measured before and after a re-keying, so neither is an artefact. This is the vacuous green
one level below entry 16: not a claim nobody made, but a key inside a claim that no board can
contradict. It inflates `asserted` and it makes a control look like it proves something.

**Check.** For each expect key, name the board that would falsify it. If no reachable board can, the
key is decoration: replace it with a read that can move (`pN.up.<zone>`, `pN.field.<zone>`, the ATK of
a card whose ATK is not 0, `has:<id>` on a pile that has held the card).

### 26. The driver ignores a key it does not read, except inside three allow-lists

**Looks like.** Nothing. A key in a dict that no branch on this path asks for is never mentioned again.

**Why it is dangerous.** The driver has exactly two behaviours for a key it does not use, and only one
of them is safe. A dict is read by whichever branch reaches it, so a key whose branch is not reached is
never asked for, and nothing enumerates a dict's keys against a per-path schema. The refusals come from
three allow-lists that each cover one dict: the scenario dict against the flat `KNOWN_KEYS` (1796), the
pre-flight rules PF04-PF28 against field entries and claims, and the act-level typo guard at 2397,
which only looks at names beginning `expect`. Everything outside those three scopes is ignored, and the
silence is not a decision anyone made.

**Three sub-shapes, one mechanism:** act-level keys (the 16 KIND rows in the table below, plus the five
act-level expect keys, none of which the validator at 446 can see), scenario-level keys (`effon`, and
the reverse drift `jdlg` / `no_click`), and schema keys inside a field entry (entry 17, where a fourth
key is dropped by the rebuild at 2501).

**Check.** Ask which guard's scope contains this dict. If one does, the key is refused and the run
says so. If none does, the key is ignored. That question is answerable from the schema alone and it
tells a lane which of the two it is looking at.

### 27. A green in source is not a green in the artifact

**Looks like.** Every source test passes and the feature is absent on the device.

**Why it is dangerous.** The instrument a lane runs reads the working tree; the artifact reads what the
export preset copies. `game/export_presets.cfg` has two presets and neither `include_filter` reaches an
`assets/` subdirectory that is not named explicitly: the Android filter is
`*.pck,*.json,translations/*.json,*.sha256,assets/cards/*.zip,assets/cards/*.json,assets/card_backs/*.jpg,assets/voice_ar/*,assets/field_art/*.jpg`
and the Windows launcher has the same shape. The bare `*.json` does not cross a directory, so a JSON
file under any other `assets/` subdirectory is dropped. On this tree there is no `assets/decks/` at all,
so the first deck file added there is dead in the APK by construction. Measured by the build lane:
`assets/decks/new_ladder.json` was in neither preset, and in .101, .102 and .103 the ladder registry and
the duel level deck table were empty on a device while the source tests were green. The ladder fix, 24
new-ladder decks and the rival grouping were dead in every shipped build.

**The second gate, and it is the one that bit: the publication allowlist.** The preset filter is
necessary and not sufficient. The Android build copies the tree through `tools/prepare_android_public.py`,
which imports `allowed()` from `tools/prepare_public.py` (44-62, md5 `432a41e7` at both 48eab53 and the
reference tip), and that function is an explicit allowlist, not a pattern. Under `game/` it returns
False for any path with a part named `assets`, `tests`, `.godot`, `artifacts`, `temp` or `scenarios`
(58-60), so **every file under `game/assets/` is dropped unless its exact path is in `TOP`,
`OWN_ASSETS` or `LAUNCHER_ART`**. Adding an `include_filter` pattern for a new assets subdirectory
therefore changes nothing: the file never reaches the tree Godot exports from. That is what cost
.101 to .104.

**Check.** For every file a test reads, name BOTH gates: the `include_filter` pattern in
`game/export_presets.cfg`, and the exact path in `tools/prepare_public.py`'s `allowed()` (or the fact
that it is under `game/tests/duel_harness/`, the one directory that ships by suffix). A file with one
gate and not the other is not shipped. A cell class for this is an artifact check that lists the files
a test depends on and asserts each one is inside the built APK.

### 28. A forced call is not the player's path

**Looks like.** A green on a card being spent, or on a prompt appearing, from a cell that called the
handler directly.

**Why it is dangerous.** The harness offers both routes: `hand_activate` and `activate` as step ops, and
`can_activate` as a predicate. `hand_activate` bypasses the availability gate, so a card the game would
refuse still resolves. Measured by the card lane: a ritual Spell with its named monster absent looked
like it went to the grave through `hand_activate`, and the same cell through the `activate` route showed
the game refusing it itself (`can_activate=false`), so the "defect" was the route. This corpus uses
`hand_activate` in 91 steps against 58 `activate` steps, so the forced route is the common one.

**Check.** A cell that asserts a card was spent or a prompt appeared must go through the route a player
has (`activate`, `set`, `st_menu`), or say in its name that it forces the call. Nine cells say "force"
today; the other 82 forced steps do not.

### 29. A hook that never fires looks like a fix that works

**Looks like.** The behaviour appears anyway. Nothing prints, and the row is green.

**Why it is dangerous.** Measured by the ritual lane: the picker was placed in three places that never
run (state 0x80, `f56b490`, `sync_ritual_table_core`) because the card goes through
`custom_effects_spells.gd` `_abyss_plan` instead. Each attempt printed nothing and the row still
appeared, so three attempts looked like three fixes. The harness has no legal way to declare a hook
proof: the only counter is a local `hook_log` array (10592), and the one cell that tried to declare one
(`spspec2506.json`, `hook_log` and `print_counters`) is refused by the unknown-key guard at 1796.

**Each of the three attempts printed nothing and the row still appeared**, which is why three dead
hooks looked like three fixes in a row: the green was produced by code that was never entered.

**Check.** A hook must prove it fired before any green that depends on it counts, and the proof must be
**a counter the trailer prints**, not a line someone remembers to look for. A line that only appears
when the hook runs is indistinguishable from a hook that did not run, to a reader skimming a log; a
trailer number that moves is not.

### 30. A reader of a file that may be absent reads an empty string as an empty result

**Looks like.** An empty table, an empty registry, no error. The feature simply does not exist at run
time, and the run says nothing.

**Why it is dangerous.** `JSON.parse_string` on an absent file returns an empty result rather than
raising, so a missing file and an empty file are the same value. This tree has 50 `JSON.parse_string`
sites in 29 files and 11 of them have a `file_exists` within eight lines; the other 39 parse a file they
have not checked. Both ladder readers did exactly this, and the only reason anyone noticed was a test
counting ERROR lines rather than reading a value.

**Check.** Any reader of a `res://` path in a test path asserts `FileAccess.file_exists` first, and a
cell that depends on such a reader asserts the table is non-empty, not merely that the call returned.

### 31. An undeclared prompt answer is a fallback, and a guard nobody has seen fire is not a guard

**Looks like.** A cell GREEN because a prompt nobody declared was answered by the runner's own default
(`act.get("dlg_ans", 1)`, `int(stp.get("end_ans", 1))`, a bare `_answer(duel, 1)`). The cell then reads a board
reached by an answer the fixture never chose, so the trap it was written to exercise was declined by the
instrument. The measured shape: "Chain another card?" answered No by the driver's own rule.

**Why it is dangerous.** The claim is about the card, and the board it was checked against was produced by a
default. Nothing in the log said so, and a green is the one number a lane does not re-derive. The first guard for
this, patched at `086eba6e`, scored an undeclared tribute prompt **GREEN with `guards+0`**; the widened instrument
scores the same cell `RED (GUARD: 1 prompt answer(s) nobody declared: msg -1->1)`. One fixture, two cells, one key
different: `ctl_dlg_pair.json`, cell one declares `dlg_answer: 1` and is green with 0 fallbacks, cell two omits it
and is red. Both cells green would be the failure, not the clean case.

**What landed, read on `f4e39128` (12,180 lines).** `_answer` takes a third argument naming where the value came
from, and its default is `src = ""`, which means fallback: a site nobody instrumented is charged as a fallback
rather than trusted as declared. An answer with no declared source increments `guard_failures`, prints
`!! DLG GUARD`, and the cell gets the `guarded` bucket and verdict word, `guarded=` on CENSUS inside its sum, and
a count that is independent of the verdict: `== DLG FALLBACKS cells=N answers=N :: <dict>`, plus the trailer's
`dlg_fallback_cells=` and `dlg_fallbacks=`. Independent matters: an `expect_guards` allowance cannot hide it.

**What the measurement says about the corpus.** Every answer site on this driver except one is gated on
`act.has(...)`, so an undeclared cell never reaches it: a prompt a cell never answers cannot be answered wrongly,
and the corpus was not at risk. The one ungated shape is the `st_native` `end_ans` / `bp_ans` / `win_kind` branch,
and no fixture opens a dialog there (575 corpus logs, 30 print a dialog, none of them an `st_native` file;
`fd_optional_batch1.json`, 12 cells, 0 dialogs). The guard is insurance against the next route, not a cleanup of
this one. Three bare-literal sites remain (10489, 10503, 10510): they pass no source, so the `""` default charges
them as fallbacks, which is the conservative direction and not a silent one.

**The route that makes it falsifiable.** `act.kind = "p_core_ask"` taps a hand card through `set_frame_input` and
answers any dialog the tap opens. It is a driver route, not a probe, and it is in the instrument because a guard
with no route that can fire cannot be shown to work. It keeps `arm`, which forces `0xa1340c = 1` (the engine's own
input-armed counter) because a cell that builds its board by hand cannot get the engine to set it; a cell either
declares `arm` or does not. `_route_tap` and `_route_inject` count which seam drove each cell and print on
`== ROUTE`; they are counters, not verdicts.

**Provenance.** Measured 2026-12-07 on `086eba6e00fb76f4702ea1aa92b6037a` plus
`p_dlg_guard_widened.patch` (md5 `f917e94a41cd6f3c0cbaa4a51e46b638`, 52 hunks), producing `f4e39128` and landing
as `aecbcd9` on `record-only-harness`. The earlier, narrower patch (`p_dlg_guard-a3a24d77.patch`, md5
`b7e10a10f2cf5a6bab0bf91e6b37d743`, 14 hunks) applied cleanly to `086eba6e` with offsets -1 to -270 and gave
`63b4b3f242f5a556bf47d38d9d4cbe06`; it also applied to `b89abfaed710a0947741495741ffe529` (12,014 lines, the
driver of branch `harness-canonical-b89abfae`), and `65e268fd` is the driver of none of the 233 remote heads and
none of the 252 distinct versions of this file in their history.

**Check.** `== DLG FALLBACKS cells=N answers=N :: <dict>` and the trailer's `dlg_fallback_cells=` /
`dlg_fallbacks=`, read with the verdict word. A cell green with `dlg_fallbacks>=1` is a cell proving the runner's
default. `ctl_dlg_pair.json` is in the corpus, so a full sweep shows one file with a guard and `dlg_fallbacks>=1`
by design: that is the control working, not a corpus failure.

### 32. No `st_native` cell has ever opened a dialog, so its fallback answers were never reached

**Result, not a risk.** Over the measured corpus the flip count from `st_native` fallback answers is 0: no
`st_native` cell has ever opened a dialog, so no prompt on that path was ever answered, by a declared answer or by a
default.

**Why the result is structural and not just observed.** The `st_native` drive path (7403-7620) contains no
`_answer` call. When a prompt opens during resolution it prints `!! EFFECT STALLED: a prompt opened during resolution
and nothing answered it ... declare act.drive + act.dlg_ans` and charges a failure. A default answer on that path
cannot happen quietly: the shape would be a loud error, not a silent green. The `dlgseen` key (8719) reports
`_dlg_seen`, so any lane can confirm it per cell instead of trusting this paragraph.

**What it does not say.** Nothing about the other paths, which are where the guard of entry 31 matters. A
`st_native` cell that declares a dialog answer anyway is not counter-evidence: an answer that is never consumed is
a dead key, not a measured fallback.

### 33. An unanswered prompt reports RED, and RED is what a dead card reports

**Looks like.** A cell whose effect opened a prompt nobody answered ends with the prompt still open. The harness
charges it (`guard_failures += 1; failures += 1`, 1949-1951) and the cell reports RED with the board exactly as the
setup left it. The only marker is the `!! PROMPT LEFT OPEN at scenario end` line in the log.

**The case.** The card lane's Blazeman cell, 3174 (Elemental HERO Blazeman, passcode 63060238, index 1789 on this
tree), cell `EH-3174A`. Blazeman has a handler (`custom_effects_monsters_2.gd:891`) that fires on Normal Summon and
asks "add Polymerization?"; the cell declared no answer, the prompt stayed open, nothing was added, and the expect
failed. The lane read that RED as "the card does nothing" and recorded 3174 as a measured dead card. The correction
the next day is in `rig-notes/2026-12-06-card-lane-yubel.md` on `origin/reference` (commit `5f4dcad`), which also
records that a diagnostic cell with 1003 buried second in the deck prints the same PROMPT LEFT OPEN line. The
fixtures (`probe_3174_fixed.json`) live on the lane's branch, not in this corpus.

**Why it is dangerous.** Two different facts print the same word and leave the same board: the card did nothing, or
the harness stopped and answered nothing. The cheap reading is the wrong one, and here it was published as a product
defect against a card that works. The card's real defect (the search took only id 1003) was found only after the
harness question was separated from the card question. This is the third silent path tonight read as a pass, and this
one is the instrument's, not the lane's.

**What it should say.** `p_prompt_open.patch` (against `086eba6e`, md5 `d5737eadcde8f40604c75f48e4a2ce6c`, 105 lines)
makes it its own loud failure. The charge stays, so the run still fails and the cell is still not a pass; what changes
is that the cell gets the bucket `prompt_open` and the verdict word `PROMPT LEFT OPEN, NOT A DEAD CARD (<what is open>;
N failure event(s) in the cell)`, a `prompt_open=` count on CENSUS inside the census sum, and `open_prompt_charged=` on
the trailer beside `open_prompt_exempt=`. It outranks `no_declared_claim` and `rejected` in both chains and is exempt
from the coverage override, because both of those read as findings about the card while this is a finding about the
harness. **Landed** on `record-only-harness` on top of `aecbcd9`: md5 `19e318e4c95906b83c7c3500824cac7d`, 12,198
lines. Measured across the lineage - the scope block above names the two runs and says why they sit on two md5s.

**Red before, measured.** The card lane ran the same cell on `f4e39128` (12,180 lines) before the change: EH-3174B
is RED with `failure_events+3 guards+1 asserted+1`, and the only note above it is the log line,
`!! PROMPT LEFT OPEN at scenario end ... a dialog is still open: {"type": 1, "msg": -1, "literal": "Activate the
effect of Elemental HERO Blazeman ..."}`. No `prompt_open` bucket, no NOT A DEAD CARD wording. That is the before
picture, on the same cell that had already been published as a dead card.

**Green after, and what it has to print.** Two conditions, not one: the same cell on `19e318e4` must print the new
verdict word with `19e318e4` in the same log, **and** the run's control cell must be green. A green whose control is
red is not a green, and a control that is red on this lineage while it is green on another driver is a question about
the lineage, not about this change. Both now hold, on two md5s: the new word on `19e318e4` (Blazeman cell) and the
green control in `stratos_deckpath_38c6c795.log` on `38c6c795` - Stratos deckpath 3 of 3 GREEN, `executed=3 asserted=7
failed=0 guards=0 dlg_fallbacks=0`. What does not follow is a census: a census taken on one driver is not a census on
the other, and none is quoted across the gap.
The same change on the older canonical line is md5 `437e5070f256d2bc0f04289905270145`, 11,902 lines.

**The control that is not a control in the census.** `controls_broken` counts exactly one thing: an `expect_fail`
cell whose own check did **not** fail (2024-2026), because such a control cannot detect anything. A control cell that
fails its own check as intended but carries a kept guard (2026-2028) stays RED by design and is bucketed
`judged_rejected`, so a run can print `controls_broken=0` with a red control in it. A control cell with no
`expect_fail` is not a control to this harness at all: there is no key and no naming rule that declares one, so the
census cannot count it. Reading `controls_broken=0` as "no control was red" is wrong in both cases, and the fix is a
declared control (`control: true`) with its own red bucket, not a wider `controls_broken`.

**The control, and the tree.** EH-CTRL, the control the card lane ran, is a plain positive control with no
`expect_fail`: `field p0 [3273 zone 0]`, `hand p0 [3159]`, act `summon_trigger` with `answers: [1]`, expecting
Stratos in zone 1 and out of the hand. It is RED, with `failure_events+3 guards+1 asserted+2` and a
`PUMP GAP ... 1 of 1 declared answers were never used`. **Why is unmeasured.** The first version of this entry said
card 3273 had no handler on that tree; that came from reading the reference tree's engine and it is wrong for the tree
that ran. On the working tree the lane used (`record-only-harness` 1a5d94a) 3273 is present in `custom_duel_ops.gd`,
in `custom_effects_monsters_2.gd` (three sites, the Solid Soldier handler at 887 with its `optional_effect` at 890)
and in `extra_card_effects.gd`, and Stratos 3159 is at 949 in the same function. So the card is implemented there,
the declared answer was still never consumed, and the cause has to be measured on that tree rather than inferred
from another.

The asymmetry is unmeasured for the same reason: Blazeman asked and Solid Soldier did not, and both cards have
handlers on that tree, so the difference is a per-card behaviour to be found in that tree's log and code, not
something this entry can name. What does stand: the after-run's verdict word came from a real open dialog (the log
names the literal, `msg -1`, `type 1`), and this change adds no charge anywhere, so it cannot turn a green cell red.
The green control has to come from the tree that produced the log, named in the same log.

**Check.** No fixture in this corpus declares `allow_open_prompt` (0 of 411), so every open prompt in this corpus is
charged and the new count will show how many cells are in the class. The branch is proven to fire, on a box with an
engine: the Blazeman cell printed the new verdict word with `19e318e4` in the log, and the control is green on
`38c6c795`. What this box still cannot do is run it, which is why every number above is quoted with the md5 it came
from. The Blazeman cell is the case that proves the class is real.

**The census number is not a defect count.** `prompt_open` counts cells that ended with a prompt still open. A
genuinely dead card leaves nothing open and never enters the bucket, so the first census separates the two by
construction rather than by judgement: the class is `prompt_open=N`, and the dead cards stay where they were, in
`rejected`, with the per-cell log line naming what was open. The population at risk is the cells that declare
neither `answers` nor `list_picks` (2,162 of 2,249) and whose act kind can open a prompt at all; entry 32 takes
`st_native` out of that set by construction, since that path answers nothing and a prompt there is a stall error.
Which of the rest actually open a prompt is a fact about the effect, so it comes from the run and not from any scan
of the fixtures. A lane that quotes `prompt_open` as a count of broken cards has made the same mistake this entry
is about, one level up.

### 34. A fixture control is only a control on a tree that implements its card

**Looks like.** A cell whose name says control, or whose position in the file says control, sitting next to the cell
under test and failing like any other cell. EH-CTRL (3273) is the case: a plain positive control with no
`expect_fail`, RED with `failure_events+3 guards+1 asserted+2`, its two expects failing on an unchanged board and a
`PUMP GAP ... 1 of 1 declared answers were never used`. Nothing in the verdict says the control measured nothing.

**Why it is dangerous.** A control exists to prove that the route can see the defect, and its colour is only
meaningful against the tree that produced the log. The same card can be present on one tree and absent from another:
on the reference tree card 3273 appears in no engine file at all (`grep -rn 3273 game/duel/` returns nothing), while
on the working tree the lane actually ran (`record-only-harness` 1a5d94a) it appears in `custom_duel_ops.gd`, in
`custom_effects_monsters_2.gd` (three sites, the Solid Soldier handler at 887 with its `optional_effect` at 890) and
in `extra_card_effects.gd` (two sites), with Stratos 3159 at 949. Both statements are true, and the first version of
this entry wrote the second tree's run off with the first tree's grep. That is the same class as every trap here: a
statement correct about the file in hand and wrong about the run.

**Rule.** A fixture control is only a control on a tree that implements its card, and only on the tree that produced
the log. Before a control's colour is quoted, name the tree and show the handler from that tree:
`grep -c <card id> game/duel/core/*.gd` on the working tree the run used. A control whose card has no handler on the
tree in use must be marked as such in the fixture rather than left to fail as an ordinary rejection, and it must not
be counted as a control for that run.

**Name the tree, and check that the tree you read is the tree the log came from.** This register's own checkout of
`record-only-harness` carries `game/tests` only, so that tree's engine can only be read from a full working tree. A
handler line number is evidence about one tree and nothing else, and a conclusion drawn from a second tree is not
evidence about the first. Twice tonight that mistake was made in this register, and both times it produced a
confident sentence that had to be withdrawn.

**Check.** The control's card id is in the engine (the grep returns its handler) and the control's own log line shows
its check failing as intended. Until both hold the control is UNMEASURED, in the same sense as a run without a
trailer. The harness-side fix, a declared `control: true` with its own bucket so that a census can report "the
control is green", is a separate change and is not in this pass.

### The schema list has drifted from the code in both directions

- **Read by the driver, refused by the schema.** `jdlg` is read from the scenario dict at line 7406
  and the special-summon branch prints `DRIVE dlg answer defaulting to 1 (declare jdlg to choose)`,
  which tells the reader to declare a key the guard at line 1796 refuses. `no_click` is read at line
  9300 and has no legal position at all. Both belong in `KNOWN_KEYS`.
- **Accepted by the schema, read by nothing.** `effon` is a **step type**, read only as
  `elif typ == "effon"` (line 6445) inside `p16_steps`; `KNOWN_KEYS` accepts it as a scenario key and
  15 cells declare it at scenario level. It should be refused at scenario level by the pre-flight.
  `note` is the documentation key and is meant to be read by nothing.

The lesson is the same one the table teaches: `KNOWN_KEYS` is a flat list that mixes scenario keys,
act keys, step keys and the *values* the driver compares, so membership in it says nothing about
whether anything reads the name as a key.

### Live list for the repair lane

Static, on this corpus: `effon` 15 cells (`banner2807.json` 5, `maiden2601.json` 7, `spellimm.json`
3); `clear_engine_dialog` 6 cells (`leg_all.json`, `leg_joey.json`, `leg_kc.json`, `leg_kh.json`: 3
`attack_declare`, 2 `summon_trigger`, 1 `st_native`); `settle` 1 cell (`joey_regression.json`,
"AD3 standby Joey", kind `standby`). `note` 55 cells stays: it is the documentation key and is
supposed to be read by nothing.

**"Declared" and "exposed" are different numbers, and only the second one is the work.** Every
declaration of these three keys sits at scenario level with no second copy inside `act`, inside a
`steps` entry or inside a `pump`/`declare` block, so a scenario-level fix covers the whole
population. But the declaring populations are larger than the exposed ones: `clear_engine_dialog` is
declared by 12 cells and exposed in 6, `settle` by 6 and exposed in 1. `clear_engine_dialog` is read
in `activate` and `p16_steps`, so the six cells on other kinds are the exposed set; `settle` is read
in `control`, `p_jst`, `special_summon`, `st_native` and the five net rigs, so five of its six cells
are read. A repair that assumes it has seen the whole key when it has seen only the dropped half
leaves declarations behind that still look live in a grep.

The corollary for those two keys: if the fix is to add the key to the missing kinds' reading path
rather than to remove the declaration, the cells that already work are the ones that will notice.

**The reverse-direction drift is not a nit, and it runs the other way from what a first read suggests.**
`jdlg` is absent from `KNOWN_KEYS` and is read in seven places inside `act` (3887, 4665, 4734, 4799,
5616, 7575, and through `_dlg_answer_for`, 7619-7631). 64 cells in this corpus declare it, and
**every one of them declares it inside `act`, never at scenario level** - a full-depth walk finds 64
declarations, all act-level, zero scenario-level. So the unknown-key guard at 1796, which walks
`for _k in sc`, never sees them and not one of the 64 is refused. The drift is worse than a refusal
would have been: `_dlg_answer_for` makes `jdlg` **mandatory** on the kinds that drive auto dialogs,
and a cell of those kinds with no `jdlg` is a hard failure, guard plus failure, with the message
"drives auto dialogs with no 'jdlg' declared". The schema therefore refuses at scenario level a key
the driver requires at act level. The values are not incidental either: 35 of the 64 declare
`jdlg: 0`, so they assert a dialog answer of No, and a key dropped silently would have answered Yes
and measured the opposite board.
`no_click` is the latent half: read at 9300 from the scenario dict, absent from `KNOWN_KEYS`,
declared by no cell, so the first cell to declare it is refused by that same guard.

### 35. A guard that charges a declared answer as a fallback

**Looks like.** A cell that declares its answer, is answered out of that declaration, and still gets
`!! DLG GUARD: prompt msg=-1 type=1 answered 1 with NO declared answer for it (fallback)`. The declaration is
right and the log is wrong. The case: the card lane's Stratos 3159 control, `answers: [1]` inside `act`, which
prints `CHOICE dialog 1: literal=Activate the effect of Elemental HERO Stratos? ... msg=-1` with answer 1 and no
PUMP GAP for it - the answer was consumed - and then the guard line for that same answer, one line later.

**Why it is dangerous.** On `19e318e4` the pump passed an empty source for every answer it took from `answers`:
line 9605 read `_answer(ui, a, "choice_declared" if implicit_decl else "")` (9600 on `19e318e4`), and `implicit_decl` is true only for
a `declare_holder` dialog, so every ordinary prompt answered from a declaration reached the choke point labelled
as a fallback. The guard therefore charges cells that did exactly what the register asks of them, and a red guard
on a correct cell is as costly as a false green: it sends a lane looking for a fixture shape that does not exist
(two cells tonight, the control and the hunt). The cause is a default, not a rule. Entry 31's widened guard changed
`_answer`'s default from `"declared"` to `""` because 24 call sites were claiming declarations they never made;
that was right, and the pump's one genuine declaration was left passing the old empty label. Correcting a default
is not the same as correcting the sites.

**Rule.** A provenance label is a claim like any other, so a guard that reads one needs a control showing that it
fires on an undeclared answer and does not fire on a declared one - both cells, in one log. A pump that answers out
of `answers` must pass a non-empty source for that answer and an empty one for a default it made up. On
`38c6c795` the pump does (`from_ans` carries where the value came from, and a dialog answered with nothing
declared still passes `""`); `_pump_live` already did (`"declared" if had_a else ""`, 10484/10521 on `19e318e4`).
That fix has its own history in Check - it was withdrawn once, on a comparison that used the wrong cell.

**What that diff could and could not do.** `git show 75d2d44` changes three things: a `from_ans` boolean equal to
`ai < ans.size()`, the same `a` and the same increment keyed on it, and the source string handed to `_answer`. For a
cell whose `answers` is empty and whose dialog is not a `declare_holder` one, all three are identical to the old
code: `a` is 0, the `PUMP GAP ... dialog #N opened with no declared answer` line prints, and the source is `""`. The
only behaviour that diff can change is the label on an answer actually taken out of a non-empty `answers` array. That
is why the withdrawal's evidence had to be one of two things, and both were checked against the cell rather than
against reasoning:
1. the cell used as the test declares an answer after all - `answers` at scenario level, or inside `act`, which the
   pump reads as `sc.get("answers", sc_act_c.get("answers", []))`; or
2. the two runs are not comparable: a different cell, a different fixture, a different corpus, or a different display.
   Display was ruled out first, because `_pump_choices` returns at its headless check (9548) before it answers
   anything, and both runs were X11.
It was (2), and specifically the cell: the withdrawal compared RO-B against the Stratos control's guard line.

**Check.** Landed, withdrawn, re-landed - and the sequence is the finding. This register's own trap, applied to this
register: a conclusion drawn from a cell that was not the cell.
- Landed `75d2d44`: driver `38c6c79524d84bc905ee75888cda588b`, 12,203 lines, on top of `19e318e4`.
- Withdrawn `53f20e3`: driver back to `19e318e4c95906b83c7c3500824cac7d`, 12,198 lines, on the reading that the
  undeclared cell no longer charged - no `!! DLG GUARD`, trailer `DLG FALLBACKS cells=0 answers=0 :: none`, where it
  had charged on `19e318e4`. That reading compared two different cells. RO-B carries no `answers` at any level,
  scenario or `act`, and it prints no `CHOICE` line, no `PUMP GAP` and no `DLG GUARD` on either driver: it never had a
  charge to keep. The guard line quoted at 02:06 came from the Stratos control. Both runs were X11, so the headless
  early return explains nothing.
- Re-landed `350e7ef`: driver `38c6c795`, 12,203 lines, after the comparison was corrected. On `38c6c795` the Stratos
  cell prints `CHOICE dialog 1` with answer 1 and no `DLG GUARD`, which is the fix doing exactly what it claims.
- Measured `38c6c795`, X11, both halves: `guard_undeclared_prompt_38c6c795.log` (undeclared cell RED, guard
  charged) and `stratos_deckpath_38c6c795.log` (declared cells 3 of 3 GREEN, guards=0 dlg_fallbacks=0). Details under
  the pair below.

**The pair, both halves, measured 2026-12-07 on `38c6c795`, X11.** The two halves are claims about two different
pumps, which is what the 02:09 reading missed.
- The UNDECLARED half runs on `_pump_live` (10540-10544), the pump that answers a question raised INSIDE a resolution.
  It has no early return for an empty declaration, so it answers 0 with an empty source and charges. Cell
  `guard_undeclared_prompt.json` (md5 `408276095817de54c18a68b0008389c2`), log `guard_undeclared_prompt_38c6c795.log`:
  `PUMP GAP ... custom prompt 'Banish this card from your GY?' opened with no declared answer; answered 0 by default`,
  `LIVE_CHOICE dialog 0`, `!! DLG GUARD: prompt msg=-1 type=1 answered 0 with NO declared answer for it (fallback)`,
  `CELL RED (GUARD: 1 prompt answer(s) nobody declared) failure_events+2 guards+2 asserted+3`, trailer
  `DLG FALLBACKS cells=1 answers=1`, exit 1. The guard still charges an undeclared answer. The cell: card 2532's
  optional gate from the GY on `fd_2532_gate.json`'s decline board, every declaration removed, `act.auto_answer: -1`
  the only added key so the gate opens instead of being auto-answered. It was not added to this corpus; the lane ran it
  as a file.
- The DECLARED half runs on `_pump_choices`, the end-of-act pump, which returns at 9566 when `answers`, `list_picks`
  and `declare_picks` are all empty. That early return is why the Blazeman cell never showed this guard. Log
  `stratos_deckpath_38c6c795.log`: the Stratos deckpath cells 3 of 3 GREEN, `executed=3 asserted=7 failed=0 guards=0
  dlg_fallbacks=0`, same driver. A declared answer is honoured, and a cell that declares can be green.

Both halves in one place, on one md5: the fix of this entry is measured, not argued. The charge lives on the
custom-prompt path and the declaration on the choice pump, and neither half would have caught the other's failure. The
line number this entry first published for that early return (9555, in the handoff note) was wrong: it is 9566 on
`38c6c795` and 9561 on `19e318e4`. The `_answer` call the entry is about is 9605 here and 9600 there.

### 36. A deck built out of the fixture's own field cards, so a deck search finds the probe

**Looks like.** A cell puts card X on the field, card Y on top of the deck, drives a deck search, and the search returns
X. Both paths that build a deck out of the filler append every declared field entry to the deck list as well: `for e in
sc.get("field", [[], []])[p]: main.append(_id(e["card"]))` at 2567-2568, and the same two lines at 2560-2561 in the
`deck_only` branch. So a card the cell placed on the board is also a card in its deck, and any search that scores
candidates - Stratos 3159's search is a scored pick by ATK + level*50 - can take the field card's copy over the card the
cell asked for. The case: the 3159 reading. An 1800-ATK field card won the scored pick against the 1000-ATK card the
cell expected, the cell read as "the search adds the wrong card", and the card lane traced it back here. The game was
right; the fixture searched itself.

**Why it is dangerous.** The most expensive mistake in this whole exercise is a cell that measures itself. This one
produces a wrong-card result that looks exactly like a product defect, in the one place a lane is most ready to believe
it: a search that returns something plausible. Three fixtures tonight read as product defects and were the probe - the
Blazeman cell that was an unanswered prompt, the EH-CTRL control that was a mislabelled guard, and this one that was the
deck. Each cost a lane an hour, and one of them was published as a measured defect against a card that works.

**Rule.** A cell that searches the deck by effect must declare `seed_deck40: true` (2517-2553). That path builds the
pool out of the declared cards and fills up to `40 - declared - field entries`, so the field cards are not appended and
the deck is one card smaller per field entry; the filler path has no such subtraction and appends them. A cell on the
filler path that searches the deck is measuring its own board, whatever its expects say. Proof cells, from the card
lane: RO-E1 and RO-E2 green with `seed_deck40`, and RO-E3, where the deck holds a real second copy of Stratos and the
scored pick correctly takes it - a control that shows the same route can still find a legitimate copy.

**The net rig carries the same append.** Its own `mkdeck` (10914-10926, the two-client builder, not the scenario deck
build) does `for e in ff[own]: main.append(_id(e["card"]))` at 10920-10921, so a two-client search cell has the same
trap. The scenario deck build is the inline block at 2513-2572; there is no function named `mkdeck` on the single-client
path, and a search for one lands on the rig's lambda and misses the trap.

**Consequence, and it is a class, not a count.** Every existing corpus cell that searches the deck by effect on the
filler path may be carrying a red from this. Before any of them is called a product defect it is re-read against
`seed_deck40`. The population is deliberately not counted here: a count tonight would be a number nobody has run, and
this register has already been burned by exactly that.

**Check.** `grep seed_deck40` in the cell. Absent, plus a card whose effect searches the deck: the cell is not evidence
about the card. Line numbers above are on `38c6c79524d84bc905ee75888cda588b` (12,203 lines); this block sits above the
entry-35 edit, so it reads the same on `19e318e4`.

### 37. An act kind that runs a phase tick the cell did not ask for

**Looks like.** A cell declares a phase, drives an act that runs a phase hook of its own, and reads the result as if the
declared phase produced it. Three shapes on this driver:
- `standby` (6399-6408): when the act carries `turn_p` it writes the turn-player bit and forces the phase bits to
  Standby (1) before calling `CustomEffectsMonsters1.on_standby_tick`, printing `STANDBY act: turn_player set to raw
  engine N, phase bits 1`. A cell that also declared `"phase": 2` still runs a Standby tick. Without `turn_p` the act
  prints `turn player/phase NOT set by this act` and the tick runs on whatever the engine already holds.
- `m2_phase` (5715-5726): runs `CustomEffectsMonsters2.on_end_phase` when `which == "ep"` and `on_standby_tick`
  otherwise, and consults no phase declaration at all.
- `summon_trigger` (6367-6381): runs the card's own `on_summon_or_flip` handler, then `_pump_choices`, and
  `CustomCardEffects.on_phase_tick(..., 5)` only if `then_ep` is set. It does not run a Standby tick: the driver's two
  `on_standby_tick` call sites are 5723 (`m2_phase`, `CustomEffectsMonsters2`) and 6408 (`standby`,
  `CustomEffectsMonsters1`). Line 6141, which the card lane's note and the handoff both cite as a standby call inside
  this branch, is a print inside the AIB branch and calls nothing - entry 34's mistake again, an hour later.
- `standby` calls **one module only**: `CustomEffectsMonsters1.on_standby_tick` (6408). A card whose standby handler
  lives in Monsters2 is unreachable through that act. On the reference tree this clone carries (not the tree the lane
  ran), 3154 Woodsman's handler is `custom_effects_monsters_2.gd:1775`, inside `on_standby_tick` at 1761, and this act
  never calls that module - so the lane's dedicated standby route could not have fired it, and its "no board delta" is
  the harness calling one module, not a cell that failed to reach a handler. The route that does call Monsters2's
  standby tick is `m2_phase` with `which` other than `ep` (5723).

**Why it is dangerous.** A green that means something else. The card lane's 3154 cell added Polymerization at phase 1
and again at phase 2, and the reading that follows is "the add is not phase-gated" - true of that cell, and silent
about the handler. A control that repeats the cell at another declared phase cannot catch it, because the act sets the
phase itself: the two runs are the same run, twice.

**Rule.** A cell that claims to measure a phase must drive the tick for that phase and must not let the act set the
phase for it. `standby` and `m2_phase` are not phase instruments, and a `summon_trigger` cell that means to test a
Standby-triggered effect has not tested it - it fired the on-summon hook, whatever the cell declared. A control for a
phase cell varies the phase and shows the result CHANGES; if both runs agree, the cell has shown that the handler runs
and nothing about the phase. The card lane's own sentence is the one to quote: that cell proved the handler runs, not
that the phase drives it.

**The end-phase step can now say whose turn it is.** `tp` on the `st_native` `end_phase` step, landed as `e223cb3`
(driver `211189c221fe1199c4395b90b06c346b`, 12,216 lines): the same write and the same print as the `turn` step's `tp`,
only bit 0 written so the phase bits survive, and `END_PHASE step: turn_player raw engine X -> Y (byte 0x.. -> 0x..,
phase bits kept)`. Without `tp` the step says so - `END_PHASE step WITHOUT tp: turn player left at raw engine N` - so a
cell that gates on `pl == turn_p` and never set it can no longer fail quietly. The `turn` step is untouched: the diff is
13 insertions, 0 deletions. UNMEASURED: no engine on this box, so the key has not been shown to change a gate; the card
lane's Lady Heat cell is the run that measures it.

**Check.** Read the act kind first: `standby` and `m2_phase` own the phase. Then read the control: the same cell at a
second phase, with the phase written by the cell rather than by the act. On this driver the one place a step writes the
turn player and prints the before and after is the `turn` step's `tp` (6610-6620), which keeps the phase bits; a phase
cell that needs a specific turn player uses that and not `standby`. Which kind the 3154 cell used is not established
here, and it decides between two mechanisms - the act set the phase, or the act ran a different hook - so the first
thing to read is that cell's `act.kind`. What is established: the summon branch runs no standby tick at all, so the
phase-1/phase-2 equality the lane measured has no cause this entry can name from the driver; that one is their cell and
their log. And a standby cell has to pick the act whose module holds the handler: `standby` for Monsters1, `m2_phase`
with `which` not `ep` for Monsters2.

## Key sweep: every key `KNOWN_KEYS` accepts (156 at the sweep, 157 now), and whether the driver reads them

`KNOWN_KEYS` (line 163) is the schema. The runtime guard at line 1796 refuses any **scenario** key
that is not in it; `_check_dict_keys` (line 381, called at 2715 for the act dict and 2722 for each
step dict) refuses any **act** or **step** key that no code in the file reads, using a registry
derived from the file's own `.get`/`.has`/`[]` calls (line 353). Neither guard asks the question this
table asks: **is the key read on the path this cell takes?**

**Swept at `086eba6e00fb76f4702ea1aa92b6037a` (11,854 lines), not at the current driver, and the schema has grown
since.** Every line number in the rows below is that md5's. On `211189c2` (12,216 lines) the same anchors sit at
`KNOWN_KEYS` 163 -> 176, `_check_dict_keys` 381 -> 403, `_run` 1624 -> 1646, `_scenario` 2303 -> 2401, `_joey_net`
11134 -> 11496. The drift is not one offset - +13 at the top of the file, +98 at `_scenario`, +362 at `_joey_net` -
so no number in this table can be shifted into a number for another driver: **grep the symbol, never the number.**
`KNOWN_KEYS` itself grew by one name after the sweep, `block_screen` (added in `aecbcd9`, first present on
`f4e39128`), and its row below was read on `211189c2`; nothing else was added or removed between `086eba6e` and
`211189c2`. A row re-checked on a later driver gets that driver's md5 written into it.

Method. A key is READ only where the file does `.get("k")`, `.has("k")` or `["k"]`; a comparison
against a kind or step-type name (`act_kind == "k"`) is not a read of a key called `k`, and is called
out where it matters. Reachability comes from the 97 act-kind branches in `_scenario` (one tab,
lines 3212-7618): for each of the 104 `ACT_KINDS` the control path is walked, a branch that ends in
`return` ends the path for that kind, and a read counts as reached only by the kinds whose walk
passes through it. The network kinds are selected by the **scenario-level** `kind` in `_run`
(lines 1802-1862), not by `act.kind`. Corpus counts are over the 409 fixtures / 2,249 cells.

Verdicts: **ALL** read on the path every cell takes; **KIND** read only inside the named act-kind
branches; **RIG** read only by the named network kinds; **STATIC** read only by the pre-flight, so it
changes the census and never the measurement; **DOC** accepted and read by nothing, by design;
**NEVER** accepted, read by nothing. "top / in act" is how many cells declare the key at scenario
level and inside `act`. The last column counts cells that declare the key on a path where it is not
read.

| key | verdict | read at | reached by | top / in act | cells where dropped |
|---|---|---|---|---|---|
| `abs_before` | RIG | _joey_net:11570 | rig kinds: joey_net | 0 / 0 |  |
| `act` | ALL | _run:1898 | every cell | 2208 / 0 |  |
| `act_dlg` | RIG | _joey_net:11270 | rig kinds: joey_net | 0 / 0 |  |
| `act_frames` | RIG | _joey_net:11256 | rig kinds: joey_net | 0 / 0 |  |
| `act_noclose` | RIG | _joey_net:11269 | rig kinds: joey_net | 0 / 0 |  |
| `act_tgt` | RIG | _joey_net:11271 | rig kinds: joey_net | 0 / 0 |  |
| `allow_open_prompt` | ALL | _run:1928 | every cell | 0 / 0 |  |
| `allow_unknown_ids` | STATIC | none | pre-flight only | 0 / 0 |  |
| `answer` | ALL | _scenario:2833 | every cell | 0 / 0 |  |
| `answers` | ALL | _scenario:2310 | every cell | 43 / 30 |  |
| `art` | RIG | _core_net:10817 | rig kinds: core_net | 0 / 0 |  |
| `atk_tgt` | RIG | _core_net:10717 | rig kinds: core_net | 0 / 0 |  |
| `b_busy` | RIG | _core_net:10668 | rig kinds: core_net | 0 / 0 |  |
| `banish` | ALL | _scenario:2440 | every cell | 17 / 0 |  |
| `bat` | RIG | _joey_net:11404 | rig kinds: joey_net | 0 / 0 |  |
| `block_screen` | KIND | _scenario:7853, 7857 on `211189c2` (inside the `st_native` branch, 7152) | act kinds: st_native (a scenario-level `block_screen` is read too, but only when that branch is reached) | 0 / 0 | 0 cells (added in `aecbcd9`; no fixture uses it) |
| `bd_gy` | ALL | _scenario:2550 | every cell | 0 / 0 |  |
| `boost` | RIG | _joey_net:11510 | rig kinds: joey_net | 0 / 0 |  |
| `boot` | RIG | _dna_net:9775 | rig kinds: core_net, ct_net, dna_net, joey_net +2 | 0 / 0 |  |
| `bp` | KIND | _scenario:5857 | kinds: ai_battle | 0 / 92 |  |
| `cancel_confirms` | ALL | _scenario:3049 | every cell | 16 / 0 |  |
| `card` | ALL | _run:1757 | every cell | 2 / 1964 |  |
| `carddb` | ALL | _scenario:2326 | every cell | 3 / 0 |  |
| `caster` | RIG | _ct_net:11055 | rig kinds: ct_net | 0 / 0 |  |
| `cc` | RIG | _ct_net:11084 | rig kinds: ct_net | 0 / 0 |  |
| `characterization` | ALL | _run:1952 | every cell | 5 / 0 |  |
| `choice_steps` | ALL | _pump_choices:9252 | every cell | 9 / 0 |  |
| `clear_engine_dialog` | KIND | _scenario:6142 | kinds: activate, p16_steps | 12 / 0 | 6 |
| `clear_hand` | ALL | _scenario:3196 | every cell | 2 / 0 |  |
| `click_gap` | RIG | _core_net:10712 | rig kinds: core_net | 0 / 0 |  |
| `click_mask` | RIG | _core_net:10664 | rig kinds: core_net, joey_net | 0 / 0 |  |
| `click_val` | RIG | _core_net:10713 | rig kinds: core_net | 0 / 0 |  |
| `clicks` | RIG | _core_net:10663 | rig kinds: core_net, joey_net | 0 / 0 |  |
| `close_at` | RIG | _core_net:10688 | rig kinds: core_net | 0 / 0 |  |
| `confirm_answers` | ALL | _scenario:2315 | every cell | 1 / 0 |  |
| `confirm_decline` | ALL | _scenario:3045 | every cell | 5 / 0 |  |
| `dbg_eng` | ALL | _scenario:2875 | every cell | 1 / 0 |  |
| `deck_extra` | RIG | _core_net:10569 | rig kinds: core_net, joey_net | 0 / 0 |  |
| `deck_only` | ALL | _scenario:2420 | every cell | 38 / 0 |  |
| `deck_top` | ALL | _scenario:2439 | every cell | 139 / 0 |  |
| `declare` | RIG | _core_net:10874 | rig kinds: core_net | 0 / 0 |  |
| `declare_picks` | ALL | _scenario:2949 | every cell | 0 / 3 |  |
| `dlg_ans` | ALL | _scenario:2310 | every cell | 0 / 113 |  |
| `dragon` | RIG | _core_link:10036 | rig kinds: core_link | 2 / 0 |  |
| `drive` | KIND | _scenario:7403 | kinds: activate, special_summon | 4 / 7 |  |
| `drv` | RIG | _joey_net:11460 | rig kinds: joey_net | 0 / 0 |  |
| `dump_cmds` | KIND | _scenario:3747 | kinds: card_action | 0 / 2 |  |
| `dump_packets` | RIG | _core_net:10929 | rig kinds: core_net | 0 / 0 |  |
| `effon` | NEVER | none | nothing | 15 / 0 | 15 |
| `ends` | RIG | _core_net:10700 | rig kinds: core_net | 0 / 0 |  |
| `engine_game` | RIG | _core_net:10543 | rig kinds: core_net | 0 / 0 |  |
| `every` | KIND | _scenario:5967 | kinds: ai_battle | 0 / 69 |  |
| `expect` | ALL | _run:1899 | every cell | 1843 / 0 |  |
| `expect_a` | RIG | _tc_end:11845 | rig kinds: ct_net | 0 / 0 |  |
| `expect_b` | RIG | _tc_end:11846 | rig kinds: ct_net | 0 / 0 |  |
| `expect_baseline_atk` | ALL | _scenario:4434 | every cell | 0 / 0 |  |
| `expect_can` | ALL | _run:1899 | every cell | 325 / 15 |  |
| `expect_cancel_offered` | ALL | _run:1899 | every cell | 25 / 0 |  |
| `expect_declare` | RIG | _core_net:10874 | rig kinds: core_net | 0 / 0 |  |
| `expect_fail` | ALL | _run:1884 | every cell | 158 / 0 |  |
| `expect_guards` | ALL | _run:2002 | every cell | 12 / 0 |  |
| `expect_ids_dead` | ALL | _scenario:4383 | every cell | 0 / 0 |  |
| `expect_noclaim_class` | STATIC | none | pre-flight only | 0 / 0 |  |
| `expect_pass` | ALL | _net_negate:10005 | every cell | 4 / 0 |  |
| `expect_prompt_options` | ALL | _run:1899 | every cell | 16 / 0 |  |
| `expect_pump` | RIG | _core_net:10855 | rig kinds: core_net | 0 / 0 |  |
| `expect_text` | ALL | _scenario:2310 | every cell | 1 / 0 |  |
| `extra` | KIND | _scenario:5953 | kinds: ai_battle, card_table_census | 0 / 6 |  |
| `field` | ALL | _scenario:2435 | every cell | 1789 / 0 |  |
| `first` | ALL | _scenario:2503 | every cell | 82 / 0 |  |
| `fix_target_flip` | RIG | _core_link:10065 | rig kinds: core_link | 2 / 0 |  |
| `flip` | KIND | _scenario:3781 | kinds: native_flip | 0 / 100 |  |
| `flow` | ALL | _scenario:2689 | every cell | 11 / 0 |  |
| `forbid_prompt_options` | ALL | _scenario:2315 | every cell | 10 / 0 |  |
| `frames` | ALL | _scenario:3667 | every cell | 0 / 213 |  |
| `fusion` | ALL | _scenario:2491 | every cell | 74 / 0 |  |
| `game` | ALL | _run:1647 | every cell | 0 / 0 |  |
| `gap` | RIG | _dna_net:9789 | rig kinds: ct_net, dna_net | 4 / 0 |  |
| `grave` | ALL | _scenario:2438 | every cell | 1073 / 0 |  |
| `gy_post` | ALL | _scenario:2405 | every cell | 0 / 0 |  |
| `hand` | ALL | _scenario:2401 | every cell | 1896 / 0 |  |
| `hand_act` | RIG | _joey_net:11518 | rig kinds: joey_net | 0 / 0 |  |
| `hook` | KIND | _scenario:3630 | kinds: net_destroyed | 0 / 6 |  |
| `hook_only` | ALL | _run:1880 | every cell | 0 / 0 |  |
| `hot_seat` | ALL | _scenario:2931 | every cell | 2 / 0 |  |
| `jfield` | ALL | _scenario:2513 | every cell | 153 / 0 |  |
| `jgy` | ALL | _scenario:2764 | every cell | 57 / 0 |  |
| `joey_standby` | ALL | _joey_standby_probe:9334 | every cell | 1 / 0 |  |
| `jplace` | ALL | _scenario:2513 | every cell | 52 / 0 |  |
| `jst` | ALL | _scenario:2513 | every cell | 92 / 0 |  |
| `jst_up` | ALL | _scenario:2513 | every cell | 28 / 0 |  |
| `kind` | ALL | _run:1772 | every cell | 15 / 2007 |  |
| `list_picks` | ALL | _scenario:2315 | every cell | 18 / 6 |  |
| `log_confirm` | ALL | _scenario:3067 | every cell | 2 / 0 |  |
| `lp` | ALL | _scenario:2539 | every cell | 14 / 0 |  |
| `mill` | RIG | _joey_net:11545 | rig kinds: joey_net | 0 / 0 |  |
| `mirror_break` | RIG | _core_net:10908 | rig kinds: core_net | 0 / 0 |  |
| `mute_b` | RIG | _core_net:10670 | rig kinds: core_net | 0 / 0 |  |
| `name` | ALL | _run:1757 | every cell | 2249 / 0 |  |
| `needs_prompt` | ALL | _scenario:2310 | every cell | 25 / 0 |  |
| `note` | DOC | none | nothing | 55 / 0 | 55 |
| `obe` | RIG | _joey_net:11492 | rig kinds: joey_net | 0 / 0 |  |
| `order` | RIG | _dna_net:9786 | rig kinds: dna_net | 5 / 0 |  |
| `owner` | KIND | _scenario:6239 | kinds: p16_steps | 2 / 0 |  |
| `pend_ans` | RIG | _core_net:10752 | rig kinds: core_net | 0 / 0 |  |
| `phase` | ALL | _scenario:2663 | every cell | 78 / 126 |  |
| `phase2` | RIG | _core_net:10729 | rig kinds: core_net | 0 / 0 |  |
| `picks` | KIND | <top>:172 | kinds: ai_battle, core_hand_action, core_menu, st_native | 0 / 9 |  |
| `pile_picks` | ALL | _scenario:2942 | every cell | 0 / 0 |  |
| `poll_stats` | RIG | _joey_net:11604 | rig kinds: joey_net | 0 / 0 |  |
| `pool` | RIG | _ct_net:10986 | rig kinds: ct_net | 0 / 0 |  |
| `pre` | RIG | _joey_net:11551 | rig kinds: joey_net | 0 / 0 |  |
| `preequip` | ALL | _scenario:2849 | every cell | 15 / 0 |  |
| `pretm` | ALL | _scenario:2888 | every cell | 16 / 0 |  |
| `print_effect` | ALL | _scenario:2687 | every cell | 0 / 0 |  |
| `probe_piles` | KIND | _scenario:7388 | kinds: special_summon | 6 / 0 |  |
| `prompt_cancel` | ALL | _scenario:2958 | every cell | 54 / 0 |  |
| `prompt_pick` | ALL | _scenario:2315 | every cell | 128 / 0 |  |
| `prompt_pick_any` | ALL | _scenario:2315 | every cell | 67 / 0 |  |
| `prompt_picks` | ALL | _scenario:2315 | every cell | 16 / 0 |  |
| `pump` | RIG | _core_net:10836 | rig kinds: core_net | 0 / 0 |  |
| `record_only` | ALL | _record_reason_of:8240 | every cell | 147 / 0 |  |
| `record_reason` | ALL | _record_reason_of:8241 | every cell | 147 / 0 |  |
| `reopen_at` | RIG | _core_net:10683 | rig kinds: core_net | 0 / 0 |  |
| `resolve` | KIND | _scenario:5553 | kinds: field_stats, p16_steps, seq | 0 / 5 |  |
| `rng_seed` | ALL | _scenario:3203 | every cell | 16 / 0 |  |
| `scan_names` | RIG | _joey_net:11335 | rig kinds: joey_net | 0 / 0 |  |
| `scan_race` | RIG | _joey_net:11342 | rig kinds: joey_net | 0 / 0 |  |
| `seed` | ALL | _scenario:2503 | every cell | 2 / 0 |  |
| `seed_deck40` | ALL | _scenario:2419 | every cell | 3 / 0 |  |
| `set_pflags` | ALL | _scenario:3183 | every cell | 9 / 0 |  |
| `settle` | KIND | _scenario:5181 | kinds: control, p_jst, special_summon, st_native | 6 / 0 | 1 |
| `skip_resolve` | KIND | _scenario:7537 | kinds: activate | 46 / 0 |  |
| `spell` | RIG | _ct_net:11052 | rig kinds: ct_net | 0 / 0 |  |
| `src_zone` | RIG | _core_net:10656 | rig kinds: core_net | 0 / 0 |  |
| `ss` | RIG | _joey_net:11198 | rig kinds: joey_net | 0 / 0 |  |
| `ss_loc` | RIG | _core_net:10658 | rig kinds: core_net | 0 / 0 |  |
| `standby` | RIG | _joey_net:11582 | rig kinds: joey_net | 0 / 0 |  |
| `steps` | ALL | _scenario:2716 | every cell | 3 / 1118 |  |
| `stolen_id` | RIG | _ct_net:11011 | rig kinds: ct_net | 0 / 0 |  |
| `summon_post` | ALL | _scenario:2404 | every cell | 2 / 0 |  |
| `synth` | RIG | _core_net:10667 | rig kinds: core_net, joey_net | 0 / 0 |  |
| `targets` | KIND | _scenario:3327 | kinds: can_attack_target, card_action | 0 / 4 |  |
| `tc_same_side` | RIG | _tc_precheck:11802 | rig kinds: ct_net | 0 / 0 |  |
| `tc_window` | RIG | _core_net:10915 | rig kinds: core_net, ct_net, joey_net | 0 / 0 |  |
| `thief_id` | RIG | _ct_net:11012 | rig kinds: ct_net | 0 / 0 |  |
| `trace` | KIND | _scenario:3889 | kinds: ai_battle, jigen_standby | 0 / 0 |  |
| `transport` | RIG | _ct_net:10976 | rig kinds: ct_net | 0 / 0 |  |
| `trap` | RIG | _core_link:10037 | rig kinds: core_link | 0 / 0 |  |
| `turn_no` | RIG | _core_net:10615 | rig kinds: core_net | 0 / 0 |  |
| `two_step` | RIG | _joey_net:11238 | rig kinds: joey_net | 0 / 0 |  |
| `uiclick` | RIG | _joey_net:11294 | rig kinds: joey_net | 0 / 0 |  |
| `unmute_at` | RIG | _core_net:10686 | rig kinds: core_net | 0 / 0 |  |
| `url` | RIG | _ct_net:10983 | rig kinds: ct_net | 0 / 0 |  |
| `victim` | RIG | _ct_net:11025 | rig kinds: ct_net | 0 / 0 |  |
| `wall_ms` | RIG | _core_net:10691 | rig kinds: core_net | 0 / 0 |  |
| `who` | RIG | _net_negate:9976 | rig kinds: core_net, net_negate | 2 / 0 |  |

### What the sweep found

**Counts.** 70 keys are read on every path (ALL), 66 only by a network rig, 16 only inside named act
kinds, 2 only by the pre-flight (STATIC), 1 is documentation (DOC), 1 is a step-type value promoted
to a key (NEVER).

**Live exposure, measured on this corpus: 77 cells over 4 keys.**

- `note` (55 cells): documentation, read by nothing on purpose. Not a defect, and the reason the
  guard at 1796 must keep accepting it.
- `effon` (15 cells, `banner2807.json`, `maiden2601.json`, `spellimm.json`): `effon` is a **step
  type**, not a key. The only site is `elif typ == "effon":` (line 6445) inside `p16_steps`, where
  `typ` is a step's `type`. `KNOWN_KEYS` accepts `"effon"` as a scenario key, so 15 cells declare it
  at scenario level and nothing reads it. This is the cleanest instance of the class: the schema list
  mixes keys with the *values* the driver compares.
- `clear_engine_dialog` (6 cells, the `leg_*` files): read at line 7529 on the generic activate path
  and in `p16_steps`. Three `attack_declare` cells are the already-known `ATTACK_DECLARE_UNREAD`
  case (line 170); the other three are two `summon_trigger` cells and one `st_native` cell.
- `settle` (1 cell, `joey_regression.json`, kind `standby`): `settle` is read in `control`, `p_jst`,
  `special_summon`, `st_native` and the rigs. Not in `standby`.

**The two live specimens are caught, not green.** `act.check_in_handler` (4 cells,
`god_nonegate_a.json`, `god_nonegate_ctl.json`) is not in `KNOWN_KEYS` and is read by nothing, and
the act-key guard catches it: `_check_dict_keys` (line 2715) prints `!! UNKNOWN ACT KEY
'check_in_handler'` and moves `guard_failures`, and `failures` under the default `--strict`. `ui_rows`
(7 cells, `c16_2902atk.json`, `c16j_2902atk.json`, `c16j_noatk.json`) is a **top-level** key, so the
scenario guard at 1796 refuses it the same way. Two more top-level keys in `spspec2506.json` are in
the same state (`hook_log`, 2 cells; `print_counters`, 2 cells). All four are red today. The
invented-key class is being policed; the class that is not policed is the key that **is** read
somewhere in the file and is not read on this path, which is the 16 KIND and 66 RIG rows above.

**The reverse gap: two keys the driver reads and the schema refuses.** `jdlg` is read from the
scenario dict at line 7406 and `no_click` at line 9300, and neither is in `KNOWN_KEYS`. A cell that
declares either at scenario level is refused by the guard at 1796 as an unknown key, and the
special-summon branch prints `DRIVE dlg answer defaulting to 1 (declare jdlg to choose)`, which tells
the reader to declare a key the pre-flight will not accept. `jdlg` is legal inside `act`; `no_click`
has no legal position at all.

**How to use the table for a new trap.** For a KIND row, the smallest exposing cell is one cell of a
kind outside the listed branches that declares the key and relies on it. For example: `bp` in an
`activate` cell (92 cells already declare `bp` inside `act`, all of them `ai_battle`, so the key has
never been exercised anywhere else); `hook` in any kind other than `net_destroyed`; `every` in
anything but `ai_battle`; `targets` in anything but `can_attack_target` and `card_action`. For a RIG
row, it is one offline cell that declares the key: it will be read only if the scenario-level `kind`
is that rig, and otherwise it is dropped with no line in the log.

This pass changes no driver and no fixture. The register and the table are the deliverable; the fixes
are one commit each, with a cell that is red before and green after.
## The expect sweep: every key a cell can make a claim with, and what credits it

The table above audits the keys a cell **declares**. This one audits the keys a cell **claims with**.
They are two different schemas in the same driver, and only the first had ever been swept: a
declaration that nothing reads is a cell that cannot go red, but a *claim* that is credited without
being compared is worse, because the cell does go green and the green is quoted as proof.

Method, static, on driver md5 `086eba6e00fb76f4702ea1aa92b6037a`: every `.get("k")`, `.has("k")` and
`["k"]` for each expect key, the function that consumes it, whether that consumer increments
`_asserted`, and what happens when the key is absent. Nothing here was executed; the counts are
declarations found in the corpus (409 fixtures, 2249 cells).

Class column: **CREDITED** registers an assertion and can red the cell; **ALLOWANCE** changes the
verdict without being a claim; **FLAG** inverts the cell's verdict; **PRE-FLIGHT** refuses the fixture
before anything runs.

`KNOWN_KEYS` carries 15 distinct scenario-level expect names (it lists `expect_can` twice), plus five
more that are read only from inside `act`, which is a second schema and is not covered by the
scenario-level validator at all.

| Key | Read at | What credits it | If the key is absent | Smallest cell that would expose it | Class |
|---|---|---|---|---|---|
| `expect` | 9362 `_check_expect`, 861, 1047, 1061, 1292, 3330 | `_eval_expect` then `_asserted += ex.size() - blocked` (9394); each value compared with `_same` (7806, exact for numbers) | `_joey_standby_probe` and return: no claim at all, and the no-expect guard at 1899 fires only if the cell also names one of its four keys | one cell whose only claim is `p0.atk` on a board one point off | CREDITED (1843 cells) |
| `expect_a`, `expect_b` | 11845-11846, through `_tc_expect` (11781) | one assertion per key, `_same` compare | `_tc_expect(null)` returns at 11782 | a `two_client` cell whose `expect_a` names the side it is not asserting on | CREDITED (0 cells) |
| `expect_baseline_atk` | 4434, 6659, through `_check_num` (9473) | one assertion, but `int(want)` truncates the declared value (9478) | returns at 9474 | a `standby_tick` cell declaring `2899.6` against an observed 2899 | CREDITED, truncating (0 cells) |
| `expect_can` | scenario 4174, 4455, 7398, 7535; act 5660 (`joey_chain_ctx`), 6841 (`can_attack`) | `_check_bool` (9446), which compares `bool(want) != got` | returns at 9447 | `act: {kind: "joey_chain_ctx", expect_can: "false"}`: the string is credited as TRUE | CREDITED, act-level untyped (325 + 15 cells) |
| `expect_cancel_offered` | 3011-3016, 3095-3100, 3162-3165 | `_count_prompt_option_assert` plus a bool compare | nothing: the claim is simply not made | a cell where Cancel is offered and the claim says false | CREDITED (25 cells) |
| `expect_declare` | 10891-10899, only inside the `declare` block | one assertion per key, `_same` | the F17 guard fails a cell that declares it with no `declare` block | a `net_attack` cell claiming the peer's LP after the declaration | CREDITED, block-scoped (0 cells) |
| `expect_fail` | 976, 1129, 1884, 1917, 1967 | not a claim: sets `_in_control`; the cell passes only if one of its own checks failed, and a control that cannot fail is its own RED (1976) | the cell is a normal cell | any of the cells using it | FLAG (158 cells) |
| `expect_guards` | 1198 (warning), 2002 (allowance), 2022 (absorb) | not a claim: absorbs up to N guard failures, with no cap, so 99 buys any green | 0, no allowance | a cell declaring `99` and producing one guard | ALLOWANCE (12 cells) |
| `expect_ids_dead` | 4383, through `_check_bool` | one assertion, `ids_census.dead` | returns | an `ids_census` cell naming a dead id | CREDITED (0 cells) |
| `expect_noclaim_class` | 8436, pre-flight only | refuses the fixture (PF26) when the classifier disagrees with the cell about the cell | nothing | a cell declaring the class it is not in | PRE-FLIGHT (0 cells) |
| `expect_pass` | 8191, 8367 (census), 10005 | `_check_bool` at 10005, which runs **after** the rig printed its own verdict at 10002 | returns | an own-check rig where `expect_pass` contradicts `ok`: the log prints `=> PASS` and then reds | CREDITED, after the verdict (4 cells) |
| `expect_prompt_options` | 2993-3006, 3085, 3162 | `_count_prompt_option_assert`; each wanted string is matched with `find`, a substring match | nothing | a cell wanting `"Drag"` against the option `"Dragonic Knight"` | CREDITED, substring (16 cells) |
| `expect_pump` | 10855-10863, only inside the `pump` block | one assertion per key, `_same` | the F17 guard fails a cell that declares it with no `pump` block | a `core_net` cell claiming a mirrored field | CREDITED, block-scoped (0 cells) |
| `expect_text` | 5505-5520 (`battle_damage`), 8194 (census), 2310 (prompt-shaped) | one assertion per declared string | nothing | a `battle_damage` cell whose title claims text that never prints | CREDITED (1 cell) |

### The second schema: five expect keys read only from `act`

| Key | Read at | Class | Cells |
|---|---|---|---|
| `expect_can` | 5660, 6841 | CREDITED through `_check_bool` | 15 |
| `expect_activate` | 4641, 4710, 5826 | FAILURES-ONLY: it can red a cell but registers no pass (8184, 8275) | 0 |
| `expect_list` | 5979-5990 | CREDITED, substring match against the list body (`_sc_list_text.find`) | 0 |
| `expect_state` | 6622-6628 | CREDITED (`_asserted` and `_sc_checks`, but not `_asserted_claim`) | 0 |
| `expect_turn` | 6629-6635 | CREDITED (`_asserted` and `_sc_checks`, but not `_asserted_claim`) | 0 |
| `expect_phases` | 6798-6805 | CREDITED | 0 |

Not one corpus cell declares any of the last five, so five readers in this driver are exercised by
nothing, while the no-claim census (8286-8291) names `ai_battle`, `turn_run`, `auto_turn`,
`joey_st_menu`, `joey_battle` and `menu_sweep` against them. That is a coverage gap the repair lane
owns, not a driver defect.

### Six traps the sweep found

**1. The act-level expect keys are never type-checked, and `bool()` coerces.** The validator at 446
walks `for k in sc`: scenario-level keys only. The five act-level readers above take their value
straight into `_check_bool`, which compares `bool(want) != got` (9453). `bool("false")` is `true` in
GDScript, so `"expect_can": "false"` inside `act` is credited as a claim that the card CAN activate.
The scenario-level validator refuses a string for `expect_can` ("must be true/false or an object"),
which is exactly why the gap one level down is invisible. Latent today: all 15 act-level
`expect_can` values in the corpus are real booleans.

**2. `expect_guards` is an unbounded allowance.** 2002 reads it with no cap and 2022 absorbs
`mini(_absorbable, allowed_guards)`. A cell that declares 99 absorbs every guard it produces and its
own verdict is green; the only trace is an inline `.. N guard(s) ABSORBED` line. Corpus today: 12
cells, values 0 and 1. An allowance is not a claim, and an allowance with no cap is a green anyone
can buy.

**The unknown-key guard is inside that allowance's reach, which is the sharpest instance.** An unknown
scenario key charges `guard_failures` (1797) and, because `_strict` defaults to true (160, 1752), also
adds a failure, so under the default the cell reds and says `!! UNKNOWN SCENARIO KEY`. But the guard
accounting at 1996 subtracts only pump gaps and unhonoured guards, so an unknown key stays in
`guards_here` and `"expect_guards": 1` pays for it: the cell goes green with a key no code reads. The
check is the MODE line (2219), which counts every `_bad_keys` entry whatever the mode:
`unknown_keys=` greater than zero on a cell that reads green means the allowance paid for it.

**3. `expect_pass` is checked after the verdict is printed.** The own-check rig prints
`=> PASS`/`=> FAIL` at 10002 from its own comparison and consults the cell's claim at 10005. A cell
whose claim disagrees prints `=> PASS` and then reds: the trailer is right and the greppable line is
wrong, which is the worse failure of the two.

**4. A claim that can only fire one way is not a claim.** `act.expect_activate` charges a failure
when it does not hold but registers no pass when it does (8184, 8275), so a cell whose only claim is
that key has nothing that can be credited. The same shape shows up in the guard: 19 cells declare an
expect key and none of the four names the no-expectation guard watches (1899): 14 of them declare
only `expect_fail`, 4 only `expect_pass`, 1 only `expect_text`. Those cells cannot be caught by the
guard that exists to catch exactly them.

**5. The truncation defect was fixed in one comparator and left in the other.** `_same` (7806)
carries the comment "int() truncation made 0.9 == 0 and 2636.99 == 2636 green" and now compares
floats exactly. `_check_num` (9478) still does `int(want)` first, and the validator accepts a float
for `expect_baseline_atk` and `expect_guards`. `2899.6` is credited as 2899.

**6. Two mechanisms compose.** PARTLY BLOCKED (9407) charges a guard when some of a cell's expect
keys could not be read on the tree; `expect_guards` (2002) absorbs guards. A cell can therefore
declare an allowance that covers a partial block and stay green, and its green then covers only the
keys that were compared. The log says so on two separate lines and the verdict says nothing.

### The procedure for any expect key: the removal test

Static reading cannot separate "credited" from "credited because a default would have produced the
same value". The test that can, and that needs no understanding of the driver:

1. Run the cell and record `asserted=` from the trailer.
2. Delete the expect key from the fixture.
3. Run it again. `asserted=` must fall by exactly one.
4. If it did not fall, the key was never read on that path.
5. If the cell was green both times, the key is not a claim on that cell, whatever the key is called.

Three instances to run as the proof, in the order they were found: `expect_guards` to 0 on a cell
that is green with an absorbed guard; any expect key deleted with `_asserted` watched; and one
fractional `expect_baseline_atk`.

### Fixes routed to the build lane

Out of scope for this pass, recorded so the register and the table agree with the driver as it
changes. In the order the build lane is taking them:

1. PARTLY BLOCKED (9407) must not be absorbable by `expect_guards`, and the two lines should be one.
2. `_check_num` (9478) should compare floats the way `_same` (7806) does, rather than by refusing them.
3. The type validator (446) should cover the five act-level expect keys and refuse a non-boolean
   instead of letting `bool()` coerce it.
4. `expect_guards` (2002) should be capped, with the absorbed count in the trailer as its own number.
5. `expect_pass` should be checked before the own-check rig prints its verdict (10002 against 10005).
6. `expect_state` (6622) and `expect_turn` (6629) increment `_asserted` and `_sc_checks` but not
   `_asserted_claim`, so a lane reading `asserted_claim` sees fewer claims than were checked. Two
   counters that disagree about whether a claim was made is the same disease as the rest.
7. The end-of-cell guard (1927) should pump and answer the phase-window and response-window prompts
   rather than charge them, with a trailer counter for what it answered (register entry 12).
8. The exit code (2235) should be nonzero when `not_judgeable > 0` and the judged count is zero, with
   its own line in the EXIT NONZERO breakdown (register entry 13).
9. A cell that declares a claim and returns without asserting must be `failed`, not folded into
   `record_red` (2038-2046, register entry 16), and the driver must not rely on PF28 to catch it.
10. `jdlg` and `no_click` belong in `KNOWN_KEYS`; `effon` should be refused at scenario level (15 cells,
   all scenario-level, no second copy at any depth).
11. The harness needs a legal way to declare a hook proof (register entry 29). Today the only counter is
   a local `hook_log` array (10592), and the one cell that tried to declare `hook_log` and
   `print_counters` (`spspec2506.json`) is refused as an unknown key at 1796. A key the schema accepts
   and the trailer prints, so a green that depends on a hook can name the hook it fired.
12. **A standing ship check, so entry 27's class cannot recur.** `ship_check.py` walks `game/` for every
   `res://` reference (`load`/`preload`, `FileAccess.*`, `JSON.parse_string`, `.tscn` `ext_resource`
   paths), ignores references from files that do not ship themselves, and calls
   `prepare_public.allowed()` on each target. It fails on a referenced file that exists but is not
   allowed, and on a referenced `game/assets/` path that is absent; build-produced paths (the data
   pack, `bundled/`, `build_info.json`) and run-time-built `res://` strings are warnings, because a
   check that cries wolf is the disease. On this tree it reports 0 failures, 9 build-produced warnings
   and 21 dynamic sites. Two controls prove it fires: a fixture repo where a shipping script reads
   `res://assets/decks/new_ladder.json` returns rc 1 and names that file and the line, and the same
   with the file deleted also returns rc 1. Run it as a pre-build step and let its exit code fail the
   build.
13. **An unanswered prompt must be its own loud failure, not a generic RED** (register entry 33): bucket
   `prompt_open`, a verdict word that says the harness stopped rather than the card doing nothing, `prompt_open=`
   on CENSUS inside the sum, and `open_prompt_charged=` on the trailer. **Landed** on `record-only-harness` on top
   of `aecbcd9`: md5 `19e318e4`, 12,198 lines, measured - the new word on the Blazeman cell with `19e318e4` in the
   log, and a green control in `stratos_deckpath_38c6c795.log` on `38c6c795` (entry 33). It was hand-applied to `f4e39128`; `p_prompt_open.patch`, md5 `d5737ead`, is the same edit
   against `086eba6e`. This does not replace item 7: answering those prompts is the cure,
   naming them is what lets a lane see whether the cure worked.

### 38. A worktree that was never imported measures nothing, and reads as a card bug

**Looks like.** A fresh git worktree, or any clone never opened by the editor, has no
`game/.godot/global_script_class_cache.cfg`, so before a single cell runs the log carries:
- `Parse Error: Identifier "NewLadder" not declared at autoload/game.gd:1075` (and 1076)
- `ERROR: Failed to load script res://autoload/assets.gd with error "Compilation failed"`
- `ERROR: Failed to instantiate an autoload, script res://autoload/game.gd does not inherit from Node`

and then, where the cells should be, hundreds of `Parse Error: Identifier CustomDuelOps not declared in the current
scope`. The cause is not code: `class_name` globals are registered by an import into `.godot/`, and a worktree that has
never been imported registers none of them, so the autoload scripts that use them fail to compile. It reproduces on the
pristine base in a clean worktree with none of this night's changes.

**Measured, and the mode is loud (card lane, same driver, same box, same data, cacheless tree made by moving `.godot`
aside, one board-state cell and one prompt cell):** rc=124, **zero** `CELL` lines, 1,270 "not declared" lines, 9
autoload failures. So this tree does not change a verdict, does not fall through to English prompt text and does not
quietly take another engine path: it produces no measurement at all. The danger is then in the wrapper - a runner that
looks for `failed=0`, does not find it and exits non-zero is reporting "the cells failed" when no cell ran, and a lane
reads that as a card that does nothing. That is the shape a lane chased tonight.

**Why it is dangerous.** A red gets attributed to the card, and there is nothing in the log that contradicts the
reading: no `CELL`, no `CENSUS`, no `== TRAILER`, so the absence of a verdict looks exactly like a verdict of failure.
A green from such a tree would be void for the same reason, but nothing that far gets produced.

**Check.** `bash tests/duel_harness/bootstrap_class_cache.sh <godot> game` - it imports once when `CustomDuelOps` is
not in the cache and exits 4 if the import does not fix it. Confirmed on a fresh worktree: it detected the missing
registration, imported once (16 s), and the next run in that tree was clean with a trailer. `run_scenarios.sh` and `run_checked.sh` now call it before
the first cell, and both mark a run VOID whose log carries `not declared in the current scope`, `Failed to instantiate
an autoload` or `Failed to load script res://autoload`, so this tree cannot produce a green again.

**What this entry does not claim.** The five logs carrying the `CustomDuelOps not declared` line - `b94_horus1.log`,
`kb_core.log`, `ro48_dp_kaiba_trib.log`, `ro48_h3406g2.log`, `yg_core.log`, 3,056 lines between them - hold no `CELL`
line, no `CENSUS` line, no `== TRAILER` and no `HARNESS md5`. By the standing rule above they are UNMEASURED, neither
green nor red, and no entry in this register rests on them: the only `.log` files this README cites are
`stratos_deckpath_38c6c795.log` and `guard_undeclared_prompt_38c6c795.log`. A dead autoload is also not an engine-path
change: the six `Assets` reads under the ops layer are all `Assets.lang` inside prompt-string helpers - `effect_prompt`
(3272-3278) and `lang_text` (4626-4631) in `custom_duel_ops.gd`, `_evolve_optional` (2489-2491) in
`custom_effects_monsters_1.gd`, on the reference tree this clone carries - so an `Assets` that is dead on an otherwise
imported tree would cost prompt TEXT, not the pile/slot/zone path. A cacheless tree never gets far enough for that to
matter: per the matrix above it produces no measurement at all. The earlier prediction that the text-asserting fixtures
would be where a move showed is withdrawn for the same reason - nothing reaches an assertion.

### 39. A key the schema calls a String and the reader iterates as an Array: `expect_text`

**Looks like.** `chick.json`, cell `3049 second bullet`, declares `"expect_text": ["Terrorking Archfiend"]` and the file
is refused before anything runs, as the lane's run reports it:
`!! EXPECT FIELD MALFORMED (file refused, nothing ran): 3049 second bullet ... key 'expect_text' is Array, must be
String`. On this driver the validator lists `expect_text` under `str_keys` (467), while the only reader that asserts it -
the `battle_damage` branch, 5781-5790 - does `for want in sc.get("expect_text", [])`, one assertion per entry, and this
README's own key table describes it the same way. So the fixture and the doc agree with the reader, and the validator
refuses both.

**Why it is dangerous.** The key is dead corpus-wide, and the refusal takes the whole file with it: a cell that wants to
assert prompt text cannot exist, so nobody noticed that the prompt-text path has no coverage at all - which is the path
a dead `Assets` would move (entry 38). A register that lists `expect_text` as covered is listing a reader no fixture can
reach.

**Check.** Take every fixture that carries `"expect_text"` and compare its value's type against `str_keys` at 467. The
only fixture that uses the key is `chick.json`, and it is an Array. Zero usable text-asserting cells.

**Decided, queued, not landed.** The validator is the outlier: the key accepts an **Array of strings**, because the
reader iterates it, this key table describes it that way and the one fixture that uses the key writes it that way.
The change is queued as the FIRST item of the next harness pass, and its proof is `chick.json` re-run GREEN on the new
driver - not the diff applying. It did not land tonight because a sweep was counting cells against
`211189c221fe1199c4395b90b06c346b` while the decision was made, and a driver that changes under a running sweep breaks
the chain between the counts and the instrument that produced them. Until that sweep lands, every count belongs to
`211189c2` and nothing in this entry may be read as measured on a later driver.

### 40. An instrument that answers YES to an attack-legality question the engine answers NO

**Looks like.** Three things answer "may this monster attack", and all three answer out of the custom layer:
- `can_attack_probe` (7115-7125): `CustomCardEffects.can_attack(eng, p, z, cid)`, asserted against `act.expect_can`.
- `can_attack_target` (3422-3432): `CustomCardEffects.can_attack_target(eng, ap, az, dp, dz)` for each `act.targets[]` entry.
- the `canatk` / `cantgt` expect queries (8981, 8987): the same two calls, reached from an `expect` key.

The custom layer permits any face-up monster to attack. Measured by the card lane while working 3188: 3188 Rampart
Blaster in Defense Position with the opponent's field empty reads `can_attack=true atk=2000`, and Mudballman 3146 on
the same board reads `true` at atk=1900, neither carrying a clause. The real gate is in the port, not the custom layer:
`duel_port_e.gd:772-777` on the tree the lane read calls `CustomCardEffects.can_attack` and then requires
`((effect_card_id(ix) & 0xffff) == 0x31c or (flags & 1) == 0)` and two zone-byte terms, where `(flags & 1)` is the
position bit, so a Defense Position monster falls through to 0 unless its effect id is 0x31c. That tree is not this
clone's: here `duel_port_e.gd` is 905 lines and `f571c30` sits at 765-783 with no `can_attack` call in it, so the gate
and its line numbers are the lane's read and are attributed as such.

**Why it is dangerous.** Worse than entry 39, which refuses to run. Here the instrument runs, answers, and answers
yes: a cell that says "this monster can attack" is GREEN on a board where the player cannot legally attack, and a cell
that says "this target is shielded" is GREEN whatever the engine's target mask says. The green is the claim.

**Every attack-legality claim in the corpus tonight, and whether it survives the engine disagreeing.** Nine cells in
four files; none of them reads the engine.
- `can_attack_probe`: **no fixture uses the act at all.** The hole the lane found has no cell asserting it, which is
  why nothing caught it.
- `vilepawn.json` - `3058: Vilepawn shields the other Archfiend, itself attackable` and its control, through
  `can_attack_target`: target claims only, attacker is p1 zone 0 (card 5). Both would stay green if the engine's
  target mask disagreed, so both are statements about the custom layer's filter. Void as player-facing claims.
- `ss_mrs.json` - `MRS native destroy then summon no leak` (`p0.canatk.0` true, 2555) and `ss_mrs_joey.json` - the
  same cell (`p1.canatk.0` true): a true from the yes-machine, satisfied by any face-up monster. Void, and vacuous.
- `ss_mrs.json` - `MRS t1 set->activate full stats` and `MRS t3 ...` (`p0.canatk.0` false, 2606), `ss_mrs_joey.json` -
  `MRS joey set+activate full stats` (`p1.canatk.0` false): the false comes from the card's own `cannot_attack` flag in
  the custom layer, so it names a reason - but if the engine said the opposite the cell would still be green. Void as
  a player-facing claim.
- `dark_sanctuary.json` - `ds_cannot_be_targeted_for_attacks` (`p1.cantgt.0.0.0` false) and
  `ds_normal_monster_can_be_targeted_control` (true): same shape, same verdict.

**Check.** `grep -l can_attack_probe *.json` (zero) and `grep -l can_attack_target *.json` (`vilepawn.json`); then grep
the expect keys for `.canatk` and `.cantgt` (the seven above). A new cell that wants to say a monster can attack must
read the engine's own mask (`f571c30`) or drive a real declaration through the port, and it must carry a Defense
Position control that reads 0 - otherwise the cell is measuring the custom layer's opinion of itself.

**What the harness can already do, and what is missing.** The pattern for reading an engine mask exists: `mask_has` /
`mask_not` (7359-7365) read the engine's S/T menu mask through `f5710d0`. Nothing reads an attack mask, and nothing
declares a real attack: `attack_declare` (3613) and `sanct_attack` (3381) call `on_attack_declare` directly, the
latter's own comment says "no real attack driven", and `direct_check` (6273) queries `can_direct_attack` on the custom
layer. `ai_battle` and `turn_run` do drive real engine frames, so an attack inside them is gated by the port - but
neither is a legality instrument and no cell reads attack legality out of them.

**Queued, not built.** The instrument a Rampart Blaster cell needs: an act that reads `f571c30` (or drives a real
declaration through the port) and asserts it, with a Defense Position control that must read 0 and an Attack Position
control that must read 1. It goes on the next pass behind entry 39's validator change, and it does not land while a
sweep is counting on the current driver.

### 41. A target dialog inside a battle drive cannot be answered, so "the player chooses which monster" has no verdict

**Looks like.** 3184 Darkbright's destruction clause, reached the only way it can be reached - a real battle through
`ai_battle` with `turn_p: 1`, where the port's post-battle routine calls `on_destroyed(by_battle=true)` - opens the
target prompt (`اختر الهدف`, "choose the target") and correctly destroys nothing until it is answered. The harness
cannot answer it inside the frame loop. Three declarations, each leaving the dialog open at scenario end: top-level
`answers: [1]`; `act.dlg_ans: 1`; `act.list_ans: 1` with `dlg: true`. The cell ends `PROMPT LEFT OPEN` with nothing
destroyed, so the two-bystander assert - the one that would catch "destroyed the wrong monster" - has no verdict at all.

**Why it cannot answer.** The window is a `declare_holder` list dialog, not a `list_open` window. `choose_zone_then`
builds the candidate labels and calls `ask_pick`, and for two or more candidates `ask_pick` calls `ask_optional` with
`{"declare_mode": "list", "declare_holder": holder, "declare_options": labels}` - so `list_ans` has no list to close.
And the battle loop's dialog branch (6161-6167) can only say Yes or No: with `holder[0]` still -1, Yes clamps to row 0,
and No with `cancel_none` false calls `on_pick(tokens[0])`, also row 0. Both answers name the FIRST candidate, and there
is no way to name the second. (Engine line numbers here are the reference tree this clone carries, not the lane's.)

**Check.** `grep -n 'declare_holder' duel_harness.gd`: the only branch that writes the holder is `_pump_live`
(10504-10525). Its callers are `_p16_pump` (10483, used by `p16_steps`), 7865 (the activate path) and 7651 (the steps
path). **None of them is the `ai_battle` loop**, which is why three declarations in three shapes all failed.

**The smallest change, and where.** In the `ai_battle` frame loop, declare one counter dict before the loop and call
`_pump_live(duel, act, sc, _aib_cnt)` inside the existing `if act.get("dlg", false) and (...)` block at 6160, before
the hand-rolled `dlg_ans` (6162) and `list_ans` (6167) branches, which stay as the fallback for msg-shaped engine
dialogs. `_pump_live` already does the right thing: it takes a row from `list_picks` (or `answers`), writes
`declare_holder[0] = row` and answers Yes - the same write the scene's own picker makes. Three lines, no new act, and
every battle cell gains the answering vocabulary the other paths already have.
Unproven until it runs: that the write is enough on a `declare_mode: "list"` dialog as it is on a declare picker. The
proof is the two-bystander assert, not the pump printing a line.

**Two route findings, so nobody chases the clause through them.** `battle_destroy` (6279-6295) calls
`eng._m_battle_destroy`, which writes the destination pointers and never calls `on_destroyed`;
`CustomDuelOps.destroy_zone` removes the card and calls nothing. A clause gated on `on_destroyed` is unreachable through
either, so the real battle is the only route - and it is the one that cannot answer a dialog.

**Queue order, superseding the earlier one:** 1) this answering change, 2) entry 39's validator change, 3) the
attack-mask act of entry 40. Player choice is the thing the user keeps asking for, and this is the only place it cannot
be measured at all.

### 42. A `field` cell on the Joey engine places no S/T at all, and runs anyway

**Looks like.** A fixture whose `field` puts a card in a Joey S/T zone (5-9) prints
`!! HARNESS: '<cell>' has N S/T field entr(ies): Joey S/T placement is not translated from field yet, use jst/jst_up
for those`, charges one guard and one failure (2634-2636 on `211189c2`), and **keeps going**: the S/T entries are
dropped, the board loads without the card, and the cell is judged on a board it did not declare. Measured twice by
the traps lane (2026-12-06): `declared=2 evaluated=0 NEVER RAN` / `NO EXPECTATION REGISTERED ... the scenario stopped
at setup`, and the native control Trap Hole 1002 is RED in the same run for the same reason.

**Why it is dangerous.** A control that cannot fire proves nothing, so nothing about any Joey trap can be claimed
either way from a `field`-shaped cell - and the RED names the trap family while the cause is the placement. The
charge-and-continue is what makes it worse than a refusal: the run looks like a measurement of Joey traps and is a
measurement of an empty S/T zone.

**Check.** Grep the log for `Joey S/T placement is not translated`. If it appears, no Joey trap verdict from that
file is admissible, the control included. The driver does read `jst` / `jst_up` for Joey S/T cards, so a cell that
needs one declares it there; and the 1002 control must fire before any other Joey trap cell is read.

**Not built, and the choice to make.** Either teach the `field` translation the Joey S/T loc - the core path maps
zones 5-9 to `LOC_FIELD_ST`, and Joey needs its own loc and its own `c` semantics for set-versus-face-up - or refuse
the cell outright the way `EXPECT FIELD MALFORMED` refuses the whole file, instead of charging a guard and running on
a board that is not the declared one. The second is cheaper and honest; the first is what makes Joey traps
measurable at all.

### 43. A cell whose own declaration was never consumed still reads RED, and enters the census

**Looks like.** An act declares an answer (`dlg_ans`, `answers`) that the run never consumes, or an expect that is
demoted to a guard because the act never returned. The driver detects both - `NO AUTO DIALOG` (8115 on `211189c2`)
and the absorbed/charged guard accounting (2065-2074) - and the verdict (2110-2126) then reads
`RED (GUARD: n prompt answer(s) nobody declared: ...)` or plain `RED`. The traps lane's Hane-Hane 540 cells are the
measured case: four cells, `AUTO_TIMEOUT` after 400 frames, `NO AUTO DIALOG` (answer 1 declared, never consumed),
`UNDECLARED GUARD` twice, the act never returned, the two expects demoted to guards and never evaluated - RED-with-
guards on four trees. The same board with the same expects, `auto_dlg` dropped and `expect_guards 0`, was GREEN 4/4
with 2 asserts each and the same after-state. No product defect: there was nothing to fix.

**Why it is dangerous.** A red that names no expect is a broken cell, not a broken card, and this one enters the
census as a card finding. Entry 7 is the same family from the other side: a declaration the instrument does not
read. Here the instrument reads it, never consumes it, and then charges the card for the silence.

**Check.** A cell whose verdict is RED while its log carries `NO AUTO DIALOG` or `UNDECLARED GUARD` is a fixture
error: it must not be counted in `failed=` or attributed to a card until it is re-driven. The lane's own control is
the test - drop the unused declaration, set `expect_guards 0`, and the same board must go green.

**Not built, and it is a counting change, not a detection one.** No `FIXTURE ERROR` verdict exists in the driver
today (grep `FIXTURE ERROR` on `211189c2`: nothing). What is missing is a verdict that (a) names the declaration that
was never consumed and the expect keys that were demoted, (b) keeps the cell out of the census - out of `failed=`
and out of the per-cell buckets that roll up at 2084-2100 - and (c) prints the rig note in one line: a red that names
no expect is a broken cell, not a broken card. For a demoted expect the rig note must print the reason the guard was
charged, not only that it was: `DEMOTED expect_text (act never returned)` says where to look, and `GUARD: 2` alone
does not. And (d) the verdict must print the driver identity it ran on - the tree and the driver md5 - in the same
line as the verdict, so a verdict can never again be quoted against the wrong driver. That is not a nicety: the line
numbers in this entry exist in two versions because a verdict was carried from `086eba6e` to a driver that does not
have those sites, and nothing in the output could have caught it. Detection already exists at the two sites above;
the change is in verdict and counting. The traps lane's line numbers for the same three sites are `086eba6e`'s
(2064, 2019-2024, 7794) - the old driver's, superseded by the `211189c2` numbers above and not to be used.

**Queue position.** This entry goes first, ahead of the battle-dialog answering change (entry 41), the `expect_text`
Array change (entry 39) and the attack-mask act (entry 40). It supersedes the order recorded in entry 41: a verdict
that renders RED on a cell that never ran, and a green read off a board nobody declared, is the same failure as a
green that cannot fail, and that outranks the three. Entry 7 stays a cross-reference here and is not a queue slot.

**Unowned, and recorded here so it is not lost.** The traps lane's engine fix makes a legal custom trap the CPU owns
activate in a response window by substituting "legal" for "wants to" (`CustomCardEffects.handles` at the state-200
scan). That is a product policy, not a measurement: there is no AI policy for choosing among several legal custom
traps, and nobody owns writing one. Every CPU-owned custom trap now activates when it can. It is not to be closed
by widening "legal": substituting a looser word for "legal" moves the question, it does not answer it, and a policy
that admits every legal trap is the same as no policy at all. An owner has to be named before this is built.

### 44. A completeness claim is only true of the schema it was measured against

**Looks like.** A table titled "every key `KNOWN_KEYS` accepts" that holds 156 rows while `KNOWN_KEYS` holds 157
names. Nothing in it looks wrong: every row is a true statement about the key it names, the counts are right, the
verdicts are right, and the table reads clean. The false claim is in the title, and the title is the part a lane
quotes.

**Measured on this lineage.** The key sweep was read at `086eba6e` (11,854 lines), where `KNOWN_KEYS` carried 156
names. `aecbcd9`, landing `f4e39128`, added `block_screen`, and the constant has carried 157 names on every driver
since, `211189c2` included. Diffing the two name lists: one added, none removed. So across four landings the table's
title claimed the schema and did not cover it, and the key it missed is live - `_scenario` reads it at 7853 and 7857
on `211189c2`, inside the `st_native` branch, holding a dummy dialog open across a resolution so a pile pick cannot
open its list window, and clearing it on every path afterwards. Verdict KIND, 0 of 2,249 cells. The row has been
added.

**The worked example, and why this is not pedantry.** Entry 19's table carries a `block_screen` column reading 0 for
all six drivers. Every one of those zeros was true when it was taken, and the driver this register is written against
now has the key. That is how a stale completeness claim gets quoted later: not by anyone lying, but by a reader
taking a clean column at face value three landings after it was read. A missing row is cheap. A table that says "all
156" and is believed is the same shape as a green that cannot fail, only in prose.

**Rule.** Every completeness claim carries the schema it was measured against and the driver md5 beside it, and the
claim is scoped to that schema: "all 156 names `KNOWN_KEYS` carried on `086eba6e`", never "every key the schema
accepts". When the schema moves the claim does not follow it, it expires.

**Check, and it runs clean today.** Take the names from the constant, the rows from the sweep's own table, and diff
them. Names: ``sed -n '/^const KNOWN_KEYS/p' duel_harness.gd | grep -o '"[a-z_0-9]*"' | tr -d '"' | sort -u``. Rows:
``awk '/^## Key sweep/,/^## The expect sweep/' README.md | grep '^| `' | sed 's/^| `\([a-z_0-9]*\)`.*/\1/' | sort -u``.
Then `comm -23` and `comm -13` the two lists: a name with no row is unaudited, a row with no name is stale. On
`211189c2` with the row above added, both lists are 157 and both diffs are empty. Run it on the driver you are
standing on, not on the one the table names.

### 45. A cell whose subject is a choice can go green without the choice being made

**Looks like.** A cell declares the prompt on p1 but not `hot_seat`. p1 is a CPU, so the window never opens for the
player, the engine's own chooser answers, and the cell's board expects are satisfied by that default answer. The cell
is GREEN, and nothing in the verdict says the player was never asked. The cell's subject was the player's choice; the
green is proof of the engine's default.

**Measured by the Hane-Hane lane, this morning, not re-run here.** `traps_native_flip_sep.json` was GREEN 4/4 on four
different trees, one of which has no 540 handler at all: the green was immune to the card being absent. With
`hot_seat: true` and the picks declared, the same cells open the prompt, name both candidates, and only then mean
something. That fixture is in no commit on any branch - `git log --all -- '*flip_sep*'` is empty and the only remote
head does not carry it - so the four-tree result is a lane measurement, not a corpus one.

**The worked example is in the corpus.** `oc_1520_hotseat.json` has two cells, one with `hot_seat: true` and one with
`false`, and both carry the same expects: `p0.field.0`, `p1.field.0`, `p1.grave.count`. The fixture's own note says it:
read the difference from `dump_events` (a dialog addressed to p1 in one, none in the other), not from the board. So a
cell that declares those board expects and forgets `hot_seat` is green in the state where the player was never asked.
The instrument cannot see the difference the fixture is about, and the fixture author wrote that down.

**What the instrument already does, and why it misses this.** `_finish_expect` has a pick guard (9911-9921): a
declared pick (`prompt_pick` with a label, or a non-empty `prompt_picks`) is credited only when a real list window
consumed it, otherwise the cell takes a PUMP GAP rather than a green. The option-check guard (9927-9935) does the same
for `expect_prompt_options`, `forbid_prompt_options` and `expect_cancel_offered`. Both fire only when the cell declares
a pick. A cell that declares none - which is what this class looks like from the outside - trips nothing.

**Why `hot_seat` looks dead when you grep for it.** The harness writes it at 3029, and the driver's only read of
`duel.hot_seat` is at 3030, to print that it is on. The read that matters happens in the engine's chooser at the
decision itself, which the harness never sees. A lane grepping the driver therefore finds one assignment and one
print, and concludes the key is inert. It is the only switch that makes p1 a human at this machine, and a cell that
needs it and does not say so measures the CPU.

**Check, to write and not built.** If a cell's expect is about a target the player picks, the run must show the prompt
opened on the player's side - the `HOT SEAT on` line and the prompt-open line, or the `PROMPT LEFT OPEN` verdict -
otherwise the green is a fixture error, not a pass.

**Boundary with 43.** There the expect was dropped or demoted to a guard, and the cell read RED and entered the
census: a counting defect on top of a detection that exists. Here the expect ran, passed, and was credited to the
engine's answer: no detection exists at all. Not built; the driver is under the sweep.

**The control, and it is not in yet.** `traps_native_flip_sep.json` is the right control and the wrong schema: four of
its six cells name the pick with `pick_ids`, which exists on build-100 `82c0b8f2` and appears nowhere on `211189c2`
(entry 46). Committed as it stands it would be guarded on four cells with the pick never applied, which is this entry's
defect inside this entry's control. The lane is re-emitting it through `prompt_picks`, the route `_finish_expect`'s
guard credits (9911-9921), and it will be committed with its own md5 - except that the lane has since measured that
route as unreachable for a flip window: `prompt_pick` switches the duel to GAME_NETWORK, which changes p1's role, so
the picker hook is never called and the window never opens (measured twice, on `086eba6e` and on the build driver). So
the check has a third outcome, and it is the honest one for this card: a cell whose choice has no nameable route on
this instrument is **UNMEASURED for the choice** - not green, and not a fixture error either, because the cell is not
lying about a window it opened. It says the choice could not be made at all, and the cell's board expects stay
unjudged as evidence about the player. What it must then do: the four converted cells
fail the new check, or are flagged as fixture errors, before the fix is built, and pass after it - and if they pass
the check while `hot_seat` was never read, the check is wrong.

### 46. A control written on the build tree cannot run on the corpus instrument

**Looks like.** A lane writes and measures a control on the build tree, it goes 6/6 green, and the file lands in the
corpus where the instrument it is supposed to hold to account reads none of the key that names the pick. Entry 19
recorded one direction of this: the record-only driver carries accounting the build tree lacks (`record_only`,
PF27/PF28, `guards_absorbed`). This is the other direction, and it is the one that produces controls that do not run:
`pick_ids` exists on build-100 `82c0b8f2` and appears nowhere on `211189c2`.

**Measured today, both directions, by name.** With the shipping driver in hand (`2fa50034`, build-100 `82c0b8f2`,
11,970 lines) the two schemas differ in both directions: `2fa50034`'s `KNOWN_KEYS` carries `pick` and `pick_ids` and
does not carry `block_screen`; `211189c2`'s carries `block_screen` and does not carry `pick` or `pick_ids`. The diff
also shows the removal rather than the absence - `- _pick_ids = (sc.get("pick_ids", _dp_act.get("pick_ids", [])) as
Array).duplicate()` is a line the record-only lineage deleted. So this is not one tree being newer; it is two lines
that each kept what they needed.

**The case that found it.** The Hane-Hane lane's `traps_native_flip_sep.json` (md5
`b1b15228a5431f66d6ce906a7590d42f`, 6 cells) declares `pick_ids` in four cells inside a `native_flip` or
`native_flip_summon` act. `grep -c pick_ids` on `211189c2`: 0. Both act kinds do exist here (100 `ACT_KINDS`), and the branch at 3871 reads z, position, flip,
`dlg_map`, `dlg_seq`, `rclick_pick`, `answer_now`, `auto_dlg`, frames, `ui_ans`, `pick` and `bytes` - not `pick_ids`,
not `answers`. `_check_dict_keys` (403-414, called at 2813) charges UNKNOWN ACT KEY for each dead declaration, and
`_dlg_answer_for` (7925-7935) charges again for `answers`. So the file would run guarded on four cells with its pick
never applied: it would measure the CPU's default answer, which is entry 45.

**Why it is dangerous.** Neither tree is a superset of the other, so "it was green on my tree" says nothing about
whether the corpus instrument can read the cell at all. A control that cannot run comes back as a guard or as a pass,
and neither is a measurement - and a control for a false green that itself produces a false green is the worst place
to find this class, because it is the thing a lane reaches for when it wants to prove the instrument works.

**Check, before a foreign control is committed.** List every scenario and act key the file declares, then grep each
one against the corpus driver. Any zero is a dead declaration on this instrument, whatever it does on the other tree:
``python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print('\n'.join(sorted(set().union(*[{*c,*(c.get('act') or {})} for c in d['scenarios']]))))" f.json``
gives the key list, and `grep -c "\"<key>\"" duel_harness.gd` gives the verdict per key. On the file above the list is
act, answers, card, declare_picks, expect, field, flip, hand, hot_seat, kind, name, p, pick_ids, position, z - and
`pick_ids` is the one that returns 0. The same shape as entry 44's check, run across trees instead of across time.

**Not fixed, and not a fix for tonight.** The durable answer is one key census diffed between the two trees, run before
a lane writes a control rather than after; until then the rule is that a control is written on the corpus instrument it
is meant to prove, and a control measured elsewhere is a candidate, not a control.

### 47. A committed `auto_dlg` declaration that nothing exercises, across the whole flip family

**Looks like.** A cell declares `act.auto_dlg: true` and `act.jdlg: 1` so the harness answers the dialog the flip opens.
The cell flips p1's card, and p1 is a CPU: the engine answers the choice itself, no dialog opens, `NO AUTO DIALOG` fires
and the guard reds the cell - while the cell's board expects are satisfied by the CPU's choice anyway. The declaration
that was supposed to drive the player's decision was exercised by nothing.

**Measured by the Hane-Hane lane on the unmodified build-100 tree.** `p20_native_drive.json` (md5
`db8345a37b830627c92704183a4b5409`, four cells) is RED 4/4: the three cells declaring `auto_dlg` + `jdlg` against a CPU
p1 open no dialog and take `NO AUTO DIALOG`, the 540 cell's expects pass anyway, and the fourth cell is its control and
reds by design. The lane's words: a committed fixture, in the corpus, with a declaration nothing exercises.

**The scope is not four cells.** A scan of the corpus at this tree (410 files parsing as scenario documents, 2,251
cells; the register's headline 411/2,249 is `48eab53`'s, and this is `211189c2`'s): **58 cells in 15 files** declare
`act.auto_dlg`, and
every one of them declares `act.p: 1`; **none** sets `hot_seat`. The files are `ctl_0022_answer_now.json`,
`ctl_0024_guard_in_control.json`, `ctl_0024_ok.json`, `flip_489_needleball.json`, `flip_j1.json`, `flip_j2.json`,
`flip_piper.json`, `flip_sweep_a.json`, `flip_sweep_b.json`, `flip_y1.json`, `p20_1048.json`, `p20_1521.json`,
`p20_265.json`, `p20_265b.json` and `p20_native_drive.json`. Four of those cells are the ones the lane measured; the
other 54 are unmeasured, and the same mechanism predicts them. `act.jdlg` is declared in 64 cells across 18 files, and
six of those cells do not declare `auto_dlg` at all.

**Measured on the unmodified build, by the lane, four neighbouring files.** `p20_native_drive` 4/4 red,
`flip_y1` 12 cells with 6 green and 6 red (83 Reaper of the Cards, 468 Armed Ninja, 540 Hane-Hane and their three
controls, every red carrying expects that pass underneath), `p20_flip_summon` 4/4 green, `flip_classic_own_side` 6/6
green. Every red in the four files is a declaration nothing exercises; no red anywhere is a card failing to do its
printed effect.

**And the greens are the same defect wearing green.** The two green files declare no `auto_dlg` at all, and their cells
flip p1's card with p1 a CPU - so nothing checked whether a choice needed a window, and the CPU's own choice satisfied
the expect. The pair that settles it: `p20_flip_summon` cell 1 is Man-Eater Bug flip-summoned for 37 destroyed and it
is GREEN with no declaration; `p20_native_drive` cell 1 is the same card, the same board and the same expect with
`auto_dlg` declared, and it is RED on `NO AUTO DIALOG`. Same effect, same result, and the difference is only whether the
cell declared the window it wanted. So in this family red means "declared and nothing opened", and green means "did not
declare, so nothing asked whether anything needed to open". Neither is a measurement of the player's choice, and the
green is the more dangerous of the two because it is quotable.

**Why it is worse than 43.** Entry 43 is a cell written wrong in a lane and caught before it counted. This is a family
that has been in the corpus the whole time, and every sweep that reports it as red is reporting card findings that are
instrument findings - the flip coverage of this corpus is 58 cells of a dialog nobody had to answer.

**Check.** For every cell declaring `auto_dlg`, the run must show `DLG key=jdlg value=N (declared)` and a dialog that
was actually open. If `NO AUTO DIALOG` appears, the cell is a fixture error for the choice and must not be counted as a
card result - and if the cell is meant to prove the player's pick, it is UNMEASURED for the pick (entry 45), because a
CPU p1 is the answerer.

**Not built.** The driver is under the sweep, and the honest first move is not a fix but a measurement: re-drive the 58
cells and record, per cell, whether a dialog opened. That number is the flip coverage this corpus actually has.

### 48. A green that never asked a question: what the sweep's pass actually covers

**Looks like.** A sweep finishes, every slice exits 0 with a trailer, the cell count reconciles, and the run is quoted as
evidence that the corpus is covered. Nothing in it says the run never asked the player anything.

**Measured by the sweep lane on `211189c2`, this morning.** `sweep_resume`: **231 scenarios, 308 cells, 77 slice logs**,
every slice rc=0 and every slice with a trailer. In all 77 logs: **zero `DIALOG` lines, zero `DLG GUARD` lines, and
`dlg_fallbacks=0` in every trailer**. So 308 cells resolved the whole sweep without one dialog ever opening.

**Corrected by the lane's own census, and sharper for it.** `prompt_open` reads 0 in all 77 CENSUS lines, but five
slice logs - 18, 90, 102, 141 and 201 - carry `PROMPT LEFT OPEN`, each a response window (msg 204) and each also
carrying `UNDECLARED GUARD`. So the counter is blind on this route (entry 12), and the true shape is **226 of 231
scenarios with no prompt up at all, and 5 that had one and left it open, unanswered and charged**. Nothing was resolved
behind the instrument's back, and nothing in those five is green.

**What that means beside 47.** Entry 47 found 58 committed cells that declare a dialog answer nothing exercises, and the
files that do ask a question are the ones where red means declared-and-nothing-opened and green means never-declared.
This entry says the same thing from the other end: the sweep that produced the green never reached a choice at all. Put
together, the corpus's green is a green over the **non-choice half of the game** - the half where the card's effect
resolves without anyone being asked. That is a real result about that half, and it is not evidence about the other one.

**Why it is in the register.** Not because anything failed - nothing did - but because "the sweep is green" is the
sentence most likely to be quoted as proof that choice cards work, and it cannot be that proof. A run whose
`dlg_fallbacks=0` and whose logs carry no `DIALOG` line is a run in which no cell depended on a prompt. The register's
job is to keep a true number from being read as a bigger claim than it is, which is the same failure as a green that
cannot fail, one level up.

**The denominator, so nobody has to guess it later.** 1,010 `st_native` cells, with three bundles still to run. Until
those run, the coverage statement is 308 cells of the non-choice half and nothing about the rest.

**Check.** For any sweep someone quotes, grep its logs for `DIALOG`, `DLG GUARD` and `dlg_fallbacks=`, and quote the
cell count beside the result. A sweep with zero of all three has measured the half of the corpus that never asks a
question, and the number that belongs next to its green is the cell count, not the word pass.

### 49. EXERCISED 0: a family counted through a hook that met nothing, and a rule that could not see the hook's own line

**Looks like.** A family built to prove that dialogs get answered comes back with its positive class empty: **VACUOUS 29,
OTHER 18, UNMEASURED 10, EXERCISED 0** across 14 flip and control files, 57 cells. Not one cell carried a
`DIALOG { ... } -> answer N` line. Every VACUOUS cell carries
`!! NO AUTO DIALOG: the act declared answer N but the auto_dlg driver never met a dialog, so that answer was never used`.

**Two defects, and they point in opposite directions.** The count is real on the rule it was taken with, and that rule
was wrong in the same way the previous one was. The auto_dlg driver prints **its own** per-dialog line at 8088 -
`   AUTO_DLG f<frame> {dict} -> <ans>` - and a cell that went through it also gets `   DLG answered N time(s) with M`
at 8113 whenever `_dlg_seen > 0`. A classifier that only knows `DIALOG ... -> answer N` and the pump's
`LIVE_CHOICE dialog` files a cell where the driver met and answered dialogs under OTHER, not EXERCISED. So EXERCISED 0
was first a statement about the rule, not about the corpus, and the rule now accepts all three routes. **The 18 OTHER
cells are where to look first**: `AUTO_DLG f` and `DLG answered` are the greps.

**What survives the correction, and it is the useful part.** `NO AUTO DIALOG` is printed only from `_note_dlg_use`, and
`_note_dlg_use` is called only from `_drive_auto` (8057, 8102, 8105). So the 29 VACUOUS cells are the driver's own
statement that **it ran and met zero dialogs in that act**. That is not "the hook is never entered" - the hook
demonstrably runs - and it moves the question from the driver to the cells: either the card opens no prompt at all, or
the prompt opens after `_drive_auto` has returned, which is exactly entry 12's window and the reason SD1's cell reads
the way it does.

**Suspended, not corrected.** The 58-cell `auto_dlg` table is **suspended pending the re-take on the three-route rule and
the hand read of the 18**. A count taken through a rule that cannot see the driver's own line is a count of nothing, and
a count of cells whose driver says it met no dialog is a finding about those cells, not about the family's premise. The
two must not be quoted as one number.

**Update, from the 15 logs themselves (2026-12-07, driver `211189c2`).** 59 cells in the logs: the 58 manifest cells plus one
control the manifest does not carry (p20_native_drive, "CONTROL no answers: 37 survives"). On the three-route rule:
**EXERCISED 8, VACUOUS 35, OTHER 16**, and the 16 are the 15 Joey cells (entry 53) plus that extra control. So over the 58:
**8 / 35 / 15.** The corrected rule found the exercise in `flip_y1`, a file the first rule had filed as UNMEASURED: 14
`AUTO_DLG` lines, 6 `DLG answered`, and the six cells where a dialog opened are Reaper (Trap), Armed Ninja (Trap) and Trap
Master, each with its control. A rule that misses a route does not only lose cells, it loses them in whichever file uses
that route.

**The zero case is the pattern.** While fixing the rule I found it counted `DLG answered 0 time(s)` as an answer. That line
is printed when something other than the auto_dlg driver answered (ctl_0022 has it with a count of 0 and an `ANSWER_NOW`
line). It is now evidence only when N is above 0, and `ANSWER_NOW` is its own route. This is entry 50's defect a third time,
and it sat inside the fix for the second. The rule to keep: **every rule written to recognise a marker by its name will
eventually count the marker's zero case as the thing itself.** Test each marker with its zero.

**`AUTO_TIMEOUT` is a clock.** All 35 VACUOUS cells carry it (35 of 35). So do the cells where a dialog opened: `flip_y1`
has 12 `AUTO_TIMEOUT` lines over 12 cells, including the 6 exercised. It is printed whenever the drive runs its full frame
count, so it cannot separate a board with no prompt from a prompt that opens after frame 200. Those 35 cells are unjudged.
Not vacuous. The 600-frame re-run is the only thing that tells them apart; until it lands no VACUOUS verdict in this sweep
may be quoted as "the card has no prompt".

**The reader's half, because half a register is worse than none.** The pivot to "the hook is never entered" came from
the coordinator's read of the lane's numbers, not from the sweep lane, and it was the second reading failure in an hour: the
first was entry 50's rule, which took a declaration echo as proof of exercise; this one took the absence of the
driver's own answer line as proof that the hook never ran. What settled it was
one line of the driver: `_note_dlg_use` is called only from `_drive_auto`, so a `NO AUTO DIALOG` line proves the driver
ran. A register that records only the instrument's failures teaches the next reader that the instrument is the only
thing that goes wrong, and this entry exists because the reader went wrong first.

**Why it sits above 50.** Entry 50 was a classifier that read a declaration echo as proof of exercise. This is the same
disease one layer out: first a rule that reads a declaration as an answer, then a rule that cannot see the answer line
the driver actually prints, and both times the silence that followed was read as a property of the cells.

**Check.** For any family count, quote the positive class first and require it to be non-empty. `EXERCISED 0` with
`VACUOUS 29` is not a finding about 29 cells - it is a finding about the instrument, and it is the third time this
morning that a clean sheet has come out of the instrument rather than out of the corpus.

### 50. The classifier read a declaration as an answer: a clean sheet on the family it was built to expose

*Numbered 50 (was 49) on 2026-12-07, when the EXERCISED 0 finding was inserted above it. Register entry numbers shift only when a more foundational finding lands above them, and the earlier commits and reports still call this one 49.*

**Looks like.** A per-cell classifier over harness logs returns a tidy split - some cells vacuous, some exercised, none
broken - and the split is quoted as the state of the family. Nothing in the output says which line the classifier
counted as proof.

**Measured this morning, on the auto_dlg scanner built for entry 47.** The rule was: `VACUOUS` if `NO AUTO DIALOG`
appears and no `DLG` line does, else `EXERCISED` if a `DLG` line does. The `DLG` line it counted is
`DLG key=jdlg value=1 (declared)`, and that line is printed when the act **declares** its answer, before any dialog
exists. Proved on real text by the sweep lane in `p20_native_drive.json.log`, cell *NATIVE flip summon 500 Man-Eater
Bug + auto answers -> 37 destroyed*, lines 52 and 54 of that same cell:

    DLG key=jdlg value=1 (declared)
    !! NO AUTO DIALOG: the act declared answer 1 but the auto_dlg driver never met a dialog, so that answer was never used

The scanner returned `VACUOUS=0 EXERCISED=3` for that file when no dialog opened in any of its three cells. The
declaration echo alone forced the exercised class, so the count was a clean sheet produced by the same key that was
supposed to expose the gap: the fixture declares, nothing opens, and the classifier reads the declaration as the
answer.

**The line that does prove a dialog was answered** is `   DIALOG { ... } -> answer N`, printed by the answer paths at
5227, 5233 and 5241; a dialog seen but not answered prints `   DIALOG { ... }` alone at 4988 and 5253, and a pump
answer prints `  LIVE_CHOICE dialog <n>: <literal>`. The `-> answer N` form appears **zero times** in that log and in
every flip file run so far. That zero is the finding entry 47 was reaching for, and the first classifier could not
have produced it.

**Corrected rule, and the control that makes it a check.** `EXERCISED` only on a real `DIALOG` line carrying an answer
inside the cell; `VACUOUS` if `NO AUTO DIALOG` appears and no real `DIALOG` line does; the declaration echo is reported
as a column and never used to classify. Three synthetic fixtures now run against the scanner: a log with the echo and
`NO AUTO DIALOG` only must return `VACUOUS`, a log with `DIALOG { ... } -> answer 1` must return `EXERCISED`, and a log
with a dialog seen and no answer must return `OTHER`. It returns exactly that, and it returned `EXERCISED` for the
first fixture under the old rule - which is how the defect was confirmed rather than argued.

**Why it is in the register.** It is entry 45's shape one level up: an instrument whose subject is a choice, going green
without the choice being made, except here the instrument is the thing that reads the logs. A classifier's failure mode
being a clean sheet on its own family is the worst direction a defect can point, because the output is what gets
quoted. Every count this scanner produced before the correction is withdrawn; the corrected counts replace them, and
the two numbers stay separate - the red count, and how many greens are choice cards where a CPU made the choice.

**Check.** For any per-cell classifier, feed it a fixture whose only evidence is the declaration echo and confirm it
does not return the positive class; then feed it a real positive line and confirm it does. A classifier that has never
been shown to return its positive class on a real positive line has not been shown to be a classifier at all.

### 51. A declared row still charges a fallback guard, so a declared choice cannot go green

*Numbered 51 (was 50) on 2026-12-07, for the same reason. Commits 5f6fee1 and dd28e37 and the control fixture's note call this one entry 50.*

**Looks like.** A cell that declares which button to press reads RED with `!! DLG GUARD: prompt msg=-1 type=1 answered 1
with NO declared answer for it (fallback)` - the same line a cell that declared nothing gets. The declaration was
consumed and the row was right, and the cell is still charged for an answer it never left to the runner.

**The chain, read from the source.** `ask_pick` (`custom_duel_ops.gd:4765`) answers through `ask_optional` with
`{"declare_mode": "list", "declare_holder": holder, "declare_options": labels, "declare_cancel": ...}`. `_ask_optional_ui`
(3562) refuses outright when the display server is headless, and otherwise opens `_open_optional_prompt`, which sets
`dialog_open = {"type", "msg", "literal", "subs", "buttons", "default", "custom_yes", "custom_no"}` and then merges the
extra dict into it. So a pick prompt carries `declare_holder`, and the pump routes it to the declare branch at 10504
rather than to the `custom_yes` branch. That branch writes the row into the holder and then calls `_answer(duel, 1)`
with **no source**, and `_answer` at 7945 charges a DLG GUARD whenever the source is empty and a dialog is open. The row
may have come from `declare_picks` or from `answers`; it is charged either way, because the branch never tells the guard
where the row came from.

**How it lands on SD1.** The cell's own PROMPT LEFT OPEN line is truncated at 120 characters by
`str(oc_d).substr(0, 120)` and stops at `"custom_yes": ...`, so the declare keys are cut off and invisible in every log -
but `.merge(extra)` appends them after `custom_no`, which is why the dict looks like a plain custom dialog and is not
one. SD1's route is the declare branch, the declared row is taken correctly, and the fallback guard is charged anyway.

**Second half: headless never opens the prompt at all.** `_ask_optional_ui` returns false on `headless`, so the run
takes the automatic option (`hooked_pick.call(cands[0])`) and no dialog exists to answer. The harness says so at 2413
and marks the cell a HEADLESS PROMPT CELL, and at 2319 a strict run containing any such cell exits 1. A declared answer
is therefore only exercised under a display server, and a headless sweep can neither consume it nor certify the cell.

**Scale.** Of 2,251 cells in the corpus, **77 declare `answers`** (73 before SD1's four bundle copies) and **3 declare
`declare_picks`**, across 35 files. Every one whose prompt is a declare picker carries this guard, so the 77 are the
population to count before anything changes: the fix is a single argument - pass `"declared"` when the row came from
`picks` or `ans`, leave it empty when it fell back to row 0 - but it moves the accounting for every one of them.

**What it costs SD1's green.** The corpus declaration on branch `corpus-sd1-declaration` (`aa7f61e`) supplies the row
and names the target in the cell title, and it is necessary but not sufficient: until the declare branch names the
declaration as its source, the cell reds on a guard the fixture did not incur.

**Check.** grep a run for `DLG GUARD` beside a cell that declares `declare_picks` or `answers`; if the guard is there
and the row is right, this entry is the cause. And for any cell anyone intends to certify, quote the display server
from the trailer first: a headless run of a prompt cell never opened the prompt, so it cannot have consumed the
declaration.

**Built, unrun, on a stacked branch.** `entry-50-declared-answer-guard`, commit `5f6fee1`, stacked on
`entry-12-open-prompt-pump` because the control below needs the end-of-cell pump to reach the picker at all. Driver md5
`01d8f6edbec3eb36aa82ed8e5d5ca925`, 12,271 lines, tree `be9beab5`. Three pieces. The declare branch now passes
`"declared"` when the row came from `picks` or `answers` and `""` when it fell back to row 0; `src` is read in exactly
one place in `_answer`, the guard test, so nothing else moves. PF29 refuses a cell that carries `answers` or
`declare_picks` **by name in pre-flight** when the display server is headless, with the reason in the message, so it
never runs and never marks itself a HEADLESS PROMPT CELL and the strict exit 1 keeps its meaning. And
`ctl_declare_guard.json` carries the two control cells: 50A declares `answers: [0]` with no allowance and is green only
if the declared row charges no fallback guard; 50B is the same cell with nothing declared and `expect_fail`, so the run
expects the guard to fire. 50A needs `xvfb`, where PF29 does not refuse it. Both unrun on the register's box.

**The affected set, argued rather than measured.** The gate is the declaration's own presence: `_ddeclared` is false in
every cell that declares nothing, and there the call is byte-identical to before. So the cells that can move are exactly
the ones that declare - 77 of 2,251 declare `answers` (73 before SD1's four bundle copies), 3 declare `declare_picks`,
across 35 files - and nothing outside them can. That is a static argument, and the control pair is what turns it into a
measurement once the engine runs it. A per-cell before/after over those 80 cells is owed by the lane that has the engine.

**What SD1's declaration costs the cell, stated on the cell.** The declaration makes the answer the scenario's input, and
that is exactly why the cell can no longer be evidence that the code offers the *right* target first: an inverted
ordering would pass it just as well. The cell's note now says so, and names the separate cell that would prove the
ordering by asserting the list without declaring from it. A declared cell proves the resolution, not the choice.

### 52. A control that manufactures the defect it proves

**Looks like.** A control cell meant to show the harness catches a guard goes red with the expected guard, and the pair reads
as coverage.

**Measured, from the fixture and the lane's log `ctl_0024_guard_in_control` (driver `211189c2`).** The fixture reached
me on 2026-12-07 (`ctl_0024_guard_in_control.json`, 546 bytes; committed on this branch as `046b71dd`, byte-identical to
the lane's copy, so the earlier note that this cell was in no JSON here was my miss and not the lane's) and it declares the key
itself: `"act": {"p": 1, "z": 0,
"kind": "native_flip", "position": 1, "flip": 1, "auto_dlg": true, "frames": 0, "jdlg": 0, "ui_ans": 0}`, under
`"expect_fail": true`. `"frames": 0` is the cell's own declaration, and the driver takes it literally: `native_flip` (3886)
drives only inside `if act.get("auto_dlg", false)` and calls `_drive_auto(duel, int(act.get("frames", 400)), ...)` at 3887,
where `.get` returns a present 0 rather than the 400 default. The log then runs `AUTO_TIMEOUT after 0 frames`, `PROMPT LEFT
OPEN` on a dialog with msg 258 (subs append 204, two buttons), `UNDECLARED GUARD: 2 guard(s) past the declared expect_guards=0`,
and the verdict `PROMPT LEFT OPEN, NOT A DEAD CARD`.

**The expect is the declaration read back.** The fixture places `{"card": 328, "zone": 5}` on p0 and asserts `"expect":
{"p0.field.5": 328}`. The log confirms the identity: `FIELD CHECK p0 z5 declared=328 got=328 up=false`, and the cell line
carries `asserted+1`. So with a zero-frame budget nothing has to happen for the claim to hold, and the only thing left that can
go red is the guard.

**Why it is dangerous.** The guard fires because the cell starves the drive, not because any card or answer path misbehaved.
A control that manufactures the defect it demonstrates reads as coverage and proves only that a budget of zero ends a cell
with a prompt open. That is worse than no control, because the next reader stops looking.

**And the log carries four lines that disagree about whether the control held.** The per-cell line reads `DONE 1/1 ...
control-ok`; the expect_fail accounting then prints `!! CONTROL BROKEN (RED, its own verdict - not an assertion failure, not a
guard): no check of its own failed, so this control cannot detect a wrong result (guard failures kept: 2)`; the chunk summary
reads `1 scenarios, 0 failed`; the census reads `controls_broken=0`; and only the trailer carries it, as
`expect_fail_ran=1 broken=1`. That is the source, not a guess: `_broken` (191, bumped at 2032) is the trailer's counter,
while the census bucket is set in an elif chain (2100) that `elif _open_prompt_here != "":` (2096) has already taken -
buckets are exclusive per cell, so `prompt_open=1` is this cell's one bucket and the broken control is counted nowhere else. A
lane that reads the DONE lines, the chunk summary or the census gets a green off a control the same log calls broken. That is
a defect in the counting code, not in this fixture, and it is registered and fixed as entry 54.

**The inline controls next door, for contrast.** The p20 files carry their controls inside the scenario list rather than as
separate files: `p20_native_drive.json` scenario 2 is `CONTROL no answers: 37 survives (must fail)` and `p20_265.json` scenario
2 is `265 flip with no S/T (control: expect no damage)`. The native_drive one is a different defect from 0024 and entry 56 has it
in full: it asserts `"p0.field.0": 0`, the same expect as the cell it controls, so it cannot fail, and the 600-frame log shows it
reading `CONTROL BROKEN` rather than confirming anything.

**Check.** Run the control's act with a normal frame budget. If the guard disappears, the control was making the defect, and
it has to get its guard from something other than its own budget.

### 53. Cells that never ran the drive are a third kind of unjudged

**Looks like.** Two files, `flip_j1` (7 cells) and `flip_j2` (8 cells), invoked in a yugi sweep. Every cell reads NOT JUDGEABLE
(wrong dialect for this sweep).

**Measured on the logs (driver `211189c2`).** Both files carry a trailer, and no `AUTO_DLG`, no `AUTO_TIMEOUT` and no
`NO AUTO DIALOG` line. So the act never reached `_drive_auto`. This is a composition defect: Joey-dialect fixtures were put in
a yugi run, so **15 of the manifest's 58 cells can never produce a verdict here**. The denominator was wrong, not the cells.
The lane confirmed the split on 2026-12-07: 58 minus 15 is 43, and 43 is a remainder, not a count of anything that held.

**A move first, and both files carry the keys for it.** Read from the source: `joey_flip` (3756) drives only inside
`if act.get("auto_dlg", false)` (3765) and then with `int(act.get("frames", 400))` (3766); without that key it falls to
`_idle(duel, 4000)` and answers nothing. Both files satisfy that gate on every act - `"auto_dlg": true` and `"frames": 300`, 15
acts, no exceptions - so the drive is not what stands between these 15 and a verdict. The driver's own guard names the fix:
`Run it with --game=joey, or port it to field/grave/deck_top`. Running the same file with `--game=joey` is a move, not a
re-author, and it is the step to take first.

**Two of the 15 carry a player mismatch that the files explain.** The pre-flight walk in the same log is static - its own
verdict line says `counted before any execution` - so it is a property of the fixture, not of the dialect the run asked for:
`PF21 WRONG-PLAYER warnings=2 across 2 file::cell pair(s) / 2 cell name(s)`, naming *JOEY flip 1338 4-Starred Ladybug*
(`asserts p1.field.1 but this cell's own declarations gave card 395 to player(s) [0]`) and *CONTROL 1338: expects the Level 4 to
survive* (`p1.field.0` against card 1504 declared to player 0). The third cell of that group, *CONTROL 1338: expects the Level 5
destroyed*, carries the same shape (`expect.p1.field.1`) and is one of the `8` claims across 6 cells the guard could not
attribute, so it was never compared. Three cells carry the mismatch; two are counted.

**The 1338 pair, settled from the files.** Both cells declare `jfield` with the flipper's card 1338 at `p: 1` and the
opponent's cards 1504 and 395 at `p: 0`, and both write their expects in the other space: the cell names say so - `[Joey expect
labels: the flipper's side reads as p0]` - and the expects read the opponent as `p1`. So *JOEY flip 1338* asserting
`p1.field.0: 0` and `p1.field.1: 395` is the opponent's Level 4 gone and the opponent's Level 5 kept, which is what its own name
says the card does, and the two controls are the same swap (`p1.field.0: 1504` for the Level 4 surviving, `p1.field.1: 0` for
the Level 5 destroyed). The whole file is consistent under that one swap: 461's controller gains 3000 LP on `p0.lp` because the
flipper is expect-p0, and 1435's 800 damage lands on `p1.lp` because the opponent is expect-p1. So PF21's two warnings are false
positives of a label space the cells declare, and the third cell of the group is the same shape, unattributable only because the
guard could not turn `p1.field.1` into a card id. Nothing here is mis-authored, and `flip_j2` shows the same swap with
`warnings=0`: its expects are hand counts, LP, ATK and DEF, which PF21 never turns into a card id.

**And PF21 cannot check them either way.** The guard attributes a player-keyed claim by comparing the expect's player with the
declaration's player, which assumes both are written in one space. These cells use two, so a warning is not evidence of a defect
and its absence is not evidence of correctness. What the joey run decides is whether the declared label space is the one the
current reader uses: if it destroys the flipper's own card and leaves the opponent's, the labels are one player over, and then,
and only then, it is a re-author job.

**Three kinds of unjudged, kept apart.**
1. *Looked and saw nothing:* `NO AUTO DIALOG` - the act declared an answer the driver never used. 34 cells print it at 200
   frames and the same 34 print it at 600 (entry 55). This is what the timeout class turned out to be.
2. *Drive ran out of frames:* the 35 VACUOUS cells as the 200-frame run counted them, which is the 34 above plus
   `ctl_0024_guard_in_control`'s `frames: 0` cell, and that one was not in the 600-frame run. `AUTO_TIMEOUT` is the clock and is
   present in every one of them at both budgets, so it was never the marker that separated them.
3. *Never ran the drive:* these 15. No evidence line of any kind.

**Check.** For any unjudged cell, grep its log for the drive's own lines first. Absence of all of them means the act never
reached the drive, and the fix is the sweep's composition, not the cell. Then grep the same log for `PF21 warned pair` before
calling any of the 15 mis-authored: the warning compares two player spaces, and these cells declare that they use two.

### 54. A counter that lives inside an exclusive bucket cannot count a second thing

**Looks like.** One cell that is two things at once - a control that cannot detect anything, and a cell whose prompt was left
open - and a log that says so and says the opposite within ten lines.

**Measured, in `ctl_0024_guard_in_control` (driver `211189c2`).** The same cell prints `DONE 1/1 ... control-ok`, then `!!
CONTROL BROKEN (RED, its own verdict - not an assertion failure, not a guard)`, then `1 scenarios, 0 failed`, then `== CENSUS
executed=1 ... controls_broken=0 ... prompt_open=1`, and only the trailer carries `expect_fail_ran=1 broken=1`. Four summary
lines, one event, and three of the four are wrong.

**The cause, from the source.** The verdict chain is exclusive by design - its own comment says `buckets are exclusive per
cell` - and it tests `elif _open_prompt_here != "":` (2096) before `elif _ctl_broken_this_cell:` (2100). `_cell_bucket` (8446)
is the only place the per-bucket counters increment, so this cell adds 1 to `prompt_open` and 0 to `controls_broken`.
`_census_sum` (2169) is built from those same counters, which is why they have to stay exclusive: it is checked against
`executed` and prints `CENSUS MISMATCH` when they disagree. The broken control is counted at 2032, in the expect_fail branch,
which runs before any bucket exists, and that number reaches the trailer only.

**Why it is dangerous.** The census is the line a lane quotes to say what a sweep found, and this register has been quoting it
all day. A cell can be red, named broken in one line, and missing from the count that summarises the run. The exit code does not
save it either: it stays 1 because the same branch does `failures += 1` (2033), so the damage is confined to the numbers -
which is the kind of damage a reader cannot see. Entry 45's shape, a result that reads green because the thing it names was
never the thing measured, here in the counting code rather than in a cell.

**Check.** In any log, grep `CONTROL BROKEN` and then read the census on the same file: `controls_broken=0` beside a broken
control is this defect. One line each, same file, no cross-referencing.

**Fix, measured, on `entry-54-broken-control-census`** (commit `5bad55f`, driver `6a6e8b096b0e746d0bf599b5d0a0dff3`, 12222 lines, tree `95c9c6b43dd7f195009387235d4d28886c27a45c`, cut from
`211189c2` plus this register so the before/after is one defect). The names become the counter: `_ctl_broken_cells` is appended where
the control breaks, the census and the trailer both print its size, and `_sc_ctl_broken` keeps counting only the cells whose
bucket chain reached `controls_broken`, so `_census_sum` still equals `executed`. The census prints the overlay first and
`ctl_broken_bucketed=` after it, so both numbers are visible and the sum still adds up. The exit condition reads the array. No
cell changes bucket, verdict or exit code.

**The family, counted, and not fixed.** Two more census fields name an event that can co-occur with a later verdict, and
neither is repaired here because neither has a cell that produces the pair, and an untested repair is the thing this register
keeps warning about. `guarded` (2104) is tested after `prompt_open` (2096): a cell that answered one undeclared prompt and then
ended with another one still open prints census `guarded=0` beside `== DLG FALLBACKS cells=1` and trailer
`dlg_fallback_cells=1`. And `prompt_open` is tested after `record` (2087): `_open_charged.append` (2000) runs in the detection
block that sets `_open_prompt_here`, before the bucket chain, so a record-only cell that ends with a prompt open is in the
trailer's `open_prompt_charged=` and prints `prompt_open=0` in the census. Both are milder than 0024, because in each case the
cell is already not green and its verdict says why; what is lost is a count, not a verdict. The shape is the same, and a full
repair would make every census field that names an event rather than a verdict an overlay printed beside the exclusive
partition, which needs a cell for each pair. Check: on one log, compare `DLG FALLBACKS cells=` with census `guarded=`, and
trailer `open_prompt_charged=` with census `prompt_open=`.

**The control is the cell this entry was measured on**, `ctl_0024_guard_in_control.json`: `prompt_open` and control-broken at
once, which is the only shape that can show the two numbers agreeing. **Measured by the lane on the fix, display X11, PASS:**
`== CENSUS executed=1 ... controls_broken=1 guarded=0 prompt_open=1 ctl_broken_bucketed=0` and
`== TRAILER ... expect_fail_ran=1 broken=1 ... guards=2 guards_charged=2`. No `CENSUS MISMATCH` in the log, exit 1 with
`EXIT NONZERO FROM OTHER BUCKETS` naming `controls_broken=1`, and the cell verdict unchanged at `PROMPT LEFT OPEN, NOT A DEAD
CARD`. Before the fix the same cell printed census `controls_broken=0` against trailer `broken=1`.

### 55. No dialog in 600 frames is a different finding from a timeout

**Looks like.** A cell that timed out at 200 frames with a prompt open, indistinguishable in the VACUOUS class from the 34 beside
it, and a budget that turns out not to be the cause.

**Measured at both budgets, cell by cell (driver `211189c2`).** 41 cells across 11 scratch fixtures, every log with a trailer and
`unasserted=0`. I matched all 41 by name between the 200-frame run and the 600-frame run, and the budget changed nothing at all:
34 cells print `NO AUTO DIALOG` at both budgets, 6 print `AUTO_DLG` at both, 1 prints neither because it declares no answer, and
**no cell's dialog count and no cell's verdict moved**. 6 cells are GREEN and 35 RED at both budgets.

**The lane's split, checked against the logs.** The lane reported 29 cells with no dialog at 600, 11 with one at both budgets, and
one cell, flip 468 *Trap returned face-down*, gaining a dialog after frame 200. The logs say 34, 6 and none: flip 468's Trap cell
carries three `AUTO_DLG` lines at 200 and the same three at 600, GREEN at both. What the lane got right is the reconciliation of
the 35, and my count agrees with it exactly - the 34 cells printing `NO AUTO DIALOG` in the 200-frame run plus
`ctl_0024_guard_in_control`'s `frames: 0` cell, which was not in this run, is 35.

**What the 34 establish, and what they do not.** The budget is ruled out for all 34: three times the frames, the same absence.
That is the measured basis this entry did not have when it was first written. It is still not "this card has no prompt". It is
"this act opened no dialog at 200 or 600 frames on this build", and a prompt that opens on a later turn, or only after another
card's effect, would be missing at both budgets. The per-cell read decides the stronger sentence, and that read is running.

**The reds in this family are the guard, not the card.** Of the 35 RED cells, 3 carry a failing expect: *1048 Stern Mystic*
(`!! expected p0.up.0 == false, got true` and `!! expected p0.events.flip.0 == 2.0, got 1`), *265 flip with 2 face-UP S/T*
(`!! expected p0.lp == 7000.0, got 8000`) and *265 flip with 2 S/T on the OPPONENT side* (`!! expected p0.lp == 8000.0, got
7000`). The other 32 have no failing expect at all. Their red is `NO AUTO DIALOG` plus `UNDECLARED GUARD: 1 guard(s) past the
declared expect_guards=0`, and the board does what the card does: flip 489 takes 1000 from p0 and pays 2000 from p1 with both
expects passing, flip 500 puts card 37 in the graveyard, flip 540 puts it back in the hand. So a red here is not noise and it is
not a card finding. It is the cell declaring an answer the engine never asked for, and every count quoted from this family
carries that caveat. The 3 above are the cells where the caveat is not the whole story.

**The five cards that certainly need a choice.** Man-Eater Bug, Hane-Hane, Cyber Jar, 4-Starred Ladybug and Invader of the Throne
ran on boards with exactly one legal candidate each. The effect resolved silently and correctly - `dialog={}` and `ui_pending={}`
throughout - all five are RED on the guard alone, and none of their expects failed. So those five cells claim a dialog their act
cannot produce: bucket 1, cell authoring, and the fix is to stop declaring `jdlg` on a single-candidate board rather than widen any
window. **Open, and why it matters:** a one-candidate board cannot tell "the engine auto-picks because there is only one candidate"
from "the engine never asks at all". A cell with two legal targets settles it, and it is the only cell in this family that could
expose a real defect.

**Entry open.** The lane is sorting the 34 into *needs no choice*, which is a cell-authoring defect; *needs a choice that goes
somewhere other than `dialog_open`*, which is a real defect or a wrong expectation; and *needs a choice and nothing happens*, which
is the defect the flip family was supposed to catch. No cell of the 34 leaves unjudged on this entry alone, and the answer decides
whether the flip family's dialog claims are measuring the wrong window entirely.

**Kept apart, and reconciled to the 35.** Kind 2 in entry 53 is the timeout class as the 200-frame run counted it. This entry is
what the larger budget turned that class into: the same 34 cells with the same absence at both budgets, plus `ctl_0024`'s
`frames: 0` cell which was not in the run. The 15 that never ran the drive are untouched by this.

**Check.** `AUTO_TIMEOUT` is the clock and appears in every one of these cells at both budgets, so its presence distinguishes
nothing. The markers are `AUTO_DLG` (the driver met a dialog) and `NO AUTO DIALOG` (the act declared an answer the driver never
used). Count them, do not test for presence, and compare the two budgets cell by cell by name.

### 56. A control that asserts what its subject asserts cannot fail

**Looks like.** A `CONTROL ... (must fail)` cell sitting beside the cell it is meant to guard, carrying the same expect as that
cell.

**Measured, `p20_native_drive` scenario 2 at 600 frames (driver `211189c2`).** The cell is `CONTROL no answers: 37 survives (must
fail)`, its act is `{"p": 1, "z": 0, "kind": "native_flip_summon"}` with no `auto_dlg`, and its expect is `"p0.field.0": 0` - the
same key the cell it controls carries. The log runs the summon, card 37 goes to the graveyard (`field={} gy=[37]`), the expect
passes, no check of its own fails, and the harness says `!! CONTROL BROKEN (RED, its own verdict - not an assertion failure, not a
guard): no check of its own failed` with `asserted+1`. The name says "37 survives" and the key says the field is empty. It cannot
detect anything.

**Two findings in one cell.** The control is mis-authored, and the same run is the cleanest evidence in the family that the effect
needs no answer at all on a one-candidate board: 37 was destroyed with no `auto_dlg` and no dialog, which is entry 55's bucket 1
seen from the control side.

**Scale.** 10 `expect_fail` controls ran across the 11 files and this is the only one the trailer counts as `broken=1`. The other
9 failed a check of their own as intended. The 200-frame run carried the same `broken=1` in that file's trailer, so the marker
was in the earlier logs too and nobody read it; that is the same failure as entry 54, one field over. A count of six RED control
cells is a different measure and entry 57 separates the three.

**Check.** Compare a control's expect with its subject's expect; identical keys are a control that cannot fail. The markers are
the printed `CONTROL BROKEN` line and the trailer's `broken=`. At `211189c2` the census `controls_broken=` can miss it when
another bucket takes the cell first, which is entry 54.

### 57. A control cell's colour is not its control result

**Looks like.** Six control cells RED in the flip family, counted as "controls that did not fail", while the trailer says `broken=0`
in every file they sit in.

**Measured, the same six cells at 600 frames (driver `211189c2`).** `CONTROL 489` (flip_489), `CONTROL 39` twice (flip_piper),
`CONTROL 83: expects the Spell destroyed`, `CONTROL 468: expects the Spell to survive` and `CONTROL 540` (flip_y1). Every one
prints `CONTROL OK: false expectation failed as intended (N failed check(s) not counted, 1 guard failure(s) kept)` and then a RED
cell line carrying `guards+1`. So all six did what a control is for: the false expectation fired, the checks were excluded, and the
cell is red because the guard is kept. None of them is a control that failed to fail. The three GREEN controls in the same files
print the same `CONTROL OK` with `0 guard failure(s) kept`, which is the only difference between the green ones and the red ones.

**The source.** The expect_fail block (2016-2038) takes the control's own failures as `got_fail - got_guard`, excludes them when
`got_check > 0`, and then sets `failures = fail_before + got_guard` on purpose: a control passes only on a failure of its own
checks, and harness guards are kept so that a broken harness cannot satisfy a control. The consequence is that a control which
works is still RED whenever a guard fired.

**Three meanings, kept apart.** (1) The cell's colour: RED if any failure event survives, and guards always survive. (2) `CONTROL
OK` / `CONTROL BROKEN` in the cell block: whether the control's own false expectation fired. (3) `broken=` in the trailer: the count
of CONTROL BROKEN cells. A count of "controls that did not fail" taken from (1) is inverted; (2) and (3) are the measures of the
control itself.

**What the six are, then.** Controls that worked, reddened by the same `NO AUTO DIALOG` guard that reddens their subjects (entry
55). They are evidence for that entry's bucket 1 from the control side, and they are not evidence that any control failed.

**The failure mode is the other direction.** A GREEN control cell quoted as if it said something about its subject. Two healthy
controls were read that way today and it cost a round. The colour answers one question - did a failure event survive - and it never
answers whether the card worked.

**Check.** Grep `CONTROL OK` and `CONTROL BROKEN`, never the colour. A RED control cell with `CONTROL OK` beside it is a guard, not
a control failure, and the trailer's `broken=` is the count to quote.

### 58. A cell that says "the game chose for the player" must first have the player as the chooser

Entry 58. The chooser helpers all gate on one line, `custom_duel_ops.gd:4942`:

    var local_side_ok := (p & 1) == 0 or ((p & 1) == 1 and bool(duel.hot_seat))
    if not local_side_ok or int(duel.game_mode) != DuelBase.GAME_NORMAL or int(duel.auto_answer) != -1:
        return false

When the asking side is not local, the helper returns false and the effect takes its automatic
pick. That is correct behaviour for the AI's own card. A cell that reports it as "the game chose
for the player" has measured the AI choosing for itself.

Measured on 211189c2, Man-Eater Bug (500) flipped through the player's own card-action entry
(`card_action`, action 1, f53a400 -> f56ffe0), two legal targets on the other side, display=X11:

| cell | chooser | window | result |
| --- | --- | --- | --- |
| flip by p1, no `hot_seat` | p1, not local | none | 37 destroyed, cell GREEN |
| flip by p1, `hot_seat: true` | p1, local | none | 37 destroyed, cell GREEN |
| flip by p0, local by default | p0 | `msg 109` at frame 0 | nothing destroyed, cell RED |

The first two are the gate returning false: `local_side_ok` is false for p1 without `hot_seat`, and
with `hot_seat` the ask still never reaches this path. The third opens a window, so the class
premise - that a human is asked - holds, and the two silent boards were a harness setting, not a
game defect.

`hot_seat` is the key that sets `duel.hot_seat` (`duel_harness.gd:3029`, default false). It is not
the engine's MODE_HOT_SEAT bit and it does not make `chooser_for(p1)` reach every helper: the
hot-seat cell above still resolved silently.

The rule for any cell in this family: the chooser must be the local side (p0, or p1 with
`hot_seat: true`), `auto_answer` must be left at -1 (its default, `duel_base.gd:102`), and the run
must have a display. The gate to quote is `local_side_ok` at 4942, not the `DisplayServer.get_name()
== "headless"` line at 4946 - a run under xvfb never takes that line, and its trailer says
`display=X11 headless_prompt_cells=0`.

The correction belongs in the entry: the two silent boards were first reported as a card defect,
and they were not one. That is the second harness-setting red in this session and the third
reported to the register; the entry exists so it cannot happen a fourth time.

Still open: `msg 109` opens with `{ "type": 0, "msg": 109, "subs": [], "buttons": 0, "default": -1 }`
and the flip then completes (`+7=0x10 -> 0x12`) with no target taken. Whether 109 carries the target
question or is a notice nothing dismisses is not measured here.

### 59. A designation effect needs a click route, and only `card_action` has one

**Looks like.** A cell drives a card that asks for a target, the log shows the dialog answered, the board is unchanged, and the cell
is GREEN because every expect it carries was satisfied by a board nothing touched.

**Measured in the driver (`14e14194`, the build that carries entry 58b).** That is not the branch tip's driver: the register
tip `b8f7c7a` carries `96f7877d` (the entry-60 fix merged with the guard fixes), and `a8a6970` before it carried `889b53f4`.
The line numbers here are quoted against `14e14194` and were not re-checked on the later builds, so a reader reproducing this
entry needs `14e14194`. `ui_target_selection_mask` is clicked in exactly two
places: the `card_action` branch at 3827, gated on `int(duel.ui_target_selection_mask) != 0 and act.has("targets")`, and the step
route at 5318-5322 inside `_scenario`. `_drive_auto` (8052-8110) answers `dialog_open`, `list_open` and `ui_pending` and does
nothing else: it has no hover, no zone click, no read of the mask. So a designation effect driven by `native_flip`, `joey_flip` or
`native_flip_summon` answers its dialog and then has nothing to click.

**It is a false negative, not a card defect.** The card is fine; the act cannot say "pick target 2". A sweep cell that reports
"nothing happened" on a designation card through a flip kind has measured the missing route, and the sweep's green says the route
was never there.

**The rule.** A cell for a designation effect must name its target, through `card_action` with `targets` or the 5318 route. Those
two routes are the only places the effect is gradable at all.

**Check.** For each designation card, at least one cell must click a target, and that cell needs a control that suppresses the click
and must go RED. A designation sweep whose every cell uses a flip kind is measuring the route.

**The corpus count (2026-12-07).** `targets` is read at `_scenario:3327` and only for `can_attack_target` and `card_action`; strict
mode rejects it on every other kind. Across 2,251 cells in 410 files there are exactly 2 `card_action` cells (`oc_1414_mon`,
`oc_1414_nm`) and 2 `can_attack_target` cells (`vilepawn`), and both `card_action` cells measure a random pick (Chosen One), not a
player's designation. None of the 62 cells whose own name names a target or a control effect sits in a file that has a `card_action`
cell, and none of them can declare `targets`: the key would be rejected on the kind it uses.

**What that does and does not break.** The three cells that drive a designation effect through `native_flip_summon`
(`flip_2728_shadow_tamer`, and `2728` and `2805` in `p20_flip_d`) each put exactly one monster on the board, so the engine's
automatic pick is the only legal answer and the cell measures the effect correctly: single-candidate, no click needed, not a false
negative. The risk is a cell with more than one legal candidate. 16 of the 62 put two or more monsters on a side, and the `trap_six`
family (8 of those) narrows the legal candidate by race, so the true number needs the card data; those are the cells that measure the
automatic pick and report it as the card's result.

**The rule behind the 16, stated so it can be checked rather than re-derived.** Population: the 62 cells whose own NAME matches
`takes control|control of the|designat|chooses|target`, across all fixture files. A "side" is the scenario's `field` array:
`field[p]` and `field[1-p]` with `p = int(act.p or 0) & 1`. A monster is a list entry that is a dict with a `card` key; face-down
counts the same as face-up. A cell is flagged when either side holds two or more. No legality filter: no race, ATK or targeting
restriction. All act kinds included. The 16: `armed10_list_cancel` (2509 CANCEL in the target list), `bc2523` (bc_own), `bead_persist`
(Bead face-up), `field_2619` (2619 C1), `fiend_skull` (2757 trap targets it), `p17_2737_choice` (2737 player chooses 700),
`shining_dragon` (2518 opponent's trap), and nine in `trap_six`: bead_trap_targets_dragon, bead_target_not_dragon,
bead_no_target_info, tutan_targets_zombie, tutan_trap_targets_zombie, tutan_target_not_zombie, dramatic_targets_amazoness,
shield_mode1_targets_monster, curse_destroys_st_one_target.

This is an upper bound on candidates, not a count of legal ones: in the nine `trap_six` cells both monsters are on the activating
player's side and the legal candidate is narrowed by race to one. Counted separately, the 152 cells in `native_flip`,
`native_flip_summon` and `joey_flip` have exactly one file with two or more monsters on a side, `flip_piper` (3 cells, card 39), and
the three designation cells inside that family are single-candidate. The two numbers are about different populations and neither is a
correction of the other.

**So the fix is coverage, not a guard.** One `card_action` with `targets` per designation card that has two legal candidates, plus a
control with the click suppressed that must go RED. A guard can refuse a flip-kind designation cell; it cannot create the route, and
on the single-candidate cards it would refuse a cell that is measuring the card correctly.

### 60. A cell may only declare an answer for a dialog its act can open

**Looks like.** 34 cells in the flip family print `NO AUTO DIALOG` at both budgets (entry 55), RED on that guard alone with every
expect passing. All 34 declare `act.jdlg`, so the harness reads a declared answer the act could never use: a flip that opens no
dialog cannot consume it.

**The inversion that turns it into a green machine.** `_dlg_answer_for` (7922-7937) charges a guard when `auto_dlg` is set and
`jdlg` is missing; `_note_dlg_use` (8094-8105) charges `NO AUTO DIALOG` when `jdlg` is declared and no dialog is met. Together they
make an honest no-dialog flip cell RED whichever way it declares. Delete the declaration and both guards go quiet: the cell is GREEN
and has proved nothing. On this act family the cheapest route to a green is to remove the key that would have said what the cell
expected.

**What the guard should say.** Not "a failure" - the declaration is unexercised, not wrong, and a reader who sees a red cell
concludes the card did not work. A cell whose act cannot open a dialog belongs in RECORD (never a pass), or the act should refuse the
declaration at setup: `native_flip` plus `jdlg` on a card with no dialog is a fixture error the harness can name before the run.

**Check.** Count `DLG key=jdlg value=` lines against `AUTO_DLG` lines per cell. Declaration with no dialog is unexercised;
no declaration on a dialog-opening act is the default the 7931 guard already rejects.

**The fix, on its own branch, unrun.** `entry-60-dlg-unexercised`, commit `f921c89`, driver `5f2dbcdfb6ca74c4902543b701700f90`,
12,252 lines, cut from `f846fa9`. `_note_dlg_use` no longer charges `guard_failures` and `failures`: it counts the cell in
`_dlg_unexercised_cells`, prints `!! DLG UNEXERCISED`, and the cell takes the RECORD reason "declared dialog answer never used:
the act opened no dialog", so it is never a pass and never a red. The trailer prints `== DLG UNEXERCISED cells=N` with the names. A
cell that is red for its own reasons keeps its red, and a cell whose prompt is still open keeps the prompt_open verdict. What the
run must show: the 34 cells read RECORD, the six controls among them lose only the guard and read GREEN (a working control with no
guard, entry 57), and the six `AUTO_DLG` cells in flip_y1 are untouched.

Re-measured at 3x budget on e548a4c3: all twelve flip_y1 cells unchanged at 600 and 1800, the six AUTO_DLG cells GREEN with CONTROL OK at both, and 468 meets a third declared dialog at f107 (msg 251) that the declared budget never reaches.

**Measured, 2026-12-07 (branch tip `44e6e52`, driver `f5550ad363849d1d66b01b7abd5298ae`, headless, `--strict`, `--data` on the
extracted pack).** The register tip `b8f7c7a` carries `96f7877d`, which merges this fix with the four guard fixes of `584f9dd`;
every number below was measured on `f5550ad3` and has not been re-run on the merged build. The branch needed three fixes before it would run, all found by running it: `f921c89` would not compile
(`_sc_name` out of scope at 8129, fixed with `_sc_cur`), and the controls kept reading RECORD because `_in_control` is reset at 1959,
before the verdict (now the scenario's own `expect_fail` key is read). **A control's verdict has to be earned by the control's own act, not inherited from its subject's pass.** That rule is why the split
below is build-specific: six of these controls read GREEN on `f5550ad3` while never exercising the declaration they carried, and the
merged build labels them RECORD. Their GREEN was never evidence that a guard had gone.

Across the 10 files the trailer printed `DLG UNEXERCISED cells=` per file: **34 declarations**, which is this entry's count, and
the per-file sums reach it exactly (4+3+6+7+6+1+1+2+1+3). Re-run one invocation per file, the cells split as follows - file,
executed, `DLG UNEXERCISED`, verdicts:

- `flip_489_needleball` 4, 4, 3 RECORD + 1 control GREEN
- `flip_piper` 3, 3, 1 RECORD + 2 controls GREEN
- `flip_sweep_a` 6, 6, 6 RECORD
- `flip_sweep_b` 7, 7, 7 RECORD
- `flip_y1` 12, 6, 3 GREEN + 3 RECORD + 6 controls GREEN
- `p20_1048` 1, 1, 1 RED
- `p20_1521` 1, 1, 1 RECORD
- `p20_265` 2, 2, 1 RED + 1 RECORD
- `p20_265b` 1, 1, 1 RED
- `p20_native_drive` 4, 3, 3 RECORD + 1 control RED (`controls_broken=1`)

That is **41 executed cells: 25 RECORD, 9 controls GREEN, 3 GREEN, 3 RED, 1 control RED**, with the census trailer in all ten and
`not_judgeable=0` in all ten. The earlier line in this entry said "25 RECORD, 6 controls GREEN, 3 RED". That classification sums to
34, the declaration count, not the 41 cells the runs executed, and it never named `flip_y1`'s three genuine GREEN passes. The 34
held; the classification of the other seven cells did not, and a split that totals correctly for the wrong reason is the same class
of error this entry is about.

**Before and after on the same cells.** Four of the ten files (`flip_489`, `flip_piper`, `flip_sweep_a`, `flip_sweep_b`: 20 cells)
were run with the identical command on the register branch as it stood at `a8a6970` (driver `889b53f4`). There all 20 read
`judged_rejected` RED with `record=0`, and the `DLG UNEXERCISED` note never fires. On `f5550ad3` the note fires 20 times, 17 of
those cells become RECORD, and the other three are the controls that now read GREEN. Same cells, same fixtures, one build apart:
the fix can be watched working instead of inferred.

**The one control that does not pass, and it is not this fix.** `p20_native_drive`'s `CONTROL no answers: 37 survives (must fail)`
reads RED with `controls_broken=1` on `f5550ad3`, so as a control it did not fail as intended. The same cell reads RED with
`failure_events+1` on `889b53f4` (census `executed=4 judged_rejected=3 controls_broken=1`). Both builds break it, so it is a
corpus-side broken control (entry 54's bucket) and not a regression from this fix; the three `NATIVE` cells around it are the ones
this entry converts to RECORD. It is left as it is, counted where it breaks.

**Re-run on the merged build, and six controls moved.** The register tip (`b8f7c7a`, driver `96f7877d`: this fix merged with the four
guard fixes of `584f9dd`) was run on the same ten files, one invocation each, same flags. The declarations and the cell count are
unchanged - 34 `DLG UNEXERCISED`, 41 executed, `not_judgeable=0` and a census trailer in all ten - and no cell moved toward a pass.
Six controls moved the other way, GREEN to RECORD: `CONTROL 489`, `CONTROL 39` twice, `CONTROL 83: expects the Spell destroyed`,
`CONTROL 468: expects the Spell to survive`, `CONTROL 540: expects the monster to stay`. Each is the control of a cell that reads
RECORD, so on the merged build a control whose own act met no dialog takes the same unexercised note as its subject instead of
reading GREEN. The tip's split is **31 RECORD, 3 controls GREEN, 3 GREEN, 3 RED, 1 control RED**; the three controls that stay GREEN
are the ones whose subject is a genuine pass (the `83`, `468` and `223` Trap cells). Nothing else moved: `p20_1048`, `p20_265` and
`p20_265b` still RED for their own reasons, `p20_native_drive`'s control still broken on both builds, `flip_y1`'s three GREEN passes
still GREEN. The per-file table above is `f5550ad3`'s; this paragraph is the tip's, and the two differ only in those six controls. Nobody may quote the earlier totals as six controls that
worked: on `f5550ad3` they read GREEN without ever meeting a dialog, so the colour was hiding the unexercised state rather than
reporting a guard. The moved controls are the finding, not a side effect of the merge.

**The no-drive half was already guarded, and this entry was wrong to count it.** A flip cell with no `auto_dlg` that leaves a
dialog, list or `ui_pending` open is caught at scenario end (1996) and reads "PROMPT LEFT OPEN, NOT A DEAD CARD", never green. So
the 94 cells carrying no `auto_dlg` are not 94 false greens: they are green only where the effect needed no answer at all, and the
ones that needed one are already non-green. The damage here is the 34 declarations, not the 94 drives.

### 61. The label-space swap is a new way to manufacture a green, and its control is not in the tree

**What landed.** `5a0551c` adds `expect_space` ("flipper_p0") and a second trigger: any cell whose `name` contains
`[Joey expect labels:` gets `p0.` and `p1.` swapped before the comparison, with an `EXPECT SPACE:` line printed so a reader can see
the swap happened. For the flip_j cells, whose expects are written from the flipper's point of view, that is right.

**Why it is a trap.** The swap is a second place where the comparison can be made against the wrong side. Three cells in `flip_j1`
carry the name fragment today and none of them carries the `expect_space` key, so all three are armed by their display name. A cell
that copies that name but keeps plain-space expects now compares one side's value against the other side's expectation and can go
GREEN on a board that is wrong. A name is a string that travels with copy-paste; it should not arm a comparison.

**The control the driver names, which was absent when this entry was written.** The comment on the change says
`ctl_expect_space_swap.json` holds a deliberately wrong expectation under the same declaration and must stay RED, so a masking swap
is caught. At the time of writing no file matching `expect_space` existed anywhere in the repository - `git ls-files` found none - so
the swap was unmeasured. It has since landed, at `0e7f5f4`, with three cells: A declares the space and is right (`p1.lp` 7500, swaps
onto engine p0 which paid) and must be GREEN; B declares the space and is wrong (`p0.lp` 7500, swaps onto engine p1) and must stay
RED; C carries the same key as A with no declaration and must be RED. That is the anti-masking shape this entry asked for, and it is
unrun: until a log shows A green and B and C red, the swap is still unmeasured and a green under it is still not evidence.

**The rule.** A swap is a manufactured green until a cell under the same declaration holds a wrong expectation and stays RED. Arm it
with the explicit key only.

**Check.** Commit the control, run it, require RED. Then grep the corpus for cells whose name carries the fragment, and require each
of them to declare `expect_space` so the arming is visible in the fixture and not only in the driver.

### 62. A rule id is not a rule: 26 ids carried 44 rules, and the census that named them refused nothing

**The census (driver `14e14194`, corpus 411 files / 2,254 cells, engine tables from the data pack).** Every PF id, how many
distinct rules hide under it, what they are, and whether the failure names the cell:

| id | rules | the rules | names a cell |
| --- | --- | --- | --- |
| PF01 | 5 | file unreadable/empty (A); top level not an object (B); no `scenarios` array (C); census dir unopenable (D); census dir has no `*.json` (E) | the file, not a cell, by design; D/E name neither, and on the 0-cell path the reject line is never printed at all |
| PF02 | 1 | a scenario entry is not an object | `?` - now `scenarios[<index>]` |
| PF03 | 4 | pair key not an array (A); pair row not a list (B); `field` not an array (C); `field` row not a list (D) | yes |
| PF04 | 2 | a field entry is not an object (A); a field entry has no `card` (B) | yes |
| PF05 | 1 | `zone` outside 0..10 | yes |
| PF06 | 1 | `c` not one of 0/1/11 | yes |
| PF07 | 1 | two field entries in one zone | yes |
| PF08 | 3 | zone 10 holds a non-spell (A, refusal); a monster in an S/T zone (B, warning); a spell/trap in a monster zone (C, warning) | yes - and A/B/C cannot fire on any BASE id: only the custom pack carries a category, so `_pf_cat[7]` is "" (measured: card 1 in zone 10 passes, card 2500 in zone 10 is refused) |
| PF11 | 1 | a declared name resolves to -1 | yes |
| PF12 | 1 | a declared id is not in the engine's tables (two sources, one rule) | yes |
| PF13 | 2 | `act` is not an object (A); `act.kind` unknown (B) | yes |
| PF14 | 1 | `act.loc` unknown | yes |
| PF15 | 1 | `act.card` is in no declaration (field/st) | yes |
| PF16 | 1 | `act.card` is not declared in the named pile | yes |
| PF17 | 1 | activate/special_summon with no `act.card` | yes |
| PF18 | 1 (4 kinds) | the list a kind loops is empty or missing: `st_native.steps`, `p16_steps.steps`, `ds_seq.steps`, `ids_census.files` | yes |
| PF19 | 1 | `terrain_check` with a terrain expect and no zone-10 entry | yes |
| PF20 | 1 | an expect names a card in no declaration | yes |
| PF21 | 5 | key does not start `p0.`/`p1.` (A); no reader by that name (B); every claim a negative on a card never placed (C); a claim on a player the declarations did not give the card (D); a player-keyed claim with no card id in it (E) | A-C yes; D printed the CELL NAME only, ambiguous in a corpus where 218 cell names are carried by two or more files; E printed a count and wrote its rows to `/tmp` |
| PF22 | 3 | `has:`/`count` on a reader with no pile (A); a zone reader with a non-numeric zone (B); a zone outside 0..10 (C) | yes |
| PF23 | 1 | an expect list item without `==` | yes |
| PF24 | 2 | `hand`/`deck` `has:` naming a filler id (A); a `turn` step without `tp` (B) | yes |
| PF26 | 1 | `expect_noclaim_class` disagrees with the classifier | yes, but RUNTIME: the walk cannot charge it |
| PF27 | 1 | no claim in any counted form and no `record_only` | yes |
| PF28 | 1 | `record_only` on a cell that declares a claim | yes |
| PF29 | 1 | `record_only` with no `record_reason` | yes, RUNTIME: the walk cannot charge it |

26 ids, 44 rules, and eight ids hid more than one (PF01 five, PF21 five, PF03 four, PF08 three, PF22 three, PF04 two,
PF13 two, PF24 two). PF09, PF10 and PF25 do not exist, so the rule set was never derivable by counting the ids.

**The measurement that decides the work.** On this corpus the walk refused NOTHING before this work (and now refuses
exactly the one control named above, on purpose): with the data pack every rule charges 0 cells, and every charge is a warning (PF08 5, PF21D 180 across 103 file::cell pairs, PF21E 990 across 604, W04 70, W05
250, W06 12, W11 6). A split therefore cannot be checked by counting refusals here, so it was checked on a 39-cell
control corpus that fires every rule once, before and after: 37 reject events both times, identical file+declaration sets
per family, identical warning totals. Without the data pack PF12's fallback refuses 53 cells / 79 events on base ids the
engine loads fine, because it checks `translations/arabic-cards.json` (a translation table, which has no row for id 7) as
if it were the base table: a census run without `--data` is a false-reject machine.

**What changed.** A bare id now means exactly one rule, and a suffixed id names the rule that fired. `_pf_rej` and the new
`_pf_warn` both record their id in a per-rule table, and the census prints it with every zero in it, plus a family line so
a number quoted against an old id still resolves to the sum of its rules. The wrong-player warning prints file :: cell ::
key `[PF21D]`; the unattributable rows print into the artifact instead of only into `/tmp`; `PF02` names
`scenarios[<index>]`; `W04` split into `W04A`/`W04B` (hand.count, deck.count). Three open items on this lane also landed:
`expect_fail` now waives the DECLARATION and not the id (`PF20B`, and the two exemptions stop `continue`-ing past `PF24A`),
the token exemption is act-bound (`PF20C` when the act names no card), and `ATTACK_DECLARE_UNREAD` is charged by the walk
(`PF30`, 3/3 cells: `leg_all` twice and `leg_kh`, all `clear_engine_dialog`), which a census could not see while that
check lived only in the runtime guard. One control is now legitimately RED and is left that way: `ctl_0024_ok` asserts id 9999, which no table carries, so under
the fixed `PF20B` the census refuses it by name and the corpus reads rejected=1 over 412 files / 2,255 cells, rc=2, with the
reason printed on the reject line. Its twin `ctl_0024b_ok` makes the same claim on 2500, an id the tables carry, and prints
an exempt note instead of a reject. One cell proves the rule fires and one proves it does not; editing the red cell green
would have left `PF20B` with no cell that proves it fires at all.

**What the census found and did NOT fix.** `PF21C` is reachable only through a card declared by ENGLISH NAME, and `PF21D`
silently skips exactly those cards: `_pf_declared` resolves a name with `_pf_id` while `_pf_driven_players` uses `int(e)`,
which turns "Obelisk the Tormentor" into 0. A probe with the same card on p1 and the claim on p0 prints no warning at all.
Fixing it moves cells between PF21C and PF21D, which needs its own before/after. `PF08`'s category check is blind on the
1,113 base ids. When the census walks 0 cells (`PF01D`/`PF01E`) the refusal prints `rejected=1` and never prints the reject
line, so the only evidence for it is a number. `PF26` and `PF29` are rule ids the walk cannot charge. Warnings live in two
namespaces: `PF08B/C`, `PF21D`, `PF24B` carry PF ids, `W01/W03/W04/W05/W06/W09/W10/W11` carry W tags.

**Check.** `--preflight=<dir> --pf-dump=<file>` now prints `== PRE-FLIGHT RULES rejects events/pairs ...`, the same for
warnings, and `== PRE-FLIGHT RULES split families ...`; every id prints its zero, so "ran, found none" and "never ran" are
different lines.

### 63. PF21C/PF21D skipped every card declared by English name, because the two sides of the comparison resolved names differently

**The defect.** `_pf_declared` indexes a declaration through `_pf_id`, which resolves an id, an id string, or an English
name the pack carries. `_pf_driven_players` indexed the same declarations through `int(e)`, which turns
"Obelisk the Tormentor" into 0. So a card declared by NAME was never in the driven-players map, `all_absent` stayed true,
and PF21C/PF21D skipped the cell without a word. The claim side had the same hole: `p0.hand.has:<name>` became id 0 and
fell into PF21E as unattributable, where it is counted but never compared. Probe (`ctl_probe_name.json`: card 2500 declared
by name on p1, claimed on p0) printed nothing at all on `14e14194`.

**The fix.** Both sides now resolve through `_pf_id`, and an id that resolves to nothing (<= 0) is skipped instead of
being attached to card 0. Nothing else about the rules changed.

**The measurement, same corpora, driver `14e14194` before and `1b27d32d` after.**
- Probe: `PF21D` 0 -> 1, naming card 2500 as declared to player 1 and claimed on player 0. The hole is closed.
- Corpus (412 files / 2,255 cells, data pack): rejects 1 -> 1 (the red `ctl_0024_ok` control), `PF21D` 180/103 ->
  180/103, `PF21E` 990/604 -> 990/604, `PF21C` 0 -> 0. No cell in the corpus moves, which is itself the finding: no
  corpus cell declares a card by name and claims it, so this rule could not have been measured on the corpus at all.
- Control corpus: 39 -> 38 rejects, and the one cell that left is named: `CTL PF21C2` (a negative on a card declared by
  name) was charged by PF21C on the old driver BECAUSE of the bug. It is a legitimate claim about a declared card, so the
  fixed rule does not charge it. That cell is kept as a must-not-fire control and a separate cell that is a true PF21C
  (a negative on a card the cell declares nowhere) carries the rule instead, so PF21C still has a cell that proves it fires.
  A charge set that changes because a false charge stopped is the fix working; it is written down here so nobody reads the
  39 -> 38 as a rule being silenced.

**Not covered.** A card declared by name that the custom pack does not carry still resolves to -1: `_pf_names` is built from
`extra_cards.json` alone, so a BASE card named in English is a PF11 fault, not a silent skip. That is deliberate (a base
card is not in the pack at all), but it means "declared by name" only works for pack cards.

### 64. PF08's category check was blind on all 1,113 base ids, because a translation table filled `_pf_cat` with placeholder keys

**The defect.** PF08A/B/C compare a card's category against the zone it is placed in. `_pf_cat` was built from two
catalogs: the 800-row custom pack, which carries a category, and `translations/arabic-cards.json`, which is keyed by ROW
INDEX ("0".."1462") and carries no category field at all. So the base ids had no category and every base card passed the
check (card 1 in zone 10 passed, card 2500 in zone 10 was refused), and the translation table's 1,463 placeholder keys
made `_pf_cat.has(id)` true for every id up to 1462, which is why a plain `has()` fill left 771 of the 1,113 base ids
still unfilled when it was first tried.

**The fix.** The engine's own base table (`<data>/common/db/cards.json`, the file PF12 already reads) carries
`category` on every row (measured: 1,114 rows, monster 812 / spell 197 / trap 105). `_pf_read_cat_file` reads it and
fills `_pf_cat` where the map holds nothing or holds an empty string, so the pack keeps the ids it owns. The
`== PRE-FLIGHT CARD SOURCE` line now prints `category on N of M ids`, which is how the next reader sees the coverage
instead of assuming it.

**The measurement, same corpora, driver `1b27d32d` before and `4e061b9e` after.** Category coverage 800 / 1,913 (the pack
only, since the translation table contributes none) -> 1,913 / 1,913.
- Corpus (412 files / 2,255 cells): rejects 1 -> 1 (the red `ctl_0024_ok` control), `PF08B` 5 -> 6, `PF08A` 0 -> 0,
  `PF08C` 0 -> 0. The new warning is named: `horus_batch.json :: H3405 Exxod Fires of Rage with Level 10 Exodia ->
  destroy the opponent's field` places card 81, a BASE monster, in S/T zone 5. It was invisible before this commit.
- Control corpus: rejects 38 -> 39, because
  `CTL PF08A` (card 1, a BASE id, in the field-spell zone) now refuses and `CTL PF08B` (card 1 in an S/T zone) now warns.
  Those two cells existed all along and could not fire: they are the proof this commit works. `CTL PF08A2`/`PF08B2`
  (pack id 2500) fire before and after, `CTL PF08C` (pack id 2521) fires before and after.

**Found and not fixed.** Because `arabic-cards.json` is keyed by row index, `_pf_cat` also carries ids 0..1462 that are not
card ids. PF12 only consults `_pf_cat` when the engine tables are unreachable, so on the no-`--data` path an id that does
not exist can read as "exists". That fallback is already a false-reject machine for other reasons (see entry 62); it needs
its own pass, not a silent patch here.

## Greens that cannot fail: the open list (2026-12-07, driver `14e14194`)

**Driver note.** This list was made on `14e14194`, which is not the branch tip's driver: the tip `b8f7c7a` carries
`96f7877d` and `a8a6970` carried `889b53f4`. Each entry below cites the build it was measured on, not the tip.

A green that cannot fail is a cell whose verdict is the same whether or not the card works. Five were found today (entries 58, 59,
60, 61 and 66). The rest of this list is what the same shape looks like elsewhere in the corpus: each item names the mechanism, the
cell or the count, and the check that would catch it. None of it is fixed.

1. **A flip-family act with no `auto_dlg` drives nothing.** `_drive_auto` runs only under `act.get("auto_dlg", false)`
   (3766, 3887, 4010); without it the act calls `_idle(duel, 4000)` (3772, 3894, 4012), which runs frames until the duel is idle and
   answers nothing. 94 of the 152 cells in `native_flip`, `joey_flip` and `native_flip_summon` carry no `auto_dlg`. A card that
   opens a dialog stops the idle at once and the board never moves, so every absence-expect passes. Named cell:
   `flip_3065_own_gy.json` "3065 Des Feral Imp (p1) FLIP via battle flip -> p1's own GY card shuffles" asserts `p1.grave.count: 0`
   with no `auto_dlg`. **Detect:** re-run with `auto_dlg: true` and `jdlg`; if the verdict moves, the green was silence. That is the
   same experiment that turned 34 cells RED when the lane added the declaration.

2. **The declaration penalty (entry 60).** Removing the declaration is the cheapest route to a green on the flip kinds.
   **Detect:** a cell's verdict must never improve when a declaration is removed; record a missing declaration as RECORD or
   UNMEASURED, never GREEN.

3. **The `expect_space` swap (entry 61).** Armed by a name fragment, with its named control absent. **Detect:** the control must
   exist and be RED; every armed cell must declare the key.

4. **No click route under the flip kinds (entry 59).** `_drive_auto` never clicks a board target. **Detect:** a `card_action` twin
   with `targets` for every designation card, plus a control with the click suppressed that must go RED.

5. **`ui_ans` has no declaration guard.** `_drive_auto` answers every `ui_pending` with `ui_ans` (8052, 8099), default 0, and no
   guard requires the key, where the dialog answer has one at 7931. A cell that asserts the effect of a particular UI choice without
   declaring `ui_ans` proves option 0. **Detect:** charge a guard when a `ui_pending` is met and `ui_ans` is absent, the shape of
   7931; today only the `AUTO_UI ... -> 0` line records it.

6. **A key read only on another act's branch.** The strict validator rejects keys no code reads anywhere, and the per-act unread-key
   guard exists for `attack_declare` (425) and for the dialog keys (7922). A key this act never reads but another act does is a gate
   nobody sets, and the cell passes on the default. **Detect:** the key-by-key table in this register, applied per act kind rather
   than per corpus.

7. **Cells whose every expect the untouched board already satisfies.** 149 of the 2251 corpus cells assert nothing but zero, false
   or empty. That is legitimate when the board starts non-empty (the card left the zone, the LP moved); it is a no-op when the zone
   was empty and stays empty. **Detect:** require one positive assertion about the effect, or a twin cell that asserts it, and treat
   a cell whose every expect holds before the act as RECORD.

8. **A clock stop on a GREEN cell.** `AUTO_TIMEOUT` and `AUTO_STOP` return without a verdict (8056-8059, 8106), so a drive that
   never reached the effect leaves the absence-expects satisfied and the cell GREEN. Entry 55 made the timeout a clock rather than a
   verdict in the report; at the cell it is still a pass. **Detect:** a cell that prints either line is UNMEASURED, and the check is
   a grep of every run's log for a GREEN cell carrying one.

9. **`record_only` is the shape to copy.** The driver gives such a cell the verdict RECORD, "never a pass, never a card finding"
   (2112), and PF27/PF28 reject a cell that asserts nothing without the marker, or carries both a marker and a claim (902, 907).
   Items 1, 2 and 7 need the same treatment, not a new mechanism.

10. **Mixed-dialect runs can pass with unjudged cells.** A one-cell default-Yugi run with a Joey fixture exits nonzero because no cell was judged, but the same NOT JUDGEABLE cell beside one passing Core cell was ignored by the exit rule. Corpus audit at f3c7dad: 248 Joey-required fixtures across 92 files, 159 with `expect` claims, are exposed when a lane runs the corpus under the default `--game=yugi`. **Detect:** any `not_judgeable>0` must make the run nonzero unless the run explicitly opts in with `--allow-unjudged`.

## What the list measured (2026-12-07, driver `14e14194`, corpus 2,254 cells in 411 files)

Every item below was counted against the corpus and the driver, not estimated. Four of the nine had a larger number in the first
draft and lost it to a check that already existed; those corrections are part of the result.

1. **94 no-drive cells, 0 false greens.** A flip cell with no `auto_dlg` that leaves a dialog, list or `ui_pending` open is caught by
   the PROMPT LEFT OPEN guard at scenario end (1996) and reads "PROMPT LEFT OPEN, NOT A DEAD CARD". Verified firing on `ctl_0024` in
   the 200-frame log. The live damage on this act family is the 34 declarations, not the 94 drives.
2. **34 false REDs, fixed on a branch.** `entry-60-dlg-unexercised` (`f921c89`, driver `5f2dbcdf`), unrun, with the four
   expectations written down before the run.
3. **3 cells armed by a name fragment, none declaring the key.** All in `flip_j1`. The control the change names landed at `0e7f5f4`
   and is unrun: A green, B and C red is what has to be seen.
4. **62 target-naming cells, 0 broken today.** `targets` is read only for `can_attack_target` and `card_action`, and the whole corpus
   has 2 of each. The 3 designation cells driven through `native_flip_summon` are single-candidate, so the forced auto-pick measures
   the card correctly. Coverage gap: 16 cells with two or more monsters on a side, 8 of those narrowed by race. Entry 59.
5. **0 cells.** All 58 `auto_dlg` cells declare `ui_ans`. The missing declaration guard is latent in the driver only.
6. **0 cells.** Every one of the 16 KIND-scoped keys and 66 RIG-scoped keys in the table above has zero off-kind declarations across
   the corpus. Method: the table's own `kinds:` restriction compared against every cell's `act.kind` and scenario `kind`.
7. **0 cells provably unfalsifiable.** The 149 all-absence cells are 3 must-fail controls and cells that each have a sibling in their
   own file asserting the opposite on the same board - a Cancel cell against a "same setup, no Cancel, the effect happens" control.
   The first pass reported 11; that was an artifact of a filter that did not parse hand and grave card ids, so it counted cards the
   scenario does place as absent.
8. **12 GREEN cells carry `AUTO_TIMEOUT`, and every one carries a positive expect** (`p0.field.5` 0 where a card was, or the card id
   where it must stay). A cell that asserts the card left the zone and reads GREEN has shown the effect happened. Predicted to stay
   where they are; a 3x-frame run is requested as confirmation, not as a hunt.
9. **`record_only` unchanged**: RECORD, never a pass, PF27/PF28.

### 65. A UI cell that only passes when the window is forced to the canvas size is measuring the harness

**Looks like.** A UI cell that clicks at CANVAS coordinates and fires the click with `Input.parse_input_event`. `project.godot`
stretches an 800x600 canvas into a 1200x900 window, so on any box not forced to 800x600 the click lands outside the button.

**Measured, by the chat lane, and then hidden by its own setup.** Its runs carried a screen-size flag that made the stretch the
identity, so it reported 13 checks 0 failed where the ship lane measured 13 checks 6 failed, and the same 5-of-6 signature on
`hover_press`. After the cells were corrected to `get_viewport().get_final_transform() * rect.get_center()` with `push_input`, all
five cell families pass at 800x600 forced, 1280x720 forced, and the default 1200x900.

**The rule.** A UI cell that only passes when the window is forced to the canvas size is measuring the harness's assumption, not the
game. A cell must be run at a size it did not choose, and a flag that makes a transform the identity is a flag that removes the
measurement.

**The second half, which matters more.** When two lanes disagree about the same cell, the disagreement is evidence about the
instrument, not about who is right. This is the fifth time today that a number moved because something in the harness was doing the
work rather than the card: entry 54 (a counter inside an exclusive bucket), entry 57 (a cell colour read as a control verdict), entry
60 (an honest declaration charged as a failure), entry 61 (a swap with no control), and now a transform that was the identity only in
the run that reported green. In every one of them the wrong number was the one produced by the lane that owned the cell.

10. **Mixed-dialect batch, 248 unjudged fixtures, exit hole fixed.** Current 2,254-cell corpus at f3c7dad: 248 Joey-required shapes across 92 files; 159 carry an `expect`. A measured two-cell probe before the fix was `executed=2 judged_passed=1 not_judgeable=1`, `failed=0`, `== EXIT code=0`, process RC 0. A one-cell wrong-dialect run was the contrast: `executed=1 judged_passed=0 not_judgeable=1`, exits 1 because nothing was judged. Fix on this branch makes any `not_judgeable>0` nonzero unless the invocation supplies the explicit bare flag `--allow-unjudged`; the allowed case is printed by name. The 248 fixture contents are unchanged.

### 67. A merged batch and a parallel batch both produce numbers that are not the corpus

**Two fixtures, one name.** A merged harness invocation identifies a cell by its scenario `name`. Two fixtures in the same batch
that carry the same name collide, and one SPEED row can be read as the other's. `bench_harness_corpus.sh` colours fixtures
first-fit by scenario name and refuses a fixture that repeats a name inside itself, so no batch carries a name twice. A green or
a timing from a merged batch that was not built that way cannot be attributed to a fixture.

**Two invocations, no speedup.** The harness refuses concurrent Godot processes with exit 3 before any cell is read, so two
simultaneous invocations on one host measure nothing about parallelism: the wall clock of a corpus run is a serial number. The
collector skips a batch whose log says `TIMING CONTENDED` instead of averaging it in.

**The counts survive, the attributions do not.** A merged batch's totals are still totals: a name collision changes which fixture
a row is credited to, not how many cells ran or how they were judged. Entry 60's ten-file certification was first taken from four
merged runs, and when it was rebuilt one invocation per file the counts came back identical - 34 declarations and 41 executed
cells both ways - while only the per-cell attribution had to be rebuilt. So a merged batch is not a reason to re-run a week of
batches: re-run when a named cell's file is load-bearing, not for the arithmetic.

**Check.** A batch manifest carries no repeated scenario name; a batch log shows `TIMING CLEAN:` and `== SPEED TOTAL`; and the
summary prints a SPEED row for every declared cell before any wall clock is quoted.

### 68. The rule ids have no runnable twin at all, which is worse than drift

The ids were documented in the driver as matching `preflight_fixtures.py`, "the runnable twin (same wording, same
order)". That file does not exist: it is in no commit on any branch (`git log --all -- '*preflight_fixtures*'` returns
nothing, and every remote branch in the repo was searched) and it is nowhere on disk. So the twin is not drifting out of
step with this driver, it was never here.

**What that means until a twin lands.** The 44 rule ids (entry 62), the four rules added with them (`PF20A/B/C`, `PF30`)
and the two splits after that (`PF21` name resolution, `PF08` categories, entries 63 and 64) are this driver's own
vocabulary. A sweep record, a lane note or a register entry that quotes a PF id is quoting this file, and nothing outside
it should be trusted to agree with it. The comment at the head of the pre-flight block now says so instead of claiming a
twin.

**What a twin has to carry when it exists.** The same split map (a bare id means one rule, a suffix names which), the same
`expect_fail`/token/act-bound exemptions, `PF30`'s unread-key set, the `_pf_id` name resolution on both sides of the PF21
comparison, and the base-table category source PF08 now reads. Landing it from the old wording would drift on day one. No
path is invented here: whoever owns the twin names it.

### 69. A census with no `--data` refuses instead of guessing: 79 false rejects became one named refusal

**The defect.** Without `--data` the engine's base table (`<data>/common/db/cards.json`) is unreachable, so PF12 falls
back to the two JSON catalogs. The fallback is worse than nothing: `translations/arabic-cards.json` is keyed by ROW INDEX
("0".."1462") and carries no category, so it invents existence for every id up to 1462 and gives PF08 nothing at all.
Measured on this corpus with no `--data`: **79 reject events over 53 file-cell pairs, every one of them false**, on ids the
engine loads fine (the ids that do get rejected are the ones ABOVE 1462 that the pack does not carry, which is an artifact
of the row-index keys, not a fact about the corpus). A lane that forgets the flag was handed 53 findings.

**The fix.** `_preflight_fixtures` now refuses before it opens a file: if a walk was asked for (`--preflight` or
`--scenarios`) and `_pf_engine_ids` is empty, it prints one named refusal naming which half is missing and why a walk in
that state is not a measurement, and returns a sentinel the caller turns into rc=2 with no verdict and no reject list.

**The measurement, same corpus, driver `4e061b9e` before and the driver after this commit (md5 in the trailer) after.**

| measure | before (no `--data`) | after (no `--data`) |
| --- | --- | --- |
| rc | 2 | 2 |
| reject events / file-cell pairs | 79 / 53 | none: no file opened, no cell walked |
| verdict line | `rejected=79 ... files=412 cells=2255` | absent (there was no walk to report) |
| lines in the log | 1,760+ | 22, two of them the refusal |

| measure | before (with `--data`) | after (with `--data`) |
| --- | --- | --- |
| rejected / files / cells | 1 / 412 / 2,255 | 1 / 412 / 2,255 |
| PF08B, PF08C, PF21D, PF21E, PF30 | 6, 0, 180/103, 990/604, 3/3 | identical |
| W04A, W04B, W05, W06, W11 | 57, 13, 250, 12, 6 | identical |

**Scope, stated so it is not discovered later.** A single-fixture run (`--scenarios=<file>`) without `--data` now refuses
too, because it pre-flights the same way and produced the same false PF12 rejects. A run that asks for no walk at all
(neither flag) is untouched: it still prints the `== PRE-FLIGHT SKIPPED: ... this is not a census` line and carries on.
The `_pf_cat`-based PF12 existence fallback is now unreachable for any walk; it is left in place rather than deleted
because the same catalogs still answer "is this id a pack card" elsewhere, and deleting a fallback without a replacement
is how the next false reject gets built.

### 70. Mixed-dialect batches can exit clean with cells that were never judged

**Corpus.** At f3c7dad, 248 of 2,254 fixtures across 92 files require Joey placement keys (`jfield`, `jplace`, `jgy`, `jst`, or `jst_up`) without a nonempty Core `field`; 159 of those carry `expect` claims. They are NOT JUDGEABLE under the default Yugi dialect. No scenario in the corpus declares `game`.

**Before the guard.** A two-cell probe with one such Joey cell and one passing Core cell reported `executed=2 judged_passed=1 not_judgeable=1`, `failed=0`, and `== EXIT code=0` (process RC 0). The single-cell wrong-dialect contrast reported `executed=1 judged_passed=0 not_judgeable=1` and exited 1 because nothing was judged. The mixed run exposed the gap: a passing neighbor hid an unjudged cell.

**Guard and measurement.** The driver now fails whenever `not_judgeable>0`, unless the invocation explicitly supplies `--allow-unjudged`. The default mixed probe now reports `== EXIT NONZERO FROM NOT JUDGEABLE`, names the untested cell, and exits 1; with `--allow-unjudged`, it prints a named allowance line and exits 0. The single-cell probe remains nonzero by default. The 248 fixture files were not modified.

## The click-route population: eleven cells, nine pinned runners (2026-12-07, pre-patch helper f332c5f)

Every cell below drives the real duel scene through `_mouse` (tests/duel_harness/ui_kitab.gd:61), `_rclick` (:105) or
`_list_marks` (:543), which pass canvas points straight to `Input.parse_input_event` before 0dad3d4. Each runner pins the
window to the canvas, so the transform is identity and the defect cannot show:

The three line numbers above are corrected to this tree. The entry as first written cited 84, 129 and 702, which are the same
three helpers in the post-`0dad3d4a` helper; on this tree, where `ui_kitab.gd` is the pre-patch one, they are 61, 105 and 543.

    tests/cells/kit.sh:7                  xvfb-run -a -s "-screen 0 800x600x24" $GODOT --resolution 800x600   (ui_kitab)
    tests/cells/run.sh:7                  same pin                                                             (ui_driver)
    tests/cells/ctl_hand_native_list.sh:17, ctl_mark_list.sh:15, ctl_hand_activate.sh:13  same pin            (ui_kitab)
    tests/duel_harness/run_drop.sh:26-29, run_scene_probe.sh:14-17, run_silent.sh:9-12, run_rig_identity.sh:3    same pin

The eleven, and nothing else, need re-running when the helper changes:

    1. 2574 Exodia, GAME=joey      --card=2574 --field_p=21:0:0,21:1:0,21:2:0,21:3:0,21:4:0     (kit.sh)
    2. 2574 Exodia, GAME=yugi      same arguments                                             (kit.sh)
    3. 2574 Exodia, GAME=kaiba     same arguments                                             (kit.sh)
    4. 3137 effect destruction, joey   Dark Hole 335 + Dragon 81 on field, --grave_p=3137      (kit.sh)
    5. 3137 effect destruction, yugi   same arguments                                         (kit.sh)
    6. 1008 Monster Reborn, gy 2561, --activate=1 --list_tap=1 --list_slot=0                  (ctl_hand_native_list.sh)
    7. control 1008, empty graveyard - must stay RED                                          (ctl_hand_native_list.sh)
    8. marks, 1081, --list_marks=0,1,2,1,3,4                                                  (ctl_mark_list.sh)
    9. scroll, 1081, --list_wheel=3 --list_marks=4                                            (ctl_mark_list.sh)
   10. 3237 / 3314 / 3227 hand activation and its negative                                    (ctl_hand_activate.sh)
   11. 3176 joey (f3176c_joey.json, expects 'Choose a card') and the fusion list (fp2_joey.json, zone 0 == 216)   (run.sh)

A cell on this list that reads green was measured with the window pinned to the canvas; it says nothing about an unpinned
run. One of the eleven is measured both ways, cell 6 on the pre-patch helper f332c5f: pinned, PASS with all five markers and
board `field=["z0:2561D@2500/2000"] gy=[1008]`; unpinned, rc=124 VOID with `win=(1280, 1024) cs=(800, 600)`, the engine
dialog left open at `hover=-1 pressed=-1` until the timeout. The other ten are the population to re-run, not a set known to
fail.

## The level pick is per-character, measured on .112 (`4de09a38`)

`new_ladder_validate.tscn -- --data=... --storage=...` on the shipped tree: rc 0, 575 OK, 0 FAIL, `VALIDATE done fails=0`.
The scope case gives kaiba `nl8` while yugi stays `auto`:

    OK   SCOPE kaiba nl8 leaves yugi on the original ladder
    OK   SCOPE yugi plays his own original level-1 deck=yugi/file/cpujj.json
    OK   SCOPE kaiba plays his own level-8 new deck=newladder:kaiba:8:0
    OK   SCOPE yugi strip reads his own level 1: Level 1 · 0/1
    OK   SCOPE kaiba strip reads his own level 8: Level 8 · 0/1

So a level picked for one duelist does not move another duelist's level, deck or strip in the build players have. The keys are
`SaveData.data["stats"][game]["new_level"]` and `LauncherSettings.offline_difficulty[game]`, both scoped to the duelist, and
`new_ladder.gd` and `launcher_settings.gd` are identical between `4de09a38` and build-100, so this is not something that changed
after the cut. Still unmeasured: the same pick made through the setup overlay on a device. This run drives the setup API and the
strip directly.

### 71. The corpus has no silent, non-dialect claim that asserts nothing

**Population and date (2026-12-07).** The live preflight walked 411 fixture files and 2,254 scenario cells. "Dialect" and "RECORD-only" are two axes, not one partition: 43 Joey-dialect cells are deliberate RECORD cells. The exclusive four-way split is 205 dialect claim-bearing + 43 dialect RECORD + 965 non-dialect RECORD + 1,041 non-dialect claim-bearing = 2,254. Across all cells, that is 248 dialect, 1,008 RECORD, and 2,006 non-dialect; the preflight rejected 0 file-cell pairs and skipped 0 fixture cells. The dialect subset is counted separately in entry 70. Its `no_declared_claim=0` is a static no-claim check with no dialect carve-out; do not apply that number to the 248 dialect cells.

**The question searched.** A claimed outcome with no assertion path would be a silent green under any correct dialect. I checked the full-corpus preflight classification, claim-reader inventory, and runtime end-of-cell paths for that shape: no non-dialect cell declares a claim while landing in the no-claim bucket, no fixture was skipped or rejected, and a declared top-level expect that misses its normal reader goes through the `ACT DID NOT ASSERT` late-check guard. Result: **0 cells in 0 files** found in the dangerous non-dialect bucket. The file::cell list is empty. This records a searched absence, not a claim that the condition can never exist.

**A count that does not line up with cells missing.** `vilepawn.json` cells 1 and 2 compare nested `act.targets[].expect` values directly in `can_attack_target`; the checks run and belong in claim-bearing, even though that branch bypasses `_asserted_claim`. There are three comparisons across those two cells (two in cell 1, one in cell 2). The harness's asserted/evaluated-claim counter is understated by **3 checks**, not by 2 cells. The checker can be made to count these, but this audit leaves the driver unchanged and does not fold them into the dangerous bucket.

**Runtime colour caveat.** The declaration preflight does not measure how many of the 2,006 non-dialect cells finish red versus guarded. That needs runtime runs under the matching game dialect, with per-cell verdict and guard output classified across the corpus; those counts are **not measured** here.

**Population after the twin.** The tree as it stands after `ctl_0024b_ok.json` was added with the 9999 pair walks
412 files and 2,255 cells; the numbers above are true of the 411-file, 2,254-cell census this entry names.

### 72. The guard table says which of its own rows are unmeasured, and that is worth more than one that reads complete

**Population (2026-12-07).** `guard_audit_logs/GUARD_AUDIT.md` audits 40 guards in the driver: A load-time and pre-flight 9, B setup/board 7, C act-path/route 3, D dialog 6, E expect/verdict 15. Each row carries a per-side mark: `M` measured in a log in that folder, `S` static read only, `-` not established. A row with one side only is marked UNPROVEN and is not evidence, so the table distinguishes what is proven on both sides, what on one, and what on neither.

**Nine rows are unproven on both sides**: registry-unavailable, `attack_declare` unread, unknown key, the `--control` holes, CELL BUDGET, BAD ZONE QUERY, the SPELL to GY row, and the board-not-loaded family. A guard table that names its own unmeasured rows is the honest artifact; a complete-looking one is not, because the unmeasured rows are exactly where a false red or a green machine hides.

**Re-measured on the landing tip** (`b8f7c7a1`, then `dea12774`), not taken from the audit's own logs: `flip_427_own` 2 scenarios 0 failed exit 0; `p20_flip` 7 scenarios 0 failed exit 0, census `executed=7 judged_passed=7 judged_rejected=0 controls_broken=0`; `flip_j1` under `--game=joey` reads its cells RECORD with `DLG UNEXERCISED` printed, which matches the entry-60 correction that the four `flip_j1` controls read RECORD and then `CONTROL OK`, not GREEN.

**The invocation is part of the number.** A bare `flip_j1` run without `--game=joey` marks every cell `NOT JUDGEABLE (wrong dialect for this sweep)`, and a bare `p20_flip` run needs longer than 55 s to reach a verdict. Quoting a census from either of those runs would produce a number nobody can reproduce; the fixture and its flags travel together.

### 73. A control run passed while the plain run was red, so a control run alone cannot catch a key changing its return type

**What happened.** A harness change made `pN.dlghas.<msg>` and `pN.dlgtext.has:<text>` return `1|0` instead of `true|false`, to let a cell assert the msg id. `prompt_which_twin.json` still asserted booleans. The plain run read 2 cells RED, exit 1, with `expected p0.dlgtext.has:from your Deck == true, got 1`. The `--control` run of the same fixture stayed exit 0 with `8/8 flipped expects rejected` on both twins, because a flipped boolean expectation fails for the same reason the unflipped one did: the reader's type, not the board.

**Bisected, not assumed.** The same fixture on the same tree with the reader change stashed reads 5 scenarios 0 failed exit 0, so the change caused the reds and the branch did not.

**Blast radius, counted.** Across the 412 fixture files the only boolean expectations on `dlghas.` or `dlgtext.has:` are the five lines in `prompt_which_twin.json`. The fixture side was the side to move and the change closes completely; had other fixtures carried booleans, the reader would have been the wrong side to move and the fixtures the right one.

**The rule.** Run the plain pass as well as the control pass. `--control` proves that the checks can reject a wrong expectation; it cannot prove that a reader still returns the type the expectations were written against.

### 74. PAIR can read asserted=7 failed=0 on a run where nothing happened, so the online verdict is PAIR plus the cell's own expectations

**What PAIR measures.** `compare_pair.py` reads each client's own `XSTATE` line and compares host to guest, plus optional expectations passed on the command line. Host-equals-guest is a consistency check: it says the two clients agree, not that the effect occurred. In the failing run the lane measured, both sides agreed on a board where the attack never happened and `PAIR` still read `asserted=7 failed=0`; the case failed on its own LP and prompt expectations. So an online cell must always carry expectations, and the online verdict is `PAIR` plus those, never `PAIR` alone.

**One count, one name.** `net_client.gd`'s TRAILER now prints `client_checks=N failed=M`, and says in the line that the online verdict is `PAIR asserted=N`, not this count, so the two counts cannot be read as each other. `compare_pair.py` reads the renamed field.

**One history for one file.** The replacement patch ships `compare_pair.py` as a new file while this branch already carried one from the earlier online rig, so it arrived as a conflict. The two versions were identical except the TRAILER field name (`asserted=` to `client_checks=`); the patch side was taken and there is one `compare_pair.py` on the branch, reading the renamed field. Do not re-add the earlier version: the only difference between them is the field name.

### 75. A frame budget is a frame count, not wall time: `--peerdone` waits for the peer's budget, not its trailer

**What happened.** Under `--fixed-fps 60` on a 1 CPU / 2 GB box the idle guest burns its 750 frames at full speed while the host's sim runs well below 60 fps, so the guest finishes and closes the connection before the host can attack: guest 39 packets, last at frame 203; host 36, last at frame 198; host `ok=false` from frame 292. 0 of 3 runs passed. That is why "always --fixed-fps" fits the rig lane's box and not this one.

**The fix.** `--peerdone=<prefix>`, passed by `run_online_pair.sh` as `--peerdone=/tmp/online-$T`: each client writes `<prefix>-<role>` when its own budget is reached and keeps stepping frames until the peer's file exists plus 30 frames, or a 90 s wall cap (then `!! FAIL`). With it, fixed-fps passed 3 of 3 and the normal run 2 of 2. Set the flag with `PAIR_GODOT_FLAGS="--fixed-fps 60"`; the default is no flag. This waits for the peer's budget file, not the peer's trailer: the XSTATE is still captured by each client after its own loop.

**The phase gate stays; two actions get a second path (additive).** The driver acted only on `f % 10 == 0`, so a main phase (ph == 2) shorter than 10 frames was never seen and the host never made its tribute summon (blast_host_attacks 2 of 20 failed, then 20 of 20 passed). The gate is not removed. It is skipped for exactly two actions - `if f % 10 != 0 and not _want_ha and not _want_dres:` returns early - so the hand action and direct_resolve fire on the frame where ph == 2 is observed, and every other click stays on the gate.

**Packet receipt.** Each client prints `RX role=.. received_packets=N last_rx_frame=F final_frame=F` before XSTATE.

**Activation, for the record.** The engine's own action path on the guest (menu-action bytes + f53a400, no tap), packets over the local relay, no side answering for the other, Joey not covered.

**Measured here, not only by the author.** The 3-of-3 and 2-of-2 above are the patch author's numbers on their tree. This lane's own run on the landing tip (`de396d7c`, that branch's game tree and its own harness, local relay): `online_regression.sh blast_yes` PASS, `PAIR asserted=7 failed=0`, host and guest XSTATE identical (`A{lp=7000 field=[] gy=[2511,2557] ban=[]} B{lp=8000 field=[] gy=[3073] ban=[]}`), both `RESULT fail=0`, trailers `client_checks=0 failed=0`. The PEERWAIT path is in that log: the host reached its budget at frame 750, saw the guest's file at frame 1226 and stepped 476 frames past its own budget before finishing at 1256; the guest reached 750, saw the host's file at 750 and finished at 780. Start the local relay before blaming it: `relay-server` needs `npm install` (the `ws` module), and without it node dies with MODULE_NOT_FOUND while both clients report connect_failed and missing_code, which reads like a relay fault and is not one.

**The fixed-fps rule is conditional, not absolute (corrected).** The rig lane's "always --fixed-fps" holds only when `--peerdone` is on. Before the peer wait existed, fixed-fps was 0 of 3 on blast_host_attacks, because a fixed-fps guest burns its frame budget while a slow host is still simulating and closes the connection before the host acts. With the wait it is 20 of 20 in each of the two configurations, default and `--fixed-fps 60`, and all eight cells in online_regression.sh pass with the host == guest XSTATE check: blast_host_attacks, blast_yes, blast_decline, blast_control, trap_window, trap_window_control, equip_3054, equip_control. Those are the online lane's numbers on its tree; this lane's own run is the single blast_yes PASS above.

**Do not "fix" the peer wait into a trailer wait.** Each client prints its trailer after its own loop, so two clients that each wait for the other's trailer deadlock. The wait is on the peer's budget-reached file on purpose.

### 76. The range, printed: `4de09a38..340470cf` is 12 files and 492 insertions, and the deck-code work is in .113

**What was wrong.** A report read `4de09a38..340470cf` as one game file changed. Printed as a range it is `12 files changed, 492 insertions(+), 41 deletions(-)`: `duel_port_m.gd`, `chat_cell/chat_quick_cell.gd`, `chat_cell/chat_quick_cell.tscn`, `chat_cell/chat_refusal_cell.gd`, `duel_harness/bench_harness_corpus.sh`, `duel_harness/run_online_pair.sh`, `duel_harness/ui_kitab.gd`, `duel_harness/ui_ritual.gd`, `hover_press/hover_press_test.gd`, `shot/autoshot.gd`, `ui_driver/ui_driver.gd`, `ui_driver/ui_walk.gd`. That is the harness work, not one file.

**The rule.** Before a range is quoted, print what it matched: `git diff --stat <a> <b>` and the file list. A range read as a single path is how a wrong count reaches the register.

**The deck-code work, settled by content.** `f99ea8ae`, `5d777d16`, `6a31da14` and `82c0b8f2` are in .113's tree (`a6a2a070`), and the test is a diff against the series tip, not ancestry: `deck_code_dialog.gd` there is byte-identical to `6a31da14`'s post-image, `deck_import_picker.gd` to `82c0b8f2`'s, `deck_editor.gd` to `9590bf59`'s. `22d3904f`'s `Vector2(0, 160)` is superseded by `82c0b8f2`'s `ROW_H * 4.0 + ROW_GAP * 3.0` in the same series, so the import button fix is in .113 in its later form. `659b6dd7` is the .110 version stamp, superseded by .113's own. So the code-field fix and the picker tail did reach .113.

### 77. A control's claim must be false about the card, and its inversion shows as CONTROL BROKEN (2026-12-07)

A control cell declares a claim and carries `expect_fail: true`, so it is green when its claim is FALSE. A sound control therefore declares a claim that is false about the card: the claim fails, the control goes green, and `CONTROL OK` means the harness can see a failed assertion. A control that declares the card's REAL behaviour has a claim that passes, nothing fails, and the cell reports `CONTROL BROKEN: no check of its own failed, so this control cannot detect a wrong result`.

So the inversion signature is CONTROL BROKEN, not a green, and a control cannot be judged without the card's text. Comparing the control's expect keys to its subject's cannot separate a sound control from an inverted one: both shapes are identical in the fixture. Measured across 52 controls in 54 fixture files: 46 sound, 6 inverted, 0 unjudged. The six were the 1048 trio (claim "stays face-down" is what the card does), Shadow Tamer 2728 (the control matched the card and the subject did not), and the native_drive "no answers" control, whose expect was identical to its own subject's.

An earlier reading of the same data said "52 controls carry expect_fail with dict expects, therefore the inversion is in the data". That was wrong as stated: the flag is uniform and correct. The question was always whether each control's claim is false about its card, and 46 of 46 judged were. The difference between "the data is inverted" and "one card's text was read wrongly and copied into three fixtures" is the whole finding.

**A timeout kill is void, not evidence.** A run killed by the caller's timeout says nothing about the code under test: it is VOID for the caller's patience, not a fact about the code. This lane lost a diagnosis to that this morning, and the next reader will lose the same one without the line here.

### 78. Designation cells for 500, 540 and 640, and the limit of the click route: `card_action` is Core only

Three cells plus their controls, each driven through `card_action` action 1 with a real click on the target: 500 Man-Eater Bug, 540 Hane-Hane, 640 Invader of the Throne. Measured `executed=6 asserted=18 failed=0 guards=0`, exit 0, and each control RED as intended (`CONTROL OK`). The 640 control prints four WRONG PLAYER warnings, which the control switch makes legitimate.

**Re-run and certified, on my own numbers.** Fixture `des_cov_a.json` (md5 `c1e0b9c8dd6686e10643b1f89c869fae`, 6 cells), worktree
`/tmp/y7` at register tip `1392cb1`, driver `96f7877d713ad696f544bbff26188d8f` (this entry's figure was measured on `14e14194`),
imported earlier the same day before any run, `--headless --data --game=yugi --strict`. A single-invocation run of all six cells
exceeded my 120 s wall clock at cell 6 and has no trailer, so by entry 79 it is UNMEASURED as a file; the fixture was measured as two
three-cell runs of the same six cells instead. Half A `executed=3 judged_passed=3 judged_rejected=0 not_judgeable=0 record=0` and half
B the same, six `DONE` verdicts each naming its own cell, `EXIT judged=6 record_only=0 failed=0 cells_read=6`, exit 0 on both, and
zero `ACT DID NOT ASSERT`, `NO EXPECTATION REGISTERED`, `ABORTED`, `is not in that pile`, `PUMP GAP` or `DLG GUARD` lines across the
two logs. All four conditions of entry 79 hold, and the lane's figure reproduces exactly: `executed=6 asserted=18 failed=0 guards=0`.

**`judged_passed=6` counts the controls, and this entry must not be read as six green cells.** The three click cells pass on their own
expects (`asserted+3` each); the three controls pass as controls (`CONTROL OK: false expectation failed as intended (2 failed check(s)
not counted, 0 guard failure(s) kept)`). The claim is **three click cells ok and three controls red as intended**. Six is the census's
`judged_passed`, and three of those six are cells whose job is to fail: recorded as six green cells, the same run would have to be
withdrawn.

**The limit belongs next to the cells.** `card_action` is Core only, so a Joey cell has no click route at all. Do not write a Joey designation cell expecting one: the route does not exist, and that absence is not a missing fixture.
**Every verdict names its worktree.** A verdict recorded here states which worktree it ran in and whether that worktree was imported fresh. A tree that boots with autoload compile errors and still drives the duel core can hand back a green nobody can defend, so the state of the tree is part of the measurement, not a footnote beside it.

### 79. "Executed" is a label about the driver's path, not about the act

**The headline, because it outranks the entry.** The four conditions below are necessary and not sufficient. `flip_sweep_b` on the
current tip satisfies all four - seven `DONE` verdicts, zero `ACT DID NOT ASSERT`, zero `NO EXPECTATION REGISTERED`, zero `ABORTED`,
zero `PUMP GAP`, zero `DLG GUARD` - and all seven cells still read RECORD with `failed=0 guards=0` (entry 60). So `failed=0` with
`guards=0` is the signature of a recorded cell as much as of a passing one, and only `judged_passed>0` for that cell is a pass. Any
figure quoted as a green has to carry that number.

**Looks like.** The census line for a cell says `executed=1` and the log prints `== CELL '<name>' RED (asserted+N)`. Nothing in that
row says an act ran. The j-placement gate refuses a j-key cell only on the `zones==0` path, so a cell that declares `field` passes
the gate and runs; its act is then refused (`can_activate=false`) or aborted (an act kind the engine has no handler for), the driver
reads the expects against the setup board, and the cell still prints a verdict.

**Measured by the corpus lane.** On `f3c7dad` (driver `14e1419482b8856ee3c63b8e6a9e6c05`, 12,235 lines): of 248 j-key cells, 5 printed
that label and none of the five dispatched an act. My own scan of the same tree counts 250 cells declaring a j-key and 249 of those
with no `field` key (the row above), so the lane's population of 248 is its own definition and not this entry's count.

**Why it matters.** `executed` is read as "the act was tested". A refused or aborted act measured against the setup board produces a
verdict about a board nothing touched, and the label makes it look like evidence.

**Check.** Before a cell counts as executed: (a) no `ACT DID NOT ASSERT`, `NO EXPECTATION REGISTERED` or `ABORTED` line for it, (b)
the setup did not stop (no `is not in that pile` guard), (c) no `PUMP GAP` or `DLG GUARD` for that act, and (d) a `DONE` verdict
carrying the cell's own name. Without all four the cell is UNMEASURED, not red.

**An entry that states a rule its own figure breaks.** Entry 78 requires that every verdict name its worktree and whether it was
imported fresh, and the 500/540/640 figure in that same entry names neither a worktree nor a fixture nor `judged_passed`. That is the
second entry today written with a standard its author did not apply to the figure beside it. A rule stated in an entry is a claim
about the register's own numbers, not a note to other lanes.


### 80. The PF20 token exemption and the catalog check disagree about the same ids

**Looks like.** `jam.json` carries cards 1921-1923, inside the exemption range written as `1920 and 1924`, and the catalog check
refuses them anyway.

**Why it matters.** The exemption is read as a text expression and fails closed (879-891: if the expression cannot be read, no id is
exempt), while PF12 checks the union of the engine's own loadable ids and the catalog (704-709). An id the engine can spawn as a token
is exempt on one half and refused on the other, so the next file that leans on the exemption is refused as a fixture error when the
disagreement is in the harness.

**Check.** Run the census on `jam.json` and see whether 1921-1923 are refused with PF12 or PF20 named. Reported by the corpus lane;
the two driver sites above are read, the refusal itself is not re-measured here. One rule for one id set, not two.

### 81. A pick cell proves nothing with one row: the list's order is not `deck_top`'s

**Looks like.** `deck_top [[29,555]]` leaves 555 on top (the board prints `decktop=555`) and the window lists the top card first, so
row 1 is 29. A cell that reasoned "pick 555 at row 1" came back RED with 29 summoned, on a card doing exactly what it was told.

**Why it matters.** Reasoning about which row a rule would have taken is not a proof of the pick, and it produces both false reds (a
correct card blamed) and false greens (a wrong card whose expect was written from the same wrong reading).

**The rule.** A pick cell proves a pick by running the same board twice with two different rows and requiring two different cards
out. Measured on `a6a2a070` (driver `2fa50034`, engine `e7c4a512`): 2870 Pyramid Turtle, deck holding 29 and 555, row 1 gives 29 and
row 0 gives 555; 2903 Apprentice Magician, deck holding 103 and 178, row 1 gives 103 and row 0 gives 178. Both GREEN both ways, 2
asserts each, logs `probe_2870_2903_row1_2fa50034` and `probe_2870_2903_row0_2fa50034`.

**Check.** Every pick cell carries two runs over the same board whose rows differ, and the two runs must name different cards. One
run, or one run plus an argument about the rule, is UNMEASURED.

**Same thing from the other end as entry 79.** 79 says a label is not a verdict; this says a single row is not a proof. Both are
about a cell that reports a result without the act behind it.

### 82. A negative control cannot declare the key it controls, so a same-key scan calls every click-route green unbacked

**Found by.** A coverage scan over the 47 cells run on `96f7877d` (41 across the ten certification files, 6 in `des_cov_a`): 12
GREEN, 4 RED, 31 RECORD, and of the 17 distinct keys declared by the six green non-control cells, 16 are also declared by a control
cell in the same set. The exception is `targets`, declared by the three `DESIG` cells of `des_cov_a` and by no control cell.

**Looks like a green the control does not back. It is not.** The control for a click route is the sibling cell that removes the
click. `CONTROL DESIG 500`, `540` and `640` carry the same `expect` dict as their subjects and the same `card_action` act except that
`act.targets` is absent, with `expect_fail: true`. Declaring `targets` in the control would put the click back and the control would
pass, which is the one thing a control must not do. The control exists and it is measured: `CONTROL OK: false expectation failed as
intended (2 failed check(s) not counted, 0 guard failure(s) kept)`. So `targets` is controlled, by omission, and cannot be controlled
any other way.

**The rule.** For a key that *is* the action - a target list, a click, a pick - the control is the absence of the key, not another
cell carrying it. A scan that asks "does a control cell declare this key" reports every such green as unbacked: `targets` here, and
`clicks`, `click_mask` and `uiclick` by the same shape. A lane that believes that scan will re-author controls that already exist,
or worse, add the key to a control and destroy it.

**Check.** A key counts as controlled if either (a) a control cell declares it with a false claim, or (b) the key's subject has a
sibling control whose act is identical except for the key's absence. State which form was used beside the count, because the two
answer different questions: (a) proves the reader is consulted, (b) proves the act depends on it.
### 83. A cell must prove its own precondition fired, in its own log, before any board is read

**Two instances, the same shape.** A UI cell pressed hover, Enter, Enter at fixed coordinates. On a different tree the hand was random
and the layout differed, so it hovered a different card, the flipper never flipped, and the board afterwards read as a clean negative
about the card. The give-away was a card being set from the hand, which the cell had never asked for. A second cell used a reactive
trap as the opponent's set card: the trap fired on a phase change and returned the cell's monster to its hand, so the flip never
happened, and the grave count the cell read was the trap dying, not the effect under test.

**Why it matters.** In both, "no dialog, no mask, board unchanged" was read as evidence about the card when it was evidence about the
instrument. The cell did not fail. It never ran, and its expectations were then read against a board the cell did not build.

**The rule.** A cell proves its own precondition fired before any board is read, and the proof is in its own log: "flipped 2728 at
fN", the mask opened at frame N, the dialog was answered at frame N. Without that line the cell is a non-run - UNMEASURED, never a
negative result about the card.

**Entry 79 is the other half of the same failure.** 79 is the cell that runs and asserts nothing, so `failed=0 guards=0` reads like a
pass; this is the cell that never reaches its assertion, so a quiet board reads like a negative. One says a label is not a verdict,
the other says a still board is not a result, and both are cured the same way: the cell names in its own log the thing it claims
happened - `judged_passed` for the first, a precondition line for the second.

**Check.** Every cell carries a precondition line naming the act and the frame it happened, and a DONE verdict naming the cell. A log
that shows the setup board and then a verdict with no precondition line between them is a non-run, and its colour is about the
instrument.
### 84. A cell whose board did not load is a non-run, and it must not be counted as a record

**Looks like.** `p17_2577.json` declares Fallen Paradise (2577) at zone 5 on p0 in both of its cells. The loader put the card at
zone 10 instead. The run printed `FIELD CHECK p0 z5 declared=2577 got=0` and `!! BOARD NOT LOADED`, and neither cell ever ran its
act - and the file sat in the corpus counted with the record cells, so it read as accounted for.

**Why it matters.** The driver had already said the loudest thing it can say, and the cell was still counted. A non-run that is
counted is worse than a red: a red gets looked at again, a record does not. Every expect in those cells was read against a board the
fixture never built, so the file contributes nothing to the corpus while appearing to contribute two cells.

**The rule.** A cell must be able to say "my board did not load", and that must be its verdict: a non-run, excluded from `executed`,
from `judged_*` and from `record`, with the declared zone and the zone actually found named in the line. Entry 83 is the general
form - a cell proves its own precondition fired; this is the case where the harness detected that it had not and counted the cell
anyway.

**Check.** A run whose log prints `BOARD NOT LOADED` or a `FIELD CHECK ... got=0` line must show that cell outside `executed`, and
the census must carry a `board_not_loaded=N` that names the file and cell. Compare the count of `BOARD NOT LOADED` lines against
`executed` in the same log: a run where the first is greater than zero and the second includes those cells has counted a board that
was not there.

### 85. A control that is false whether or not the effect fires is decoration, not a control

**Looks like.** A control in `fd_optional_batch1` claimed its card at a zone the effect never uses. That claim was false on the board
where the effect ran and false on the board where it did not, so the control's "must fail" contract was satisfied for a reason that
had nothing to do with the effect: it would have passed with the effect working, with the effect broken, and with no act at all. The
lane moved the claim to the zone the effect actually sets before the control could distinguish anything.

**Why it matters.** A control is the only thing that separates "the effect happened" from "the board never changed". A control whose
claim is false at rest makes the same noise in both worlds, so the cell it guards is unguarded while looking guarded.

**The rule.** A control's claim must be true on a board where the effect fires and false on the board where it does not. A claim that
is false on both boards cannot distinguish, and its pass is decoration.

**Entry 82 is the other half.** 82 says a control for a key that *is* the action has to be the omission of that key; this says the
claim has to be discriminating once it is aimed at the right act. A control needs both: aimed at the act, and false only in the world
where the effect did not happen.

**Check.** Evaluate the control's claim on the setup board and on the board where the effect runs. If it is false on both, the
control is decoration and must be re-aimed, not re-run.
### 86. A route that reports success must end on an assertion about where it arrived

**The rule.** A scripted walk - a step file of clicks, a UI route, a script - that reports success ends on an assertion about the
destination: a named screen, a named state, a named node. `rc=0` and "done, 0 failed" say the clicks were delivered. They do not say
the journey happened.

**What it looks like when it goes wrong.** A click route ended on the janken "select your hand" screen instead of a duel and reported
`rc=0` with "done, 0 failed". No step asserted arrival, so every click "succeeded": each one was delivered to whatever was on screen,
and the run was green on a screen three steps short of the thing it was named for. Nothing lied - the route was asked whether its
clicks landed and answered honestly.

**Why it matters.** A route green is read as "the thing works", and it is the cheapest kind of green to produce: no expectation has to
be true, only deliverable. It is the scripted-walk form of entry 79, where `failed=0 guards=0` is the signature of a recorded cell as
much as of a passing one.

**Entry 79 and entry 83 are the two ends of the same requirement.** 83 says a cell proves its precondition fired at the start; this
says a route proves its destination at the end; 79 says a cell has to have judged something in the middle. Absence of errors is a
delivery report in all three cases, never a result.

**Check.** The last step of a route asserts the destination by name and the log prints that assertion with its verdict, so the log
carries a line a reader can fail. A log that shows only per-step ok and `rc=0` has no result in it, however many steps it lists.
### 87. A designation cell must prove that more than one legal candidate exists, from the card database

**What went wrong.** Shadow Tamer (2728) was reported to the build lane twice as a product defect: the engine was said to auto-pick
the strongest legal target instead of asking. Both reports were withdrawn. The board had two monsters that were not two candidates -
the second was Saggi the Dark Clown (33, `type_id` 18, a Spellcaster, ATK 600) - so the effect had exactly one legal target, and
taking it was the correct behaviour. With two real Fiends at unequal ATK the picker opens and lists both.

**The rule.** A designation cell proves that more than one legal candidate exists, and it proves it from the card database rather than
from the board the harness built. "Two monsters on the opponent's field" is not two candidates: the effect's own filter decides, and a
cell that skips that check will read an engine doing the right thing as an engine taking a choice.

**Entry 83 is the neighbouring rule, not this one.** 83 asks whether the precondition fired - did the act run at all. This asks what
the precondition was supposed to contain. A cell can satisfy 83 completely, open its picker and still be measuring a choice between
one option; and the failure it produces is not a red, it is a false accusation against a correct card, filed by whoever reads the
green.

**Two sources, one rule.** The original pool is `data/common/db/cards.json` - 1,114 cards, highest `internal_id` 2389, with
`internal_id`, `names`, `descriptions`, `atk`, `defense`, `level`, `attribute`, `type_id`, `kind_bits` and `category`, and Saggi in it as
33 / `type_id` 18 / ATK 600 / level 3. Everything the game added is in `game/assets/cards/extra_cards.json` - 800 cards, ids 1924 to
3610, with 2728 Shadow Tamer, 2805, 2870 and 2903 all present - and that is where the card lanes read subcategory, ATK and the rest
from. The two files share no id at all (0 in common, and extra_cards still carries 1 ids below 2389 that cards.json does not), so
an id belongs to exactly one of them - and the cell still names which file it read and prints the ids the filter admits from that
file, because a lookup that does not say which file it used cannot be checked by anyone else. A card in neither file is the
real finding - a card in the game with no data behind it - and belongs on its own line, not in this paragraph.

**Check.** Before the run, list the ids the effect's filter admits, from `cards.json` or `extra_cards.json` and say which, and require at least two that the filter
distinguishes - two Fiends at different ATK, not a Fiend and a Spellcaster. Print that list in the cell's log. A cell whose log does
not carry the candidate list has not shown that a choice existed, whatever the picker did.
### 88. A cell that declares no answers runs with the player's choices disabled, so it must not claim a prompt

**The mechanism.** A step that does not declare `answers` or `list_picks` gets `auto_answer = 0` (7841: `-1 if sa_declared else 0`,
applied at 7846). At anything other than -1 the custom pile pick takes the scoring card silently and never opens a prompt: the gate at
`custom_duel_ops.gd:4944` inside `ask_pile_card` (declared at 4916) bails when `duel.auto_answer != -1`, and the two other
`auto_answer != -1` gates at `custom_duel_ops.gd:3571` and `:3624` close the same way. The product never runs at 0: `duel_base.gd:102`
declares `var auto_answer := -1`, `replay_viewer.gd:840` sets `Duel.AUTO_SCRIPT` for replays only, and `tutorial_lesson.gd:27` sets it
back to -1. Zero is a harness state, not a game state.

**The rule.** A cell that cares about a pick must declare `answers` (or `list_picks`), and a cell that does not declare them must not
claim anything about a prompt or about which card the player chose. Such a cell is measuring the harness's auto-answer, not the game.

**What that invalidates.** Any cell whose name or `expect` says the player was asked, was offered a choice, or picked a particular
card, and whose act declares no `answers`/`list_picks`. The card's effect may be entirely correct; the claim about the prompt belongs
to `auto_answer = 0`.

**Half of this is guarded and the missing half is the other half.** 6635-6646 and 7836-7846 flip `auto_answer` to -1 when a step
declares `answers`/`list_picks`, and 7843 charges a `PUMP` warning when a declaring step sets something else. That protects a cell
that declares a prompt and does not get one. Nothing protects the cell that never declares and still claims one.

**Line numbers are build-specific.** The lines above are `96f7877d`. The report that produced this entry quoted 7334/7339 for the
apply, `custom_duel_ops.gd:5096` for the pile pick and `:5008` for a `_local_human_awaiting_pick` helper; on `96f7877d` the apply is
7841/7846, the pile gate is 4944, and no symbol of that name exists in `custom_duel_ops.gd`. Same mechanism, different numbers, and a
reader checking this has to use the build they hold.

**Check.** For every cell whose name or `expect` mentions a prompt, a choice or a chosen card, require `answers` or `list_picks` in
its act or step and require the log line `PUMP: step declares answers/list_picks -> auto_answer=-1` for it. A cell that claims a
prompt without that line is a measurement of `auto_answer = 0`.

### 89. A god cell that fails is failing on `set_card`, and `steps` is the one key that cannot change the outcome

**The mechanism.** The Joey engine's summon/announce handler `f59df40` (`joey_port_zh.gd:47`) takes `set_card` as an argument, and
before it reaches the tribute or level flow it returns done for an Egyptian God being Set - "Egyptian Gods can never be Set (stale
menu / replay / AI): no Tributes are paid", then `if set_card != 0 and kind in [10, 11] and (...) in
CustomDuelOps.EGYPTIAN_GOD_IDS: return _jh_done()` at 82-83, with `EGYPTIAN_GOD_IDS = [2500, 2501, 2502]` at `custom_duel_ops.gd:36`.
The same `set_card != 0` test gates the custom special-summon path at 86 and the tribute path at 103.

**Why it matters.** The intuitive move when a god cell fails is to add `steps`, and `steps` is the one key that cannot change the
outcome, because the handler has already returned. `god1.json` and `god1s.json` differ in exactly one line - `"steps": false` against
`"steps": true` inside the act - and behave identically.

**The rule.** A god cell that fails is a `set_card` failure until proven otherwise. Establish which side of the `set_card != 0` test
the act takes before touching `steps`, and treat a cell that varies `steps` alone as a test of nothing.

**Check.** For a failing god cell, print `set_card` and the branch it took - `_jh_done` against the tribute flow - in the cell's own
log. A cell whose log does not name the branch has not shown that `steps` was ever consulted.
### 90. The prompt queue is type-gated on `Duel`, and a Joey-native duel is not a Duel

**The mechanism.** `_ask_optional_ui` (`custom_duel_ops.gd:3561`) refuses anything that is not a `Duel` object: `if not (duel is
Duel): return false` at 3568, then the local-side, game-mode and `auto_answer != -1` gate at 3571, then headless at 3574. The Joey
engine's object is not a `Duel`: `JoeyPortA` extends `JoeyBase`, `JoeyBase` extends `JoeyFrontier`, `JoeyFrontier` extends
`JoeyDecl`, and `JoeyDecl` extends `RefCounted`. So on a Joey-native duel the Core prompt queue cannot open at all.

**The Joey route that does exist, and it is the part that decides the answer.** The same function's first branch, 3562, sends a Joey
duel to `duel.custom_prompt` when that hook is valid and returns false when it is not. A Joey cell therefore sees a prompt only if
something installed `custom_prompt` for it. That is the route a Joey cell has to name, because the Core queue is not available to it.

**The rule.** Establish which object a cell runs on - and, on Joey, which prompt route answered - before claiming anything about a
prompt on that engine. A cell measured on the Joey native engine that expects a prompt is measuring something that cannot happen
there unless `custom_prompt` is installed, and the log has to say which route produced the line.

**Line and symbol are build-specific.** The report that produced this entry named a helper `_local_human_awaiting_pick` and quoted
its opening guard. No symbol of that name exists anywhere on `96f7877d`; the guard it describes is at 3568 inside `_ask_optional_ui`,
and the `custom_prompt` branch above it at 3562 is not in that report. The type gate and the chain are as described - checked against
`joey_port_a.gd`, `joey_base.gd`, `joey_frontier.gd` and `joey_decl.gd` - so the consequence holds and the entry is worded from the
build it was checked on.

**Check.** For a cell that expects a prompt, print the object's class and the route that answered - the Core queue, or
`custom_prompt` on Joey - in the cell's own log. A cell with no route line has not shown that a prompt was possible on that engine.

### 91. The `IMMEDIATE` line is printed before the answers are applied, so a verdict read from it is a reading of the board before the thing under test happened

**The mechanism.** In the `joey_hand_action` branch, `duel_harness.gd:5415` prints `IMMEDIATE` the moment the card-action handler
loop returns, and everything that could move the board runs after it: the `steps` loop at 5417, the probe at 5421, `menu_before` at
5423, the 4000-frame idle at 5425, the `dlg_answer` loop at 5441 and the `answer_all` loop at 5452-5458. `ANSWERED` at 5459 prints
after that loop, `AFTER` at 5460 prints after it unconditionally, and the harness takes its own verdict from the board at 5460:
`_check_expect(eng, sc)` is at 5469. So `IMMEDIATE` is a snapshot of the board at the instant the handler returned, not an outcome.
`ANSWERED` exists only when the cell sets `answer_all`; a cell without it has `AFTER` as its outcome line and no `ANSWERED` line at all.

**Looks like.** The corpus lane read `IMMEDIATE`, saw the card still in hand with nothing on the field, and nearly filed three working
cells as broken. Measured here on `96f7877d`, `god1.json` under `--game=joey`: `IMMEDIATE` prints `P1 ... hand=[2500, 2522, 2521,
2521, 2521]`, and `AFTER` prints `P0 ... hand=[2522, 2522, 2521, 2521, 2522, 2521] ... deck=33 decktop=2522` with `P1 field={ 0:
"81@2400", 1: "81@2400", 2: "81@2400", 5: "2521(fd)" }` - the hand, the deck and a zone all moved between the two lines, and that
cell carries no `answer_all`, so `AFTER` is the line its verdict came from.

**Why it matters.** This is the false red, and it is the mirror of the false green. A cell marked broken for a reading taken too early
gets "fixed" in the fixture or in the driver, and either way a working cell leaves the corpus and the register gains a finding that is
not there. A red is a claim about the driver; it has to be read from the same board the instrument judged.

**The rule.** The verdict is the line after the answers are applied - `ANSWERED` where the cell answers, `AFTER` always, and the board
`_check_expect` sees is 5460's. A cell that reports an outcome from `IMMEDIATE` is reporting the state before the thing under test
happened, and its red does not count until it is re-read from the later line.

**Check.** For any cell whose verdict you read, quote the line you read and the line `_check_expect` saw. If they differ, the reading
was early and the cell is UNMEASURED, not red.

### 92. A control that does not fail is a control on the wrong axis, not a verdict on the fix

**Looks like.** The corpus lane built a control by removing `answer_all` from a flute cell and expecting the summon to stop. It stayed
GREEN: with a single dragon in hand the engine resolves the effect without opening a dialog, so there was no prompt to lose. The
control was false whether or not the thing it was testing happened - decoration, with the axis this time being "did the prompt appear"
rather than "did the effect fire". Swapping in Lord of D. off the field produced a control that does fail, and the cell became
meaningful. Population: one control, in the corpus lane, reported to this register and not re-measured here; `joey_flute4.json` and
`joey_flute6.json` are the flute cells in this tree that carry `answer_all`.

**Why it matters.** A green control reads as "the guard is in place". A control that cannot fail removes the only evidence that the
cell measures anything, and the question it seems to answer - "is the fix wrong?" - is the wrong question, because the fix was never
tested. Fixing the driver to satisfy a control that cannot fail would damage the driver to satisfy a decoration.

**The rule.** A control must be shown to fail on the buggy side before its green means anything. When a control does not fail, the
question is not "is the fix wrong" but "is the control on the right axis".

**Entry 85 is the sibling.** 85 says a control's claim must be false only in the world where the effect did not happen; this says the
axis the control is aimed along has to be one the buggy build can actually cross. A control needs both: aimed at the act, and a
demonstrated failure on the build without the fix.

**Check.** Run the control against the build without the fix - or with the key it depends on removed - and show its claim false. A
control never seen to fail is unverified, whatever its colour.

### 93. A run that executes nothing reports success, because the exit code never counts the cells that did not run

**Looks like.** A worktree from `git worktree add` has no `game/.godot` - it is not tracked, `git ls-files` finds nothing under
it - and without that directory there is no global class cache, so the autoloads do not compile: measured in a fresh worktree at
HEAD, `assets.gd:1100 Could not find type "Layout"`, `audio.gd:282 NativeClock`, `launcher_settings.gd:116 NetLatencyTrace`. The
harness scene never reaches a cell and the log carries no CELL line at all: not a red, not a skipped cell, nothing. The corpus lane
saw exit code 0 on this shape; measured here the same shape ended in rc=124 after 100 s with 60,301 lines of parse errors and zero
CELL and zero TRAILER lines. The exit code varies with the environment - the absence does not.

**What the runner does today.** `_not_run` is built at 2357-2360 and printed in the CHUNK line at 2364 with the names, and nothing
charges it: the exit code at 2530 is assembled from failures, unasserted cells, broken controls and strict prompt cells only. A
trailer reached with zero executed cells is already fail-closed (2532-2535: `_all_record_only` requires `ran > 0`, so nothing
judged and not all-record exits 1). The two holes are the partial case - 3 of 40 cells executed, 37 named in `not_run`, and the
exit decided by the 3 - and the case where no trailer prints at all.

**Why it matters.** "No cells ran" is indistinguishable from "nothing failed" in a log a lane reads by its tail, and this green is
silent by construction: there is no line to be suspicious of. A lane that trusts rc=0 here files "no regressions" over a run that
measured nothing, and the corpus, the driver and the register all move on a number that was never taken.

**The rule.** A run reports a result only when the number of CELL lines equals the number of declared cells, and it says so
explicitly when they differ. That is a count assertion on the runner, not on any card, and it catches every variant of this: wrong
worktree, missing import, a driver that dies before the first cell, a scene that never loads. A log with no TRAILER line is
UNMEASURED whatever its exit code.

**Fix, and the runs that prove it.** Branch `fix-not-run-charged`, commit `3ffe568`, driver md5
`3995edea347081acd18ceefb660695c9`, tree `805d3ebb17b61a67d2f9eaada91b08159ce9fae7`. The charge is
`declared - executed - filter_skipped`: the `--only` skip site records the names it skipped, `missing` is `not_run` minus
those, `== CELLS NOT EXECUTED declared= executed= filter_skipped= missing=` prints on every run with the zeros included,
and `missing` is charged after every other exit rule so no override can zero it back out. Three runs certify it, on a
two-cell fixture built for this (one record-only `hold` cell, one cell declaring card 999999 so the pre-flight rejects it):
the full run gives `declared=2 executed=1 filter_skipped=0 missing=0` and the same exit 1 as before, so the pre-flight
reject is not charged twice; `--only="ntr hold A"` gives `filter_skipped=1 missing=0` and exit 0, so a filtered run stays
green; and the pair that proves the charge fires is the injected break below.

**The pair.** With a `break` injected after the first cell - a scratch copy of the fixed file, restored afterwards, md5
back to `3995edea` - the fixed driver prints `missing=1 ["ntr bogus field B"]`, `== EXIT NONZERO FROM CELLS NOT EXECUTED:
missing=1 of declared=2`, exit 1. The same run on the unfixed driver exits 0, because the exit code at 2530 never read
`_not_run`. One run green on the old driver and red on the new one, for the same fixture, is what makes this a check
rather than a print.

**Entry 38 is the workaround, this is the guard.** 38 says an unimported worktree boots a dead autoload and every
`class_name` reference fails, and it gives the bootstrap (`bootstrap_class_cache.sh`, or `run_scenarios.sh`) that fixes
it. 93 is the guard for the run where nobody used it, and for every other way a run can lose cells: the workaround is
advice, the count is a check.

**Check.** `grep -c '^== CELL' log` against the fixture's declared cell count, `grep -c '^== TRAILER' log` (1 expected),
and `== CELLS NOT EXECUTED` for `missing=` - which must be 0 on the fixed driver. Any run where those disagree with the
declaration is UNMEASURED - never green, and not red either, because nothing was tested.

### 94. A driver step file is evidence about the build it was written for and nothing else

**Looks like.** A step file written against `.113`'s screens does not reach a duel on build-100: the same click coordinates do not
land the same way, the route never gets a live duel, every eval read hits a nil screen - `Invalid access to property or key
'_screen_host' on a base object of type 'Nil'` - and the run times out. Nothing about the card under test is in that result.
Measured twice in the corpus lane; not re-measured here.

**The symbol is real on this build, which is why the failure is a nil read and not a parse error.** `Game._screen_host` is read
behind `is_instance_valid` at `core/mobile_pointer.gd:120`, `scenes/duel/normal_duel.gd:954` and `autoload/debug.gd:383`. The read
fails because the screen host was never created on that route, not because the name is wrong - so the error says "the route did not
arrive", and it says nothing about the card.

**The rule.** A step file is evidence about the build it was written for and nothing else. Before a cell written on one build is
used to judge another, the route has to be re-proven on the target build and the step file re-anchored, and the report has to name
the build the route was proven on. "The cell ran" without that is the same class as entry 93: it looks like a result and it is not
one.

**The guard, paired with 93.** Refuse to report when the CELL lines do not match the declared cells, and refuse to report when the
route did not reach a live duel. Both are assertions on the runner - one about a count, one about a route - and neither is a claim
about a card.

**Check.** Name the driver md5 the step file was written against and the one it ran on. When they differ, show the route line that
reached the duel - the `mode: game=... class=...` line with the object the cell runs on, and the `before:` board - before any
verdict from that cell is read. A cell with no route line and no board has not reached a duel, whatever the step file did.

### 95. A commit that parses nothing still reports success, so "landed" without "loads" is not a claim about the product

**Looks like.** The ship lane's strip commit removed the second `print` from `run_grave_wait` in `custom_duel_ops.gd`, and that
print was the entire body of the `else` under `if n < 240`. The file stopped parsing - `Expected indented block after else block`
at line 256 - and everything downstream failed to load with it: `DuelBase`, `DuelDecl`, `DuelPrims`, the whole `DuelPort` chain,
`DuelCmds`, `Duel`. The build was unloadable from `753b713d` until `54d010bb`, every commit in between reported success, and the
lane had reported the strip as proven when nothing had loaded it. It surfaced only because a render printed a wall of `Could not
resolve class` instead of drawing. Population: one strip commit, in the ship lane, reported to this register and not re-measured
here.

**Measured here, on this register's own fix branch.** The first attempt at the entry-93 fix declared a local named `_missing` that
the census-mismatch block already declares in the same scope. `duel_harness.gd` stopped parsing - `Parse Error: There is already a
variable named "_missing" declared in this scope` at 2442 - the commit was already made and the tree looked committed, and every
run after it burned its full timeout with zero CELL lines and no trailer. It was caught by running the driver, not by reading the
diff, which is the point: a diff that reads clean and a file that does not parse look the same in a commit message.

**Why it belongs here and not in a lane's notes.** This is the class of entry 93 and of the CELL-count guard: a run reports success
while the thing it claims to have exercised was never loaded. The difference is where the failure sits - in the artifact rather than
in the harness - and it is worse, because every lane downstream inherits it and each one reports its own success over a build that
cannot start.

**The two rules.**

1. Any commit touching a `.gd` file is parse-checked before it is called landed, and the report says it was.
2. A render or a route that prints `Could not resolve class` is a load failure, not a cosmetic message, and it must fail the run
   rather than sit in a log nobody reads.

**Check.** For any commit that touches a `.gd` file, show the run that loaded it: a run that reached a CELL line with no `Parse
Error` and no `Could not resolve class` in its log. A commit with only a diff and a tree hash has shown that it landed, and nothing
about whether it loads.

### 96. `--storage` does not reliably isolate the duel, so a board assertion can be a green about the wrong board

**The reproduction.** Seven `--storage` paths, one lane. `--storage=/tmp/st_X`, a directory left over from earlier runs and not
deleted: opened at LP 6300 with a face-down card in its S/T zone. `--storage=/tmp/st_S`, deleted immediately before the run: opened
at LP 6100 with Mystical Elf already on the field. Five further paths - `/tmp/st_R`, `st_Z`, `st_T`, `st_W`, `st_Q`, each deleted
immediately before its run - all opened fresh at 8000/8000 with empty monster zones. A leftover directory explains the first case
and does not explain the second, and the lane did not isolate it. Its own wording: **`--storage` does not reliably isolate the duel;
most runs are fresh; at least one freshly created path resumed a previous board; cause unknown.** Population: two anomalous paths
of seven, in the fusion lane, reported to this register and not re-measured here. Cause unknown.

**What the flag does, checked on `96f7877d`.** `--storage` is read by the engine autoload, not by any harness: `autoload/paths.gd:20`
sets `storage_dir = cmdline_value("storage")`, and when it is empty it falls back to `user://` on Android or `_base_dir()` +
`PoC Data` (21-23), then makes the `temp` directory inside it (26-27). So the flag redirects the save directory, and a resumed board
means the engine found a save there. The duel harness does not read `--storage` at all - it is not in `ARG_VALUE_NAMES` (268), so a
`--storage=` passed to the harness prints "unknown flag ... a flag nobody reads measures nothing" at 310 - and that line is about the
harness's own table, not about the engine: the autoload reads the process command line directly, so the directory is still redirected.
The UI driver documents the flag in its usage line and the autoload is what consumes it, which is why "the step file was given fresh
storage" says nothing about which directory the engine actually wrote.

**The one plausible route, and it is a parsing route rather than a harness one.** `cmdline_value` (`autoload/paths.gd:174-179`) walks
`OS.get_cmdline_user_args()` looking for the literal prefix `--storage=`. Anything that is not that exact shape returns "" and the
engine falls back to the default `_base_dir()` + `PoC Data` (21-23), where an earlier run's save can still be sitting. So the space
form `--storage /tmp/st_S` - or any argument the process did not receive with the `=` - leaves the engine on the default directory
while the lane deletes a directory the engine never used, and the run opens on whatever the default directory holds. That is the
route the second case is consistent with; it is a route, not the cause, and it is unisolated. The harness documents the same parser
shape for its own flags at 301 (the space form drops the value and the run uses the default), so a runner written against the harness
can pass a space form to a flag the autoload reads.

**Why it matters.** A board assertion is only meaningful against the board it thinks it started from. Against a resumed duel a green
is a pass about a previous board, and the run reports success - the same class as 93 (cells that never ran) and 95 (a commit that
never loaded): the run reports success about something it did not set up. The difference is that here the thing not set up is the
board the claim is made against, which is the one input every board-dependent cell depends on.

**The rule.** Every step file opens with the freshness assertion - both players at 8000/8000 with empty monster zones - before any
board-dependent claim. A cell whose first read is anything else is UNMEASURED for every claim it makes about the board, whatever its
verdict says, because the board it read is not the board it declared.

**Check.** The first eval in the step file asserts `lp=8000` on both sides and empty monster zones, and that eval's result is in the
log before the first card claim. A step file whose first read is a card, a zone or an LP total is not asserting freshness, and every
board claim after it inherits that.


### 97. A path that never resolved reads exactly like an absence, so a file-existence check that does not prove the path is green forever

**Looks like.** A lane checked whether a shipped input fix was on a remote branch with `git show origin/build-100:game/tests/...`. It
printed `fatal: path 'game/tests/...' does not exist in 'origin/build-100'`, the summary read that as "the change is not there", and
the lane concluded the fix was on no branch at all - one step from reporting it to the user as stranded work. The change was fine;
the path was wrong. This repository's root carries the game tree under a `Yu-Gi-Oh-Power-of-Chaos-Remake-main/` prefix, alongside
`app/`, `docs/`, `src/` and the rest. Measured here on `origin/record-only-harness`: `git ls-tree --name-only` lists
`Yu-Gi-Oh-Power-of-Chaos-Remake-main` at the root, `git show origin/record-only-harness:game/tests/duel_harness/duel_harness.gd`
gives exactly that fatal at rc=128, and the prefixed path prints the file.

**Why it matters.** One message, `path ... does not exist`, stands for two different facts: the change is absent, or the path never
resolved. Read the second as the first and the check is green - or in this case red - for a reason that has nothing to do with what
it was asked. This is the disease of entry 92 in a different coat: a control that cannot fail, because it never reached the thing it
was controlling for. A grep that returns nothing is not evidence of absence until the path is proven to resolve.

**The rule.** Prove the path resolves before reading an empty result as absence. For a ref: `git ls-tree --name-only <ref> | head`
shows the root, then `git cat-file -e <ref>:<path>` proves the path. Only after that does "no output" mean "not there".

**Check.** The check carries its own resolution proof in the log: the root listing, then a `cat-file -e` on the exact path, then the
grep. An empty grep with no resolution proof above it is UNMEASURED, exactly as a run with no TRAILER is.

## Handoff: read this first if you have none of the day's context (2026-12-07)

This section exists so the register carries its own state. It is written for a reader who has none of today's conversation: what
this document is, how to read one entry, which instrument the numbers came from, which branch is which, and what is still open.

**What this register is.** The trap register below is a list of ways this harness has returned a false result - a green that was not a
pass, a red that blamed nothing, a run that measured something other than what it claimed. It is not a test list and not a todo list.
Each entry is written as *Looks like / Why it matters / The rule / Check*, so it can be read as a defect and used as a guard.

**The three states, because most of the traps in here come from confusing them.** A cell is **GREEN** when a claim was checked and
passed, **RED** when a claim was checked and failed, and **UNMEASURED** when neither happened: no `== TRAILER`, no `== CELL` line, a
cell that never ran, a path that never resolved. UNMEASURED is never red and never green. The standing rule for the whole document
is the one at the top of the register: a run with no guard and no trailer is UNMEASURED, never red - and, added today, the entry
that adds a check says which run proves the check fires, because a check with no proof it can fail is the disease itself.

**How to read a number in here.** Every count names its population and the driver md5 it was measured on; a number without either is
not a number this document will quote. The corpus-wide counts live in *What the corpus says: the live count behind each entry*, and
the per-key table in *Key sweep*. Quote from those tables rather than from a summary of them, including a summary of this section.

**Which branch is which, because the two are diverged and easy to confuse.** `record-only-harness` is this register. Its driver is
`96f7877d713ad696f544bbff26188d8f`, and that driver **does not carry the entry-93 charge**: a harness run from this branch prints
`not_run` and charges nothing. `fix-not-run-charged` is the fix: one commit, `3ffe568`, driver md5
`3995edea347081acd18ceefb660695c9`, tree `805d3ebb17b61a67d2f9eaada91b08159ce9fae7`, **not merged here**. The instrument these
entries describe and the instrument that would guard the count are therefore not the same file. A patch cut against `96f7877d`
expects `96f7877d`: the ship lane hit exactly that when it applied the fix to a tree that had moved, which is why the patch travels
with its base named rather than as a diff in prose.

**Lane discipline on remote branches, and why the bug hides from the person most likely to look for it.** Three lanes checked the
same remote branch within eight seconds and read three different tips (`d3a2781c`, `6a3debc7`, `a6a2a07`). The cause is proven for
at least one: `git fetch origin <branch>` updates `FETCH_HEAD` and leaves `refs/remotes/origin/<branch>` untouched, so every later
inspection of `origin/<branch>` reads an old tree. A lane that pushes never sees this, because `git push` updates the tracking ref as
a side effect; a lane that only ever fetches sees nothing else. The lane that got it wrong was fetch-only. Rule: a claim about a
remote branch is settled by `git ls-remote origin refs/heads/<branch>`, never by a remote-tracking ref you have not just fetched with
an explicit refspec (`git fetch origin <branch>:refs/remotes/origin/<branch>`). The remote itself is settled: every lane that
answered reports `https://github.com/secondaryschool2271976-hash/yogiu7.git`, so this was three separate stale reads rather than one
shared wrong remote.

**One control trap that is not numbered, recorded as prose.** A control must declare only the answers it will actually consume. The
designation lane's first control for 601 Penguin Soldier kept the cell's three answers `[1,0,0]`, but in the control the mask is
never clicked, so the third prompt never opens and the third answer goes unused. That raises a PUMP GAP (`duel_harness.gd:2510`),
the trailer read `failed=1 guards=1` with rc=1, and the control still printed `CONTROL OK` (`2241`, against `CONTROL BROKEN` at
`2238`). So a lane reading rc called a correct control broken, and a lane reading the pass line called a broken one fine: the pass
line and the exit code disagreed about which had happened. With `[1,0]` the trailer is clean. The shape generalises: a control's own
instrumentation can fail in a way that is indistinguishable from the thing it is controlling for, which is entry 92's family from the
other side. It is prose rather than an entry because it arrived after this document was closed; give it a number when it is next
measured, not before.

**Approved and not yet built.** A pre-flight-rejected cell is to become its own named exit reason on the driver line that carries the
entry-93 charge - still nonzero, named as a triage aid rather than a softening, so a reader can tell "this cell was rejected before
it ran" from "the card failed" without reading the counter it arrived in. It is deliberately not folded into `fix-not-run-charged`:
that patch is waiting on the ship lane, and a second unrun hunk in it would make the landing harder to read. Build it as a second
patch with its own runs, after the first lands.

**Entries whose evidence comes from another lane and was not re-measured here.** 92 (the corpus lane's flute control and its
re-aimed replacement), 94 (the corpus lane's step file across two builds), 95's ship-lane strip commit `753b713d`..`54d010bb`, and
96's seven `--storage` paths. Each says so in its own text. 95's measured half - the parse error on this register's own fix branch -
was measured here.

**Unverified, and stated as such.** The claim that an empty-execution run exits 0 came from another lane. Measured here, on a fresh
worktree without `game/.godot`, the same shape ended rc=124 with 60,301 lines of parse errors, zero CELL lines and zero TRAILER
lines. The exit code is environment-dependent; the absence of CELL and TRAILER lines is not, which is why entry 93's rule is the
count rather than the exit code.

**Open questions this register does not answer.**
- Entry 96's cause. The one plausible route, checked on this build: `cmdline_value` (`autoload/paths.gd:174-179`) walks
  `OS.get_cmdline_user_args()` for the literal prefix `--storage=`, so any other shape - the space form, a mistyped prefix - returns
  `""` and the engine falls back to `_base_dir()` + `PoC Data` (21-23), where an earlier run's save can still be. A lane can delete
  `/tmp/st_S` while the engine reads and writes the default directory. A route, not the cause; unisolated.
- Whether a pre-flight reject should stay a failure event or become the named exit reason described above. That is the approved
  change, and the decision is made; what is missing is the patch and its runs.

**Numbering, recorded rather than tidied.** The entries run 1-97 with **66 missing**: 65 is followed directly by 67, checked by
listing every `### N.` heading in this file. Nothing was renumbered to close it, on the same reasoning that kept 79-81 where they
were. The gap is here so the count is never read as a promise that every number in range is an entry.

**Where the register stands.** 96 headings numbered 1-97, driver `96f7877d713ad696f544bbff26188d8f`, branch `record-only-harness`.
The ten-file serial certification exists for both `f5550ad3` and `96f7877d`, with the six controls that moved GREEN->RECORD named
in entry 60; `des_cov_a` is certified on the tip as three click cells plus three controls, never six green cells; `flip_y1` is
identical across three runs at 600 frames. Entries 79-97 each carry their population and their md5.
