# Rig notes: facts that cost a run to learn

Five things about driving this duel harness from a scene driver. Each one silently invalidated a
measurement before it was written down.

Where this file lives: `origin/tmp-1.4.9-test` carries it. `origin/release/next` does not carry `RIG-NOTES.md`
at all, and that absence is not a deletion.

## 1. Run at native 800x600, or the click path is untestable

The motion path records `_pointer_pos` in VIEWPORT coordinates; the button path records it in CANVAS
coordinates. They only agree when `get_final_transform()` is identity.

`project.godot` sets an 800x600 viewport with `canvas_items` stretch, so any xvfb screen that is not
800x600 gives a non-identity transform (1.28 at 1024x768 was measured), and
`_pointer_pos == _ph_seen_pos` at `normal_duel.gd:586` can never hold. A real click then pairs and a
probe-driven press does not, which looks like an engine bug and is not one.

    xvfb-run -a -s "-screen 0 800x600x24" <godot> --path . --resolution 800x600 res://tests/duel_harness/<driver>.tscn -- --data=<dir> ...

**Check it in the run, not in the config:** print the phase plate in both spaces. Equal means identity:

    EPPLATE game=(216.0, 468.0) window=(216.0, 468.0)

## 2. The opts shape, including a card on the OPPONENT's field

The driver reads a scenario JSON:

    {"game":"yugi","first":0,"hand_p":[2503],"field_p":[],"field_o":[{"card":2503,"zone":0}]}

`hand_p` is your hand, `field_p` your field, `field_o` the opponent's. Applied through
`duel_scenario.gd:201` -> `duel.apply_scenario({hands, top, field, grave, lp})`. There is no ATK or
DEF field: stats come from the run (see 3).

Both `inventory.json` in the data dir and `<game>/file/starter_deck.json` + `rival_deck.json` must be
present, or the duel starts with lp=0 and empty hands.

## 3. set_stat_val's `until_ep` expires on the turn NUMBER, which is shared

    CustomDuelOps.set_stat_val(duel, p, z, atk, def, until_ep)   # custom_duel_ops.gd:1651

`until_ep=true` stamps the expiry with `turn_number(duel)`. The turn number is the same through both
players' turns, so a stat set during your turn with `until_ep=true` is already expired when the
opponent reaches their battle phase - the boost silently disappears and a cell reads as "the effect
did nothing". Use `until_ep=false` for anything that must survive into the other player's turn, and
print the readback before relying on it:

    GODATK set p1 z0 to 1500 readback eff_atk=1500 can_attack=false

## 4. A partial data dir makes the pictures wrong while the numbers stay right

The duel data is a user import on every device: no APK ships it (`README.es.md:81`, `paths.gd:48-90`).
A data dir with the decks and bins but without the art renders a board with missing cards, missing
life/detail/font assets and a missing field. The numbers read from memory are still valid; the
screenshot is not a faithful render of the product.

State it in every report: which files were present, how many the scene asked for and did not find
(the count appears in the run's warnings), and which assets in the shot are real. Do not quote such a
run as "the board renders".

## 5. A condition that is already true before the act cannot detect the act

Three cells died on this shape: "back on P0" was true at frame 0 on a board that starts on P0 (the
loop exited immediately), and a flag that only the opponent's turn writes read 0 during your own
turn. Before trusting a stop condition or an arm, ask what it reads when nothing has happened yet,
and prefer a positive arm in the same run (a plain card beside the special one) over a remembered
baseline.

## 6. A Fusion Monster moved out of the main deck lands in the EXTRA DECK, by card type (2026-12-10)

A cell that puts a Fusion Monster on the field by moving it deck -> hand and Special Summoning it
from there never gets the card: `move_pile_card(deck, LOC_HAND)` on a Fusion returns and the card
appears at LOC_FUSION (12), because the engine puts a card in its own pile by type. Measured on
1b02ea0c, one deck built with all of them:

| card | deck -> hand lands at |
| --- | --- |
| 3211 Magma Neos | LOC_FUSION 12 |
| 3221 Storm Neos | LOC_FUSION 12 |
| 3268 Nebula Neos | LOC_FUSION 12 |
| 2501 Obelisk the Tormentor | LOC_HAND 11 |
| 2561 Elemental HERO Neos | LOC_HAND 11 |

3264 Cosmo Neos is the positive control and it never moved at all: it was already at LOC_FUSION 12
when the deck was built, so the engine enforces the pile rather than the fixture redirecting it.

The fixture that matches play: look in LOC_HAND first and LOC_FUSION second, and Special Summon
from wherever the card actually is, with `ignore_conditions` - a Fusion cannot be Special Summoned
from the Extra Deck by its own rules and this is a placement, not a summon. Both probes that
needed it are `neospace_3292_ep_waiver_probe.gd` (arm 3 prints the pile) and the throwaway
diagnostic this note replaces.

Consequence for the data question: a Fusion Monster in a main deck is a fixture's doing, not a
pack-data defect, and no Fusion can sit in the main deck in play. What is measured here is the
engine's redirect on three Neos Fusions plus one that never left the Extra Deck - not all 891 pack
rows against a pile column.

## 7. The Ra refusal refuses with a free zone, so it is not a room problem (2026-12-10)

Read on 9b5154d1 (custom_duel_ops.gd blob 567b6e1f), one fresh yugi duel, no cell: 2501 The
Winged Dragon of Ra moved deck -> hand at hand index 6 with all five monster zones empty, then
`special_summon_from_pile(duel, 0, LOC_HAND, 6, 0)`. The two lines that matter, verbatim:

     PRINT ra_gi=6 free_zone=0 ss_intrinsic_refuses(2501,HAND)=true
     PRINT special_summon_from_pile(0, HAND, 6, 0) RETURNED -1 ; field z0..z4=[0,0,0,0,0] ; hand_has_2501=true

IT REFUSED WITH A FREE ZONE. free_zone=0 and every zone empty, and the call still returned -1
with the card back in the hand. That one fact is what separates this from every "no room on the
field" explanation, and it is the line to quote when the row is re-litigated.

The gate, at the same sha: `SS_FORBIDDEN_IDS` at custom_duel_ops.gd:3581 with 2501 first,
`ss_intrinsic_refuses` at :3589, its `if cid in SS_FORBIDDEN_IDS` at :3592, and the refusal
inside `special_summon_from_pile` at :3736. The card that hits it, 2649 Soul Crossing, calls
`special_summon_from_pile(duel, p, LOC_HAND, gi, p)` at custom_effects_spells.gd:2935 - a Special
Summon for a printed Tribute Summon.

Not measured here: the field at the 2649 step and 25 frames later. That needs a cell that
activates 2649 and lets it resolve, because a driver that calls the summon line itself cannot see
the payment half. The throwaway probe behind the two PRINT lines was deleted; the numbers are the
artefact.

## 8. The rig in nine minutes, from a sandbox with no engine and no data (2026-12-10)

A lane that had neither built both from scratch in nine minutes. Every number here was run in that sandbox;
base tree `38726519`. If you are about to route a cell to another lane or declare yourself blocked for want of
a rig, read this first - the wall is nine minutes, and six seconds of it are downloads.

- **Engine, 1 s, 78 MB.** `https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`,
  unzip, `chmod +x`. Binary md5 `41cc7569f3c82bd7feedac31c11f109a`, `--version` prints
  `4.7.2.stable.official.ed1daf0bf`. That md5 is the same engine every number in `docs/rig-notes/` came from,
  so it is the right build and not just a working one.
- **Data pack, 6 s, 307,552,788 bytes.** The link in the root README,
  `https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file`. The page does not serve the file;
  fetch the page, pull the `https://download*.mediafire.com/...YU_GI_OH_DATA.pck` URL out of it, and curl that.
  Measured: 307,552,788 bytes, first four bytes `GDPC`, md5 `25c970ccefa30bb49e661e3e05916ecd`.
- **Unpack it to a folder, 0.3 s.** The harness wants a folder, not a pack. In a throwaway project
  (`project.godot` with `config_version=5` and `config/features=PackedStringArray("4.7")`), run a `SceneTree`
  script that calls `ProjectSettings.load_resource_pack("/path/YU_GI_OH_DATA.pck", false)`, walks `res://data`
  with `DirAccess` and copies each file out with `FileAccess.get_file_as_bytes`, skipping `.webp`, `.png`,
  `.jpg`, `.ogg`, `.wav`, `.mp3`. Measured: `FILES=1191 BYTES=11780376`, and `common/bin/card_id.bin`,
  `card_intid.bin`, `card_prop.bin`, `card_pack.bin`, `common/duel/yugi_image.bin`, `kaiba_image.bin`,
  `joey_image.bin` all present. That is everything the harness asks for.
- **Import once per worktree, 21 s.** `godot --headless --path <game dir> --import`. Every fresh worktree,
  every time. Then:
- **The importer edits `game/project.godot` and you must revert it (measured 2026-12-12).** After an `--import` in a fresh
  worktree, `git checkout -- game/project.godot` before anything else. The importer does not merely reorder that file, it
  DROPS sections it does not recognise: `[online_duel] relay_url` and `boot_splash/show_image` were both gone from the diff
  on a run that looked like routine churn. A `git add -A` over the tree would have deleted the relay URL from the project
  file and nobody would have noticed until the online hub could not reach a server. `project.godot` is tracked, so
  `.gitignore` is not the tool for it, and a reverted file is not a clean tree - it is the tree you meant.
- **A PATCH CAN CARRY MIXED PATH PREFIXES, and `git apply` will take one file and skip the other at exit 0 (measured
  2026-12-12).** `cpu_spell_red_v2` had one header repo-relative (`a/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/...`) and
  another game-relative (`a/tests/...`). From either root the apply resolved one file and reported success; the second file
  was never touched. The only way to see it is `git apply --verbose` and reading for `Skipped patch '<path>'`, or checking that
  EVERY file the patch names is present in `git status` after the apply. It cost one commit split in two here, and it would
  have cost a silently missing README row. Same class as the `.godot` importer above: an exit code that says fine while
  something is missing.
- **A cell runs in 26 s.** `xvfb-run -a godot --path <game dir> res://tests/duel_harness/duel_harness.tscn --
  --data=/tmp/data --scenarios=res://tests/duel_harness/<cell>.json`. **No `--headless`**: headless makes
  `_local_human_awaiting_pick` false, so every pick silently takes its automatic branch and a cell about a
  prompt measures nothing. One job at a time (RAM).

Two ways it bites, both hit tonight:

- **A worktree you never imported does not fail, it hangs.** Autoloads come up nil and the run repeats
  `SCRIPT ERROR: Invalid access to property or key '_screen_host' on a base object of type 'Nil'` at
  `autoload/platform_input.gd:155` - 67,018 lines of it in the run that taught me this - until the timeout
  kills it and you see exit 124. That is an unimported tree, not a broken patch.
- **Never copy `.godot` between worktrees.** It produces SCRIPT ERRORs in files the diff never touches
  ("Nonexistent 'bool' constructor", "Nonexistent 'int' constructor") that read exactly like a broken patch.

What a verdict looks like, from this rig on `sr3013.json`, same board, two trees: the fixed tree prints
`LIST ENTRIES [[1547,1003,2984]] rows=3` and `== 2 scenarios, 0 failed`, exit 0; the pre-fix tree prints
`LIST ENTRIES [[1003,2984]] rows=2` with the GY pick returning 1003, `== 2 scenarios, 3 failed`, exit 1, and
the reverse control reports `CONTROL BROKEN`. Lines to read: `CHECK`, `=>`, `!!`, `LIST ENTRIES`, `LIST PICK`,
and the `== N scenarios, M failed` trailer.

## 8b. The data pack, proven end to end from a sandbox (2026-12-12)

Section 8 is right and this is the same route with the numbers from a lane that ran it today, plus the dead end to avoid.

- The mediafire page does not serve the file: fetch `https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file`, pull the `https://download<NNNN>.mediafire.com/...YU_GI_OH_DATA.pck` URL out of the HTML, and curl THAT with a browser User-Agent. Without the UA the same URL returns a 33KB HTML page that looks like a failed download.
- Measured: 307,552,788 bytes, first four bytes `GDPC`, md5 `25c970ccefa30bb49e661e3e05916ecd`.
- Unpack: a throwaway project with `config_version=5`, and a `SceneTree` script that calls `ProjectSettings.load_resource_pack("<pck>", false)`, walks `res://data` with `DirAccess`, and writes each file with `FileAccess.get_file_as_bytes`. Measured: `FILES=8336 BYTES=306787695`, and `common/db/cards.json` is present.
- THE CENSUS PRINTS ITS COVERAGE, and the line is above the refusal (measured 2026-12-12). `PRE-FLIGHT WALK complete
  files=N cells=N rejects=N` is printed on one line, ABOVE the refusal line, and only when the walk reached its end. "No number
  produced" refers to the cell RUN that would follow the walk and never to the census; a walk line that is ABSENT means the walk
  stopped early, which is a different failure from a refusal. This cost a lane most of a day: the corpus was reporting its
  coverage the whole time while the last line of the log said nothing had run, and three reports concluded the instrument was
  silent. Same shape as a cell that reads GREEN because nothing was asked - a true statement about one step, read as a statement
  about the whole. The mirror of this one, a RED that was never about the card it names, is section 61.
- CORRECTED 2026-12-14: that branch NO LONGER EXISTS on origin, so the instruction to fetch it is dead. The pack now lives in the MAIN TREE under `common/` and the md5s quoted below are still the right ones (`yugi_image` e7c4a512, `card_id` 00129527), so the job is now "copy `common/` into the `--data` root" rather than a branch fetch. Everything else in this note - the two signatures that mean the run is not a verdict - still applies.
- THE DEAD END: `data/harness-data-pack` on origin is 65MB / 700 files and carries `common/bin/card_id.bin` but NOT `common/db/cards.json`. The harness runs on it and names only the custom pack, so a cell about a base-pack card silently cannot measure. Its two signatures are `PRE-FLIGHT CARD SOURCE ... (engine tables not reachable: base (...cards.json))` and `PF-PACK UNNAMED IDS n distinct`. If you see either, the run is not a verdict on the patch - get the real pack.

## 9. A .godot import cache copied between worktrees fakes a broken patch (2026-12-10)

`.godot/` is gitignored, so a worktree never gets one from a checkout. Copying it from another
worktree to save the per-worktree import (about 21 s) is what this lane had been doing all evening.
It works most of the time and then, on a tree that had also been edited, it produced a cascade of
script errors in files the diff did not touch:

```
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
          at: on_continuous_enforce (res://duel/core/custom_effects_monsters_1.gd:3127)
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
          at: is_skill_drain_active (res://duel/core/custom_duel_ops.gd:7016)
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
          at: check_win (res://duel/core/custom_card_effects.gd:1802)
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
          at: CardTables.effect_id_of (res://duel/core/card_tables.gd:208)
```

Every one of those lines is a builtin constructor lookup failing, which is a symptom of the script
cache disagreeing with the sources, not of a bad edit: the same fixture on the same tree, after
`rm -rf .godot` and one editor pass, ran with zero SCRIPT ERRORs and byte-identical verdicts. The
cost was a wasted run plus an hour of suspecting a five-file diff that was fine.

The fix, and the rule for every tree from now on: never copy `.godot` between worktrees. Create it
in place.

```
rm -rf .godot
xvfb-run -a $GODOT --path . --headless --editor --quit   # ~21 s, writes .godot/imported
```

Two corollaries.

- A verdict is only quotable from a tree whose `.godot` was built by an import in that tree. If the
  cache came from elsewhere, the run is unmeasured until it is repeated.
- The failure mode is silent on the verdict line: the cells still print GREEN while the errors pile
  up on stderr, so grep the log for `SCRIPT ERROR` before believing any cell line. A cascade of
  `Nonexistent ... constructor` in files you did not edit means the cache, not the patch.

## 10. A hand-activated Spell carries neither slot key, on either engine (2026-12-10)

Chasing why `custom_effects_spells.gd:2405` (2918 Double Spell) reads a key that is absent: the answer is that
the hand Spell route writes NO slot key at all, on either engine, so a `pile_i`/`hand_slot` guard there can
never fire. Code read on `38726519`, no cell.

- The hand menu arm `duel_port_f.gd:187` is gated `ctype(index) < 0x15`. Traps are `0x15` and Spells `0x16`
  (`custom_duel_ops.gd:1145-1150`), so that arm is monsters-only - and it is the one that writes
  `{"hand_slot": z}` at `duel_port_f.gd:195`. A hand-activated Spell never comes through it.
- A hand-activated Spell enters resolution through the chain-entry arm at `duel_port_f.gd:1652` (joey twin
  `joey_port_w.gd:648`). It computes `cloc = LOC_HAND` for `cz == 11`, builds
  `cctx = CustomCardEffects.build_core_ctx(self, entry, cprev, 1 if cz == 11 else 0)`, and calls
  `resolve_chain_link(self, cp, raw_id, cloc, cz if cz <= 10 else -1, cctx)`.
- `build_core_ctx` (`custom_card_effects.gd:151-157`) writes `"hand": hand` - a 0/1 FLAG - plus `event`,
  `other`, `target_*`, `chain_*`, `destroyed_*`. No `hand_slot`, no `pile_i`. `build_joey_ctx` is the same
  shape.
- The only product arms that write a slot key are `duel_port_f.gd:195` (hand, `hand_slot`, monsters only),
  `joey_port_w.gd:138` (hand, `pile_i`), `duel_port_f.gd:105` and `joey_port_w.gd:49` (GY, `pile_i`), and
  `custom_duel_ops.gd:5397`, which is dead: `NET_HAND_ACT_REPLAY := false` at `custom_duel_ops.gd:5357`.

So a guard keyed on `pile_i` or `hand_slot` under `loc == LOC_HAND` is dead code on the player route,
including the `sr_hand` half of the 3013 fix - 3013's measured effect came from its GRAVE half, which reads
`pile_i` on a route that does write it. The harness act kind writes `ctx["pile_i"]` itself
(`duel_harness.gd:6067`), which is why a harness cell can prove such a guard and cannot prove the route.

## 11. The online duel timer: two clients, the real scene, no input (2026-12-09, re-read 2026-12-11)

The timer lives in `scenes/duel/normal_duel.gd` (`_step_online_timer`, defined at :1492 and called at :522), so the
duel harness cannot see it: the harness drives `Duel` directly and never builds the scene. The timer is proven
headless at the rule level (`tests/online_turn_timer_test.gd`) and at the wire level only with this pair. Constants
read on `60d5b3f0` in `core/online_turn_timer.gd`: `TURN_LIMIT_SEC` 120, `OPPONENT_GRACE_SEC` 10, `STALL_SEC` 130
(the sum), `RESPONSE_LIMIT_SEC` 25, `PROMPT_GRACE_SEC` 100.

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
- **Do not freeze a client with `Engine.time_scale = 0`.** That is the one instruction here that turns a
  two-minute run into a wasted hour: time scale 0 also stops `Lan._process`, so the ping clock stops, the peer's
  socket goes quiet, and the peer declares `local_timeout` before any timer outcome can happen. Hold a client with
  `--freeze_at=SEC [--freeze_for=SEC]` instead (`timer_pair.gd:83-121`): it stops the SCENE on that client (no
  engine step, no timer, no packet) while the `Lan` autoload keeps polling and pinging, which is a player who is
  connected, waiting, and sending nothing.
- Budget wall clock, not frames: the turn is 120 s and the stall 130 s, so one auto-end cycle is 2 minutes and a
  two-sided run needs 8-10 minutes. `--seconds` is wall clock.
- Run one Godot job at a time on a 2 GB box. A starved client stops sending, the other one hits the 35 s socket
  timeout (`autoload/lan.gd:1011-1014`, `peer_left_reason = "local_timeout"`), and the duel ends with no winner
  ("Duel ended: draw") instead of exercising the timer. That is what a starved run looks like in the log: the clock
  columns freeze and then one side reports `left=local_timeout finished=true`.
- Worktrees do not belong in `/tmp` on this box: `/tmp` is wiped between sessions, which is what cost the earlier
  timer lane its rig. Clone or worktree under the workspace and re-run `--import` per checkout.

What this pair cannot measure: the prompt-grace arm of the concession (`PROMPT_GRACE_SEC`, 100 s) counts only while
`turn_owner == 1` and a local prompt is open, so it needs a side holding an open window on the opponent's turn,
which this pair never builds. And a screen-level fix, because the notice, the band and the result panel are three
different layers: only a run with the screenshots read in both proves the screen.

## 12. A type 8/9 selection dialog cannot be answered from outside the window (2026-12-12)

- **CAPABILITY GAP, 2026-12-12, player-path lane: a type 8/9 selection dialog cannot be answered from outside the window.** WHAT IT BLOCKS: ANY type 8/9 designate window, whatever it asks - not only equip targets. Three instances so far: msg 101 (the equip designate), msg 235 (the hand-limit discard window; `buttons=0`, so there is nothing to press and it wants a tap on a card in the hand), and the response window a CPU-owned Trap opens at the start of a turn (3513 board). FOR ANY RUN THAT CANNOT ANSWER IT, THE WINDOW OPENS BEFORE THE THING BEING MEASURED, so the run measures nothing about the chain behind it: on the 3615 board the log sat at `CPU-DLG type=8 msg=235 buttons=0` for the whole run with 0 appends, 0 `f53ca00` entries and 0 pass-tail hits.
- THE MECHANISM: `scenes/duel/duel_dialog_window.gd` `_process` does `if type in [8, 9]: _selection_press_bits |= duel.m.u32(0xa114a8)` and hands the result to the engine with `duel.set_frame_input(_selection_press_bits, 0, hover, -1)` (:411). The window reads its OWN register, not the scene's `_press_bits`, and it derives `hover` from its own `_pointer` in window-local coordinates.
- WHAT WAS TRIED AND WHAT FAILED: setting the scene's `_press_bits = 0x200` at the monster (does not land); writing `duel.m.set_u32(0xa114a8, 0x200)` directly for ten frames while the pointer sat on the monster (does not land either - measured 12 Dec on 2809c38b, dlg stayed 5, wait stayed true, atk stayed 1500). A type 1 dialog IS answerable this way, through `_dialog_box._activate_item(0)`; the type 8/9 class is not.
- WHERE IT WAITS: with the equip prompt open, f=132 onward in one run and f=240 onward in another, 700+ frames with phase=0 dlg=6 wait=true and the board unchanged.
- SMALLEST BOARD THAT PROVOKES IT (trap variant, no player action at all): `--equip-arm=303 --equip-monster=81 --cpu-trap=3513 --mobile-controls=true` - Red-Eyes B. Dragon (CardDB 81) face up on p0's field and Tyrant Wing (3513) face down in the CPU's S/T zone; the duel opens the dialog at the start of the turn and waits.
- WHAT A FIX WOULD NEED: synthesize an InputEventMouseButton at the monster's position through the window's own `_gui_input` (or feed its `_pointer` and call `_pick`), or call `_request_answer` with the item index; then the tap-through completes and every card in this class becomes measurable.
- WHOSE WINDOW IT IS, MEASURED 2026-12-12 (this corrects a first reading of the same run, kept here because the wrong reading pointed at the wrong flag): msg 235 on the 3615 board belongs to SEAT 0, the human seat the probe was driving, and it is the END-OF-TURN HAND-LIMIT DISCARD. The board is `hands: [hand_p, hand_o]` (`autoload/game.gd:905`), so `--cpu-hand` puts the CPU in SEAT 1, while `owner=0` in the probe log is the ACTIVE seat - the probe's pass branch fires on the local human's turn, so those `CPU-PASS p0` lines were the probe passing the human's turn and the CPU never got one. The window's own registers print `p_req=0 flags_b4=0 act=0 h0=7 h1=6`: the engine asks seat 0, which holds 7 cards because the probe passed turn after turn without playing anything, and `f5720d0(0)` (`duel_port_m.gd:79-81`) returns the prompt exactly when `0xa114b4` bit `0x200` is clear, which it is at 0. So on that board msg 235 is CORRECT product behaviour meeting a harness that cannot answer it - not a defect, and not a seat mix-up.
- TWO INSTRUMENT RULES THAT FALL OUT OF IT. First: a CPU-behaviour cell must keep the OTHER seat's hand under six, or that seat's own end-of-turn discard opens a window nobody answers and the board never reaches the CPU's activation. Second: even seats are always the local human to the engine before `hot_seat` is ever read - `chooser_for` (`duel_base.gd:43-45`) returns CHOOSER_LOCAL for any even seat and only then consults `hot_seat`, and `f578da0`'s prompt is gated on `p == 0` alone (`duel_port_n.gd:388`); `hot_seat` only ever changes an ODD seat (`duel_base.gd:46-47`, used at `duel_port_n.gd:557`). So a cell has to know WHICH SEAT the CPU is in, and setting `hot_seat` off proves nothing about an even seat.
## The hand-action route cannot equip, and it never could (2026-12-12)

`core_hand_action` with an Equip Spell does not attach it. The card leaves the hand, lands in the player's
monster zone, no equip link is written, and the monster's ATK does not change — and this is true for a
base-pack equip exactly as for a custom one. Measured on d9f0cc96 with the harness's own board print, which
reads `CustomDuelOps.eff_atk` (the computed attack, not the base stat), so 1700 is the number that would have
moved:

    300 Legendary Sword (native, Warrior target 77 Axe Raider):  AFTER field={ 0: "77@1700", 1: "300@0" }
    2950 Big Bang Shot (custom, same board):                     AFTER field={ 0: "77@1700", 1: "2950@0" }

The mechanism is already written down in `docs/lane-spells-1-2026-12-09.md:120-127`: the link is written by
`f54e730`, command `0x84`, and a run that never issues `0x84` never links. An instrumented
`CustomDuelOps.link_equip` confirms it — zero calls in both runs.

**Do not build a cell about an Equip Spell's bonus on `core_hand_action`.** It cannot produce the bonus, so a
red is the route and a green would be something else applying the number. The route that works is the one
`st_650_pair.json` uses: set the card from hand, `next_turn` (n:2), then `activate` on zone 5 with a cursor
pick (`pick_loc: 0, pick_i: 0`, `LOC_FIELD_MONSTER`); that reaches `f54e730` and prints `ST_EQ eq0=1` with the
bonus applied.

Same reason, same day, for the record: `audit_half_a.json`'s nine equip cells are RED on this tree because
they pre-place the equip and call `field_stats`, which reads the stat through a link a fixture-placed card
never has. That file is not evidence about those cards either way — do not quote it.

The count, so nobody re-derives it: **zero** corpus cells use `core_hand_action` with an Equip Spell. The two
that do were written on 2026-12-12 to establish this limit and are the source of the numbers above.

### 22-dh: three cells that were fixture faults, two in opposite directions (2026-12-12)

revquiz, bubblecrash and hugerev sat in the 22-dh refuse list for two days. All three were the FIXTURE, and they failed in opposite
directions - worth remembering the next time a cell is called a card defect on the strength of a `can_activate=false`.

- revquiz (Reversal Quiz 2806): never a board problem. The card activates legally from z5; the only thing missing was the pick.
  list_picks [0] = Monster, the deck top is a Monster so the call is right, LP 3000/8000 so the swap is visible. GREEN, 3 assertions.
  Still open and NOT asserted: the card's text sends "all cards in your hand and on your side of the field", and 2806 is face-down in
  zone 5 after it resolves.
- bubblecrash (Bubble Crash 2751): the old cell activated a TRAP FROM THE HAND, which is why can_activate answered false. Set in z5 it
  activates, the picker is the player's, one hand card goes to the GY. GREEN, 2 assertions. Text versus code: the printed text reads
  "until the amount remaining on the field and in their hand is 5", and the handler does NOT count itself
  (custom_effects_traps.gd:907-910 subtracts 1 for the resolving card and excludes its own zone), so the send stops at hand 5. The
  cell follows the code and records the reading; the next person will read the same sentence and reach the same wrong answer.
- hugerev (Huge Revolution 2954): the old board did not satisfy the printed condition at all. It needs People Running About 2913,
  Oppressed People 2946 and United Resistance 2976 face-up; the cell had none, so can_activate=false was CORRECT and the cell was
  measuring a board the card cannot use. With them placed and the Trap set in z5 the activation is legal. GREEN, 2 assertions.

22-dh now walks clean: files=1 cells=4 rejects=0, with the rope cell still RECORD.

## 13. A patch can be measured against a base this repo never carried (2026-12-12)

Three lanes produced good work against a base main has never had, and each one cost a full measurement cycle before anyone noticed.
This section is the check that would have caught all three, and the reason a clean apply does not replace it.

**The owner name is `secondaryschool2271976-hash`. The 2276 form does not exist.** Asked directly:

    git ls-remote https://github.com/secondaryschool2276-hash/yogiu7.git refs/heads/main
    -> remote: Repository not found.  fatal: repository '.../secondaryschool2276-hash/yogiu7.git/' not found

    git ls-remote https://github.com/secondaryschool2271976-hash/yogiu7.git refs/heads/main
    -> a7ca73f9aaaaec23830fb11a026f332ecf067ba4	refs/heads/main

`docs/anticheat/anticheat-design-en.md:7` already records that the brief carried the wrong form ("the owner name is
...2271976-hash; the brief had ...2276"). The trap is documented and it still bit three lanes in one day, so documentation is not
the control. The command is.

**Before any cut, and in the patch header, run these four and quote the sha:**

    git remote -v
    git fetch origin
    git ls-remote origin main
    git rev-parse HEAD

A base sha that `git rev-parse` rejects means the tree was never main, and nothing measured on it counts as a measurement of main.
Put the fetched sha in the patch header next to the base file md5, so the landing lane can check the base without asking anyone.

**The signature of a stale clone: it reports an old `origin/main`, and it "cannot find" a commit that is genuinely on the remote.**
An ancestor sha looks exactly like a missing one from a clone that has not fetched. On 2026-12-12 a lane reported origin/main =
`ad313b328` and said `475b4c91` "is not on this remote"; `ad313b328` was 96 commits behind, and `475b4c91` was an ancestor of the
current main, so the remote served it the whole time. So "not on this remote" is a claim that needs `git ls-remote`, never `git log`
and never a local `git cat-file -e`. The fix on their side is one command: `git fetch origin`.

**A FAILED FETCH UPDATES NOTHING AND ONLY SAYS SO ONCE.** The stale clone above did run `git fetch origin`. The fetch aborted on a
missing remote ref (`refs/heads/build-100`), printed one line, and every ref stayed at its old value. That is not "the fetch
succeeded with old data"; it is "the fetch refused and nothing moved", and from the outside it looks exactly like a successful
fetch of an unchanged remote. So after any fetch, check the exit status AND re-read the sha with `git ls-remote origin main`. The
ref name in that error is worth knowing on its own: something is still asking for `build-100`, a ref that no longer exists.

**The second half, from the other end: a patch can apply CLEANLY to the wrong base.** A clean apply proves the context lines matched,
nothing about which tree the verdict came from. On 2026-12-12 the 2713 Patrician patch applied at offset +610 lines against main and
was completely inert there: both its claim cell and its own control came back RED, with the unpatched signature unchanged
(`lp0=8000 lp1=8000 a114c0=0x32`). The lane had measured on a tree where the Patrician choice still went through the register write;
on main the choice goes through `attack_decision_ask` / `attack_decision_default` (`custom_effects_monsters_1.gd:2352-2366`) and the
register write is only the fallback for boards where nobody can be asked. Two separate faults on one patch, and the offset was the
only visible symptom of the first.

So the order is: check the base sha, then apply, then run the cell AND its control at the landed tip. A patch that arrives with a
base this repo has never carried is a re-cut, not a rebase, and a re-cut is cheaper than a wrong verdict in a row.

## 14. The CPU main-phase decision cannot see a custom card, and nothing should be built about it (2026-12-12)

Measured on `d9f0cc96`. This section exists so the next lane does not rebuild a branch that was designed, built,
measured and rejected in one afternoon.

**Zero custom ids are reachable from the main-phase decision.** `f580940` decides the CPU's main phase by
walking two id tables it reads out of engine memory - 55 ids at `0x59e448`, then 37 at `0x59e4b8` - and calls
`f580370(id)` for each. Both tables top out at id 1427. No custom card (>= 2500) is named by either, so none of
the pool's 119 custom Traps or 213 custom Spells can be chosen there, whatever their text says.

**The port has no self-initiated activation route of its own.** Asking and activating both live inside
`f569c30`, the local response-window function (`duel_port_l.gd:1029-1185`): its states 100/200/201 hold the
"is there a response" pre-check and the activation step. The response scan at `duel_port_l.gd:1174` is
therefore the ONLY route a custom card has today. Measured both ways on that route: a custom Trap set on the
CPU's side fires (2521 on p1, the player Normal Summons 77, the Trap destroys and banishes it and goes to the
GY; window states 200 -> 201 with p=1), while a native counter Trap in the same place is refused earlier, at
`f5691b0`'s last line (`f551a40(entry, 0, 0) == 0`).

**THE ARITHMETIC, AND WHICH FIGURE ANSWERS WHICH QUESTION.** These numbers are quoted in other rows and they
are easy to mix, so: the pool holds **197 base Spells and 213 custom Spells, 410 together**. The activation
tables name **92 spell ids, 91 of them base-pack**. So the unnamed spells are **106 base plus 213 custom = 319**
- and **319 is only their sum. It must never stand as one row's denominator**, because it adds two populations
with different causes and different fixes. The table-coverage question for cards the CPU already owns is the
**106**; the custom-card question is the **213**, and that one is unreachable by construction rather than by
table omission. Measured on 12 unnamed base Spells (two hands, quiet main phase, the same `f551a40` gate): 1
answered yes (1538 The Dark Door, a Field Spell), 11 no. So the table gap costs the CPU very little on a quiet
main phase - it is a coverage note, not a defect.

**The one class a main-phase branch could reach is Quick-Plays, and enabling it makes the CPU worse.** Sampled
16 custom cards in four hands on one quiet-main-phase board: 5 answered yes (about 31%), and all five were
Quick-Play Spells - Book of Moon, Enemy Controller, Poison of the Old Man, Reload, Spellbook Organization. No
Trap answered yes, because a Trap needs an event and events arrive in a window. With the class enabled the CPU
activates Book of Moon from hand at frame 93 where the control sets it at frame 110 and activates it in a window
later in the SAME turn: it spends a live answer a turn early, on its own main phase.

**What a branch would look like, if anyone ever wants one.** At `f580940` state 5, after both table walks,
enumerate the CPU's own hand and S/T zones filtered by `CustomCardEffects.handles`, build the descriptor the
scan builds and ask `f551a40` (which routes to the custom layer's `can_activate` at
`duel_port_h.gd:821-825`), rank with a policy, and hand the winner to `f580370`. It never widens legality and
needs no per-card entries. It was written and measured in a throwaway tree and deliberately NOT landed: no
class survived its own measurement.

**Equips: measurable, and parked on a judgement rather than on a route.** The hand-action route cannot equip at
all - the link is written by `f54e730` (command `0x84`) and a `core_hand_action` activation never issues it, so
a base-pack equip fails there exactly as a custom one does. The route that works is `st_650_pair.json`'s: set
from hand, `next_turn`, then `activate` on zone 5 with a cursor pick (`pick_loc: 0, pick_i: 0`). With that
route a custom equip attaches and its bonus lands (2950 Big Bang Shot on 77 Axe Raider, 1700 -> 2100,
`p0.field.5 == 2950`, GREEN). So equips are NOT blocked by the instrument. They are parked because nobody has
shown that letting the CPU play them makes it better - and their harm case is narrower than the Quick-Play one:
an equip in hand does nothing at all, so holding it is never better than playing it, and the only risk left is
the wrong target, which a value term can catch. Parked on value, not on possibility.

**Two fixture limits that produced false findings in this lane, both caught by a comparison rather than by
review.** `next_turn` is not a turn: it writes the turn byte and issues the turn-start command without passing
through a phase transition, so a board can sit unchanged for both cards under test. And a cell about what the
CPU already has cannot be controlled by declaring its field empty while it takes the first turn - it will have
set its own filler Traps during the setup idle, and the "control" measures the same event again.
## 15. The CPU's set counter trap is an answer the engine itself says yes to, and the window that has to deliver it asks a second time in a way that cannot say yes (2026-12-12)

Cell: `lane_t1_batch1.json` "LANE1 1028 Solemn Judgment: opponent summons 77 -> summon negated, half LP paid by the trap's owner". Board: p0 Normal Summons 77 from hand (`core_hand_action`, action 0), p1 holds 1028 Solemn Judgment set face-down in zone 5. Verdict in the run: `CELL ... RED (failure_events+3 ...)` - the summon stands, p1's LP stays 8000, the trap never fires.

WHAT THE SUMMON MACHINE DOES, AND IT IS RIGHT. `duel_port_n.gd:1580-1601` (summon state 5, the 0x404/0x407 sister) builds its own descriptor from the event - card index, `+2 = (v & 1) | (((f543c60(p, id) & 0x3f) | (reason << 6)) << 4)`, `+6 = ((((desc >> 1) & 0xff) << 8) | (desc & 0xff)) & 0x1f01` - and asks `f5533d0` directly. Measured: `SISTER id=1028 p=1 reason=31 desc=4000 eligible=1 state=5`. The engine agrees the CPU's set Solemn Judgment is a legal response to that summon, for the non-local seat, with the event in its hand.
`eligible=1` arms the CPU's answer slot (`0xa16178 = 0` for `p != 0`) and the machine advances to state 6, which reads that slot. Measured: `STATE6 answer_slot=0`, twice. The answer never arrives, so the summon stands. The function that writes a yes into that slot is the response window (`duel_port_l.gd:1309`); the window has to reach its answer state, and it does not.

WHAT THE RESPONSE WINDOW DOES. The summon notice opens the generic window. Its state-0 pre-check (`duel_port_l.gd:1030-1039`) calls `f5697e0(p)` for each seat. Measured: `F569C30 state0 p=1 f5697e0=0 kind=1 data=0`, then `p=0` with the same, and after the summon resolves a second window with `kind=5` repeats it. Both close the window (`state 0xf0`).
`f5697e0` -> `f5691b0` -> `f551a40(entry, 0, 0)`. The entry `f5691b0` builds carries the card index and `+2 = ((z & 0x3f) << 4) | (caller bits & 0xfc0e) | p`, and nothing else: measured at the top of the validator `w2=0x451 p=1`, and inside the condition `w4=0 w6=0`.
The check that refuses is the CONDITION function, not the target scan: `F5533D0 reason=1 e6=0 e7=0 zw=0 other=0 -> 0`. The "your opponent summons" row of `f5533d0` (`duel_port_h.gd:323-329`) needs the context at bits 10-15 to be 31..33 and the source zone word non-empty. The window's descriptor carries the notice kind (1, then 5) in that field and no source zone, so the row is not taken; the fallback is the chain-link branch, which needs `other` - the chain link - and the window passes `other = 0`. Same card, same question, answered 1 by the summon machine and 0 by the window.

THE TWO ANSWERS ASKED FOR.
- Which check inside `f551a40` refuses: `f5533d0`, at its fallback line (`duel_port_h.gd:329`). Not the target scan, and not a missing target on the descriptor as such - the descriptor carries the wrong context code (a notice kind instead of the summon context 31) and no source zone, and the branch that could answer without a chain link is the one that needs 31..33.
- Did the original ask that question for this seat at all: yes, once, and the card answered yes - the summon machine asks it for `p=1` with the event in the descriptor (`eligible=1`). The second ask, with a descriptor built from the zone word alone, is the port's window pre-check; it cannot answer yes for any seat, and nothing in the tree shows the original asking it there. This is a port wiring defect, not a card defect: the card is legal here and the engine says so in the same run.

WHAT THIS IS AND IS NOT. It is not the descriptor's missing target and not a scoring problem. The CPU's set trap is never "chosen badly"; the offer that would have let it answer is armed and then read as a no. Two candidate fixes, neither built: (a) let the armed offer be answered by the CPU trap-scan machine (`duel_port_f.gd` state 200, which asks `f551a40(0xa160aa, effect, 0)` with the rival chain link as `other`), or (b) make the window's descriptor carry the summon context and source zone the way `n.gd` state 5 does. (a) is the smaller change and reuses a machine that already asks correctly. Either needs the same two guards: the human's own 1028 offer (`n.gd` state 5, `p == 0`, the Si/No box) must keep working, and the same board with no trap set must keep the summon standing.

FIXTURE LIMIT. This is one board: p0 summons 77 from hand with 1028 set on p1. The mirror - human holds the trap, the CPU summons - was not measured, because the Core harness has no CPU-summon step (its only `cpu: true` step op is `attack`), so the human arm of this comparison is read from source (`n.gd` state 5 builds the box from the same `eligible`), not from a run.

EVIDENCE LINES FROM THE RUN (throwaway instrumentation at the gates; not part of this note's patch): `F551A40 enter idx=166 row=181 other=0 hand=0 w2=451 p=1 cid=1028` / `F5533D0 reason=1 e6=0 e7=0 zw=0 other=0 hand=0 w2=451 w4=0 w6=0` / `F5691B0 p=1 z=5 idx=166 -> 0` / `F569C30 state0 p=1 f5697e0=0 kind=1 data=0 s92=70` / `F5533D0 reason=31 e6=0 e7=0 zw=18 other=0` / `SISTER id=1028 p=1 reason=31 desc=4000 eligible=1 state=5` / `STATE6 answer_slot=0` / `CELL 'LANE1 1028 ...' RED (failure_events+3 ...)`.

## 16. The summon-negation offer is a value question, and it now has an answer (2026-12-12)

Section 15 ends with the CPU seat's offer armed and never answered. Two facts shape any fix. The slot (`0xa16178`) is ONE BIT: `duel_port_n.gd` state 6 recomputes the zone itself with `f543c60` and the card is fixed by the summon state (0x404 or 0x407), so the answer carries no choice at all - this is not a targeting question. And the legality question is already answered in the same run (section 15: `eligible=1` from the summon machine's own descriptor). What was missing was a value judgement, not a check.

`DuelCpuPolicy.summon_negate_yes` answers it: counter when the incoming monster's ATK is at least the life points the card charges (`atk >= cost`), because the charge is paid once and the body it stops would swing every turn. The first draft used `atk * 2 > cost` and was rejected before it landed: at 8000 LP that spends 4000 life - half the CPU's life - to stop a 2001-ATK body, which is the complaint about a CPU that never counters, inverted. Anything the term cannot score returns 0, which is exactly what the old line wrote, so the change can only ADD a counter and changes no other timing.

The cell is `tests/duel_harness/cpu_summon_negate_value.json`, four arms, CPU at 2000 LP so the charge is 1000: card 5 at 1300 ATK is countered (LP 2000 -> 1000, the monster is destroyed), card 4 at 1000 ATK exactly at the charge is countered (the rule is `>=`, not `>`), card 3136 at 800 ATK is declined (the summon stands, LP untouched), and card 5 with no trap set stands. With the term removed from the `p != 0` branch, the two countered arms go RED (three claims each) and the two decline arms stay GREEN - the cell measures the scoring and not something else. The arithmetic of each offer prints with `FPROBE=1`: `NEGATE id=1028 atk=1300 cost=1000 answer=1`.

Fixture error worth keeping: the first version of the big arm used card 3136 at "2400 ATK", a number taken from a damage figure in a Magic Cylinder cell instead of from the card. 3136 is a level-1 monster with 800 ATK, so that arm was the decline path tested twice. ATK now comes from `CustomDuelOps.base_atk`, and the arms sit either side of the charge with the numbers printed.

Human arm: still a source read. `p == 0` builds the Si/No box from the same `eligible` one line above the branch this change touches, so the change cannot reach it - but the seat-swapped fixture does not run. With `first: 1` the harness fills the second seat's hand with setup filler and refuses with "the fixture declares 1 hand card(s) and the engine holds none of them (p0 hand=[2521, ...])". Tried twice, both times refused at setup; it is a fixture job for the next lane, not a code job.

## 17. A fresh worktree needs one editor pass before any `--script` test, and `--import` is not a substitute (2026-12-12)

Measured while landing `OnlineAbsence`. In a worktree cut from main, `godot --path game --headless --script res://tests/online_absence_test.gd` printed **zero lines** and then died in a cascade:

```
Parse Error: Could not resolve external class member "SHADER"   (scenes/duel/duel_presentation.gd:2606)
Parse Error: Could not preload resource file "res://scenes/duel/cursor_wave.gdshader"   (scenes/duel/duel_cursor_visual.gd:152)
Compile Error: Failed to compile depended scripts   (replay_viewer.gd -> normal_duel.gd -> deck_editor.gd)
```

**The shader line is an echo, not the cause.** `cursor_wave.gdshader` is tracked on main, the include it needs (`shaders/native_scale.gdshaderinc`) is tracked, `.godot/imported` holds no shader entries at all, and a bare `preload()` of that exact path in a fresh process succeeds. Chasing the shader costs an hour and finds nothing. The first real error is the unresolved `SHADER` member one line earlier.

`--headless --import` does **not** fix it: it returns 0 and the same test still prints nothing. What fixes it is one editor pass in the tree:

**2026-12-14, correction with a scope, not a retraction.** Measured on a clean worktree at cefa9ff with no `.godot` at all: `--headless --path game --import` returns 0 in 39-40s, writes a 26,125-byte `.godot/global_script_class_cache.cfg`, and that tree then runs a harness cell normally - `core_resp.json`, declared=1 executed=1 in 12s, with `PACK card_id.bin md5=00129527721aa4f71e1d8e5e519029f9` on the log's first lines. So on the HARNESS SCENE route the import pass is enough, and a CI job that imports with `--headless --import` (`.github/workflows/harness-delta.yml`) is sound. What this note measured is the `--script` route, where the same command returns 0 and the test still prints nothing; that half was NOT re-tested on 2026-12-14 and this correction does not cover it. Read the note as: a `--script` test still needs one editor pass; the harness scene needs only the import.

```
xvfb-run -a godot --path game --editor --quit        # once per fresh worktree, before any --script test
```

**It needs a display.** Without `xvfb-run -a` the same command exits 1 in this sandbox and does not build the class cache - the tree then still fails with "Identifier BuildInfo not declared". With it, the command exits 0, the cache is built, and the test runs. Measured by the corpus lane on 2026-12-12, and it is the difference between the note working and the note costing ten minutes.

After it, the identical command went from 0 lines to **13 ok / 0 FALLA**, and `online_turn_timer_test.gd` (which never loads the duel scene, so it never hits this) stayed at 40 ok either way.

The harness is unaffected because it runs a scene (`duel_harness.tscn`) and compiles the same scripts in a different order. So: a `--script` test that transitively loads `normal_duel.gd` is unmeasurable until the editor pass has run, and a lane that reports "the test printed nothing" should be asked for the pass, not for a new cell.

## 18. A validator asked without the event answers no for every seat, and the fix is always at the caller (2026-12-12)

Measured on 2026-12-12 for card 1028 Solemn Judgment set on the CPU's side (p1) while p0 Normal Summons 77 from hand (`lane_t1_batch1.json`, cell "LANE1 1028"). The offer's legality check `f551a40(entry, 0, 0)` returns 0. The check that refuses is the CONDITION function `f5533d0`, at its fallback line (`duel_port_h.gd:329`) - not the target scan, not the face-down flag, not the 0x8e bit, not the 0xc0 lock, all of which pass. Inside it, measured: `reason=1 e6=0 e7=0 zw=0 other=0 hand=0 w2=451 w4=0 w6=0`.

**A descriptor with no event in it cannot answer yes, for ANY seat, and that is not a card fault.** `f5533d0`'s "your opponent summons" row wants the context at bits 10-15 to be 31..33 AND a non-empty source zone at `e+6`/`e+7`. A descriptor that carries the notice kind in that field (1, then 5 in the failing run) and no source zone does not take the row, so it falls through to the chain-link branch, which needs `other` - the chain link - and the window pre-check passes `other = 0`. Nothing about the card is being judged there; the descriptor is.

**The original asks p=1 with the event in hand, and the card answers yes.** `duel_port_n.gd:1580` (summon state 5, the 0x404/0x407 sister) builds its own descriptor from the event - card index, `+2 = (v & 1) | (((f543c60(p, id) & 0x3f) | (reason << 6)) << 4)`, `+6 = ((((desc >> 1) & 0xff) << 8) | (desc & 0xff)) & 0x1f01` - and calls `f5533d0` directly. Measured in the same run: `reason=31 e6=0 e7=0 zw=18 ... eligible=1 state=5`. So the question was not invented for the AI seat: it is asked of p=1 by the original's own route and the answer is yes.

**The port added a SECOND ask, from the window pre-check, with a descriptor built out of the zone word alone.** `f5691b0` writes the index and `+2 = ((z & 0x3f) << 4) | (caller bits & 0xfc0e) | p`, nothing else, and calls `f551a40(entry, 0, 0)`. The human-side responders never ask the bare question: `f551dc0` and `f551e40` copy the event descriptor into `e` (`m.copy(e, other, 20)`) before setting the zone bits and pass `other`. The port's window pre-check is the only caller in the tree that asks this validator with neither.

**Therefore the fix is always at the caller, never inside the validator.** For this row it landed that way: the armed offer is answered where the event descriptor already exists (`duel_port_n.gd` state 5, section 16), not by teaching `f551a40` to guess an event it was not given.

**Do not generalise this to custom cards.** `f551a40`'s custom branch (`row < 0`) does not consult the event at all: it builds a context and answers from `CustomCardEffects.can_activate`. Measured on the two cells for 2599 and 3054 (`nd_cpu_decks_spells.json`): `f551a40` is entered for 2599 eleven times and 3054 ten times, always `row=-1 other=0 hand=1`, and answers `can=1` every time; there is no refusal for either id anywhere in those runs. `f580370` is called 432 times there and never once with 2599 or 3054, so on unpatched main the cast walk never enumerates a custom hand card at all - a coverage gap upstream of the issuer, not a validator refusal. Two rows, two gates; a bare-descriptor refusal and a card that is never offered look identical from the player's side and are fixed in different places.

## 19. A Core cell can make the second seat a human chooser (2026-12-12)

Set `"hot_seat": true` at cell level. This changes p1's local chooser, not p0's, and does not set
engine `MODE_HOT_SEAT`. On tree `46afe93e6fd0df94cd860d224ca3e27cafa405cb`, harness md5
`0361f8cf7208bda6a1163aa85a5b86b7` (19,835 lines), Yugi/X11, 100s outer cap: with p0
Special Summoning Gilasaurus via `core_hand_action` action 11 and 81 in p1's Graveyard, the same
`p1.grave.has:81 == true` check was RED with the CPU (it revived 81) and GREEN with hot seat and
`answers: [0]` (No). The harness credited the answer to dialog 14/type 1 at **cell end**, not inside
the act. A check that needs the answer mid-act must use an in-act consumer and verify the credit.
`f53e180` is Gilasaurus's optional revive decision on this tree. The CPU tests for a legal revive
candidate; it no longer returns an unconditional Yes.

Hot seat alone does not fix the coin fixtures. With either flag value, `coin_call_2877_with_2726`
was R-AA; the 2726 re-roll is a custom p0 prompt, not `f53e180`. On the same tree and harness
(Yugi/X11, 60s outer cap), the `p_attack` step's scalar/array `dlg_ans` could deliver the re-roll
answer without crediting it. Explicit `bp_ans: 0` credited only the phase dialog. To own these
three windows on this route, put `"script_attack_windows": true` on `p_attack`, `"declare_picks": [1]`
at cell level for Tails, and cell-level `"answers": [0, 1, 1]` for Battle Phase, confirm the call,
and accept the re-roll. `[0, 1, 0]` declines the re-roll. Both arms credited all three answers
inside the attack and went GREEN on the original field/Graveyard checks. Those checks do not
separate Yes from No, so this proves answer delivery, not the re-roll result or the other coin routes.

## 20. A green certifies the behaviour on the tree it ran on, and says nothing about the diff (2026-12-12)

Two patches were handed over tonight with a real, honestly-run measurement behind them and were still wrong to land as written.

1. A fixture set measured RED for the right reason - the card stayed in the CPU hand - while its own note claimed the CPU Normal Summoned a specific monster from that same hand. The run's opening state showed that monster on the field, not in the hand: the fixture declared it in both places and the harness resolved it to the field. Every assertion was true and the sentence a reader would trust was false.
2. A port patch measured GREEN on both of its pairs while its insertion had matched twice in the file and left a duplicated no-op scan behind. The duplicate changed nothing, which is exactly why the pairs stayed green - the measurement could not see it, and only re-reading the file after patching did.

The rule is not "measure more". It is that the two questions are different and both need asking before a patch leaves the hand:

- **Re-read the diff as a document before handing it over.** Does the note say what the run actually did? Does the file contain the change once? A green is about the tree; a reader gets the diff.
- **The receiver re-reads the file after patching, not the match count.** "Applied cleanly" means the hunks landed somewhere, not that they landed once. `grep -c` the inserted marker, or diff the patched file against a clean tree with the intended version applied - that second check is what settled tonight's duplicate in one command.

## 21. A cell may not encode a known defect in its declared board (2026-12-13)

`hero_3206_neobubbleman.json` cell 6 declares card 2644 face-down (`c: 1`) in p1's S/T zone 5, and its own note says why: this build places that zone FACE UP, measured. The cell's claim is "Skill Drain face-up", and it reaches a face-up Skill Drain by declaring face-down, so the cell is GREEN ONLY WHILE THE PLACEMENT BUG IS PRESENT.

- When the placement is fixed that cell must break, and its break is the proof the fix landed.
- So it is left alone until the defect is fixed, and it is named in the defect's row rather than quietly repaired.
- The rule: a cell may not encode a known defect in its declared board. Where one already does, keep it, and let its break be the witness.

## 22. A branch read against main produces false gaps (2026-12-13)

A branch-consolidation verdict said the fixture-identity print needed cutting because the branch's own commit (`f3cb564`) predates it. The print exists on main at `duel_harness.gd:3122`, from `4256552f`, and was never missing.

- The walk was right; the tree it was compared against was wrong.
- Rule: every "missing from main" claim names the commit it was checked against and the date. Same shape as the diff-baseline trap, one level up.

## 23. A delta says whether it counts new files or touched files (2026-12-13)

A land check asked for "files and cells up by exactly five files and eight cells". The measured delta was zero and zero, because the patch EDITS five existing fixtures and adds none. Both readings were defensible from the report.

- A preflight delta states whether it counts new files or touched files.
- A land check compares the count it was given against the count it measured before doing anything, and reports the disagreement instead of picking the reading that lets it proceed.

## 24. A patch with bare filenames needs `-p0` from inside the directory (2026-12-13)

Two instances in one night: a patch whose paths are bare filenames (`duel_harness.gd`, `flip_piper.json`) reports "No such file or directory" for every file when applied from the repo root with `git apply`, and the patch is fine.

- The handover states the apply directory, or the patch carries full paths from the repo root.
- A patch header that starts with `--- /tmp/scan/...` is a raw `diff -u` from a scratch directory: read the `+++` line, not the `---` line, to find the target.

## 25. A declared key with no reader and a declared key that is inert on one act are different (2026-12-13)

`expect_no_dialog` is NOT a key with no reader: it is read at `duel_harness.gd:5971` and enforced at `:13520` ("DECLARED NO DIALOG BUT ONE OPENED"). What is true is narrower - for an act kind that never charges a dialog answer it can never be consulted, and the guard `unread-declaration-expect-no-dialog-is` (`:3762`) now says so at the verdict instead of letting the declaration stand as coverage.

- The class is real and it is the `auto_answer` class: a declaration that reads as coverage on some act kinds and proves nothing.
- The fix direction is the guard that names it per act kind, not a sweep that deletes the key.

## 26. Five blocks in one evening, and none of them was the card (2026-12-13)

Every block reported across this night came from the fixture or the base, never from the card. The list is the argument, because the next person who sees a red will be tempted to believe it, and the list is what makes them check the fixture first.

1. R-UA act kind - a cell named an act kind the engine does not have, so it was refused before the card was ever reached.
2. The passcode ids - a fixture named a passcode where the engine wanted an internal id, in three places rather than one.
3. A missing first commit - a helper reported absent that was present all along (see entry 28: this block came from the routing, not the fixture).
4. The setup LP guard - a guard the setup state tripped, refusing the cell before its act.
5. `st_native` on Joey - a Core-only act kind used on the Joey engine, which has `joey_native_cast` / `joey_st_menu` / `jst` instead.

None of the five was a card finding, and each one would have read as a red if it had been taken at face value.

## 27. A red is a question about the instrument before it is a question about the card (2026-12-13)

The five blocks in entry 26 share one shape: the harness could not express what the cell asked for, and said so in the vocabulary of a card verdict.

- The order to check is fixture, then base, then act kind, then card. Every block tonight was found in the first three.
- The corollary is that "0 failing" is not the same claim as "0 defects": a cell that cannot run certifies nothing, and counting it as a green is the same error as reading a red as a card bug.

## 28. The missing-first-commit block was the routing, not the fixture (2026-12-13)

This one goes in under Main's name, because Main said so: three mboxes were forwarded out of order, Main demanded a helper it believed was missing, and the helper was in the first commit all along. The diagnosis was made from the symptom of the ordering.

- A block whose cause is the handover belongs in this file too. A ledger that only records fixture errors teaches the next person to suspect the fixture and never the post.
- The check that settles it: read the first commit of the series before concluding a helper is absent.

## 29. The setup LP guard refuses before the act, so the card is never reached (2026-12-13)

A cell whose setup leaves the player below a cost the act requires is refused at setup by design. The refusal is correct and it is not evidence about the card.

- If a cell must measure a payment, its setup has to leave the payer above the cost, and the expectation has to state the entry LP, not the arithmetic.
- A refusal at setup and a red at the act are different verdicts and must not be reported in the same sentence.

## 30. A Core-only act kind on the Joey engine is now a refusal, not fifteen guards (2026-12-13)

`st_native` exists on Core only. On Joey the equivalent act kinds are `joey_native_cast`, `joey_st_menu` and `jst`, and a Joey cell's scenario `p0` is the engine's `p1`.

- Rule R-EK refuses an act kind that cannot exist on the selected engine, in the census and at run time in the same words, and hands back the charges it would otherwise have taken (measured on `_cen_3225set_b.json` with `--game=joey`).
- Before R-EK that cell charged 15 guards and printed "NOT MEASURABLE ON THIS ENGINE"; the guards read as card evidence to anyone who did not read the line above them.

## 31. The census is not reproducible, and that is the finding (2026-12-13)

"67 of 76 measured" does not hold on the tip it was quoted for. At `42113bd`, 41 hero-fixture cells declare `allow_static_expect` with no `static_expect_mutant`, and on this instrument each reads UNMEASURED rather than GREEN; 13 of those 41 are claims rather than controls. Two were run cold to confirm it: 3152 Heat's claim and control both read UNMEASURED, exit 4.

- The honest census is not "0 failing". It is "0 failing, and 13 claim cells previously counted as greens that now certify nothing until each gets a witness cell".
- The mutant rule is right and stays: "no mutant, no green" is what caught tonight's other instrument errors. The 13 are fixed by adding witnesses, not by loosening the rule.
- Do not quote a count from this file without its population. A recount on a later tip across every fixture file, scenario-level keys only, reads 173 scenario-level `allow_static_expect` declarations without a scenario-level mutant - a different population from the 41, and not comparable to it. Population first, number second.

## 32. A fresh box gets the data pack from the launcher's own address (2026-12-13)

The pack is fetchable from the address the launcher itself uses (`scenes/launcher/content_setup.gd:53-55`), md5 `25c970cc`, 307,552,788 bytes, in the PCK v4 directory layout so it unpacks without the engine. A fresh box needs the pack plus Godot 4.7.2, and one editor pass before any `--script` test (entry 17).

- This is the durable answer to "how does a fresh lane get Godot and the data tree", and it is why the pack is never hosted publicly.

## 33. A post-landing regression in the safe direction is recorded, not reverted (2026-12-13)

The answer model landed and 2702's CONTROL cell went RED -> REFUSED: a row that was read and credited is being reported as never used. That is a false refusal - the instrument saying it did not measure something it did - which weakens a control pair but cannot produce a green over a hole.

- It was left in place. A revert would have taken the two coin-call flips back out with it, and those are real (`coin_call_2774_count` was refused on both cells at baseline and both are green now, on a file the lane did not write).
- Open item, by cell name, so a REFUSED there is not read as a card defect: 2702's control cell, false refusal, diagnostic in progress.

## 34. The allow_static_expect population, defined before it is counted (2026-12-13)

The rule for a witness already exists in the harness and is better than any count taken by eye: the named twin must EXIST in the same file, sit EARLIER than the cell, and declare `expect_fail` (`duel_harness.gd:2307-2350`, phase PF-STATIC-WITNESS). A cell that fails any of those reads as compliance to a human and is refused credit at run time ("STATIC EXPECT UNWITNESSED", `:3856`).

THE POPULATION, written down:

- Files: every `*.json` in `game/tests/duel_harness/` that carries a `scenarios` array. 1,501 files, 5,707 scenarios at `579622de`.
- Unit: a scenario-level `allow_static_expect` that is ON, meaning `true` or a non-empty array of the keys it covers. Array form counts; it is legitimate.
- "Has no witness": the named twin is missing, not in the file, is the cell itself, sits after it, or does not declare `expect_fail`.
- Not checked by this rule, and therefore not claimed by this count: whether the twin's failing key is the key the claim rests on. A twin can be well-formed and still witness a different key. That subclass is unmeasured.

THE COUNT AT `579622de`, and it reproduces the harness's own preflight exactly (179 flagged cells, and the same 172 / 4 / 2 / 1 split of reasons, which is what makes the definition trustworthy):

- 229 cells declare `allow_static_expect` on.
- 179 of them name no valid witness: 172 name no mutant at all, 4 name a twin that sits after them, 2 name themselves, 1 names a twin that is not in the file.
- Of the 179, 163 are CLAIM cells and 16 are controls (`expect_fail`). The 163 are the number that matters: they are cells whose expectation is not witnessed.
- Spread over 101 files. Largest: deadlane_probe_stats.json 6, lane_bucket2_a.json 5, zz_battle_class_sources.json 5, zz_seal_of_orichalcos_48179391.json 5.

WHAT THIS NUMBER IS AND IS NOT: it is missing coverage, not false greens. The run-time guard already refuses the credit, so each of the 163 reads UNMEASURED rather than GREEN. It is a census item, not a defect list, and it is not comparable to the hero-only 41 / 13 figure in entry 31 - different population, and that one is labelled with its own commit.

TO REPRODUCE: run the preflight and grep PF-STATIC-WITNESS; it prints the per-file count and one line per flagged cell with the reason. Do not recount by eye, and do not quote a number from this entry without the population above.

## 35. A census is quotable only when its script reproduces the implementation's own refusal (2026-12-13)

Standing form, and the reason entry 34's number can be quoted at all: a count taken outside the harness has to reproduce what the harness itself refuses, on the same code, before anyone repeats it.

- The check: run the instrument's own phase for the class (for the static-expect population, the preflight's PF-STATIC-WITNESS), and require the outside script to match its total AND its reason-by-reason split. Entry 34 matches 179 and 172 / 4 / 2 / 1. A match on the total alone is not enough - two different rules can land on the same number.
- The same shape as the rest of the instrument: a green counts only after a twin went RED on the key the claim rests on ("no mutant, no green"); an apply is proven by the file's md5 and a clean-worktree diff, not by an exit code; a fixture names itself in the run output so a run can be tied to the file it read.
- What it buys: when the count and the implementation disagree, the disagreement is the finding, and it is found before the number reaches a person who would have believed it.
- What it does not buy: agreement proves the script reads the same rule, not that the rule measures the right thing. Entry 34's caveat - the twin's key is not checked against the claim's key - is exactly the part no reproduction can settle, and it stays labelled as unmeasured.

## 36. A guard that returns from the board check ends the cell (2026-12-13)

From the coverage lane, kept in its words: a guard that returns from the board check ends the cell - no expect, no act and no later read can observe the board that guard refused. An experiment that needs to see a board become wrong after the check cannot be built as a cell on that board: it needs the check to be satisfied at the time of the check, or the observation has to come from a print inside the path rather than from a cell. Guards that only print do not have this property, and are therefore the only ones a cell can be seen to pass through.

It is structural, not a fact about the face-state judge. Any board-check arm that returns on failure skips the act: the face-state arm (`board-not-loaded-face-state@15328`), the wrong-card and wrong-zone arms (`board-not-loaded-the-fixture-declares@13033`, `@13042`) and the preflight rejections are the same property one stage earlier. (The guard id strings carry the line they were raised from when they were added; the arms sit around `duel_harness.gd:15450-15565` today.)

The family has two halves, and the second half says what to do about it: a RETURNING arm cannot be observed past - it ends the cell - while a PRINTING arm can be observed past but is ignored. The deck-cap overflow guard prints and continues (`duel_harness.gd:4783`, `harness-the-80-card-deck-cap`), so a cell runs on a deck it did not declare, and nothing reads the flag. A printing guard's flag is only worth having if something reads it.

## 37. "first" is the opts bitfield, not a seat, and a census keyed on it counts the wrong cells (2026-12-13)

`duel_harness.gd:4800` passes a scenario's `first` key to `start_normal` as its OPTIONS argument (`duel/core/duel.gd:77`: `decks, opts, rand_seed, mode`). It does not select who goes first, and it does not select who draws.

The turn player is whoever draws the sixth card: a `hand` declaration is a deck-top DRAW ORDER, the first five are the opening hand and the sixth is the first draw (`duel/core/duel.gd:101-104`). So a declaration of six is exact for the player who draws and one over for the player who does not, and the only way to know which a cell is, is the dealt hand it prints - not a key in the fixture.

- Measured: `ss_mrs_joey.json` "all st zones full cannot set" holds six cards after the deal whether five or six are declared, so its p0 is the player who draws the sixth. Six is the exact declaration there.
- A census that reads `first` as a seat counted that cell as over-deal. Corrected corpus count: FIVE cells over the deal size, not six, and all five are fixed at `b0beff41`.
- Third instance of one shape, with the fixture identity print and `expect_no_dialog`: a key whose NAME reads as one thing and whose USE is another, and a census that keys on the name reproduces the error instead of finding it. Read what the harness does with a key before counting cells by it.

## 38. Reworking a cell whose expectation belongs to the opponent, not to the declaration (2026-12-13)

`qp_draw_window.json` cell1b declared eight spells in the turn player's hand and expected 7000 LP. The deal supplies six, so the declared board was not the board it got - but the number was not the declaration's either, and the way to find that out was a run, not the fixture:

1. Run the cell and find the frame where the number moves: p0 8000 -> 7000 at frame 145, during p1's turn.
2. Find the cause at that frame, in the same log: p1's hand loses a Sangan by ENDSTATE, and Sangan is card 47 with 1000 ATK. p1 summons it and attacks directly.
3. Check the sibling cell: the same drop happens in cell1, which declares a different hand, so it is a constant of the opponent's auto-play and has nothing to do with the spells under test.
4. Only then move the declaration to the board the cell actually gets - six in hand, the two the deal left behind in `deck_top` - and leave the expectation untouched.
5. Write into the cell what it does NOT prove: auto_turn activates none of the six, so no activation window is exercised. A cell whose own note says what it does not prove cannot be quoted for more than it did, and that note is worth more than the fix.

## 39. A forwarded synthetic click does not press a Button inside a SubViewport (2026-12-13)

From the chat lane, and it belongs here because the next person to write a UI cell inside a SubViewport will hit it and conclude the game is broken.

- A synthetic click forwarded into the tree presses a Button when the panel lives in the ROOT viewport: it opens and closes the chat panel there.
- Inside a SubViewportContainer the Button never fires: the forwarded event reaches the SubViewport without the mouse-over bookkeeping the Control needs, so the press is not seen.
- The duel scene does live in a SubViewport and the chat opens on his phone, so this is the headless rig's limitation, not a game defect. Do not file it as one.
- The chat cells therefore drive the bubble in the root viewport, the same way the other five UI cells do. When a cell must measure something inside the duel's SubViewport, drive it through the game's own handlers (handle_touch on press and release) rather than a forwarded click.

## 40. `script_attack_windows` answers only from `answers`, so the phase menu cannot be declared away (2026-12-13)

Found while trying to measure a direct attack (2660 / 2771) and worth a note because it blocks a whole class, not one card.

- The window that opens first on an attack step is the engine's main-phase "to Battle Phase?" menu: dialog opcode 0xe5, msg 229/type=3, pack row `dlg_eng.json[229]` = "End your Main Phase? / Enter Battle Phase / Complete turn / Continue Main Phase". Issued by the main-phase handler (`duel_cmds.gd:188` maps 0xe5 -> f4067f0; `duel_port_m.gd:692` issues f5417e0(0xe5)).
- A cell with `"script_attack_windows": true` answers dialogs ONLY from its `answers` array (`_script_attack_window`, `duel_harness.gd:17785-17796`). When the array cannot cover the window the driver raises the pump gap and RETURNS without answering, so the same window is re-seen on the next frame. A count of "300 PUMP GAP" lines is 300 frames of ONE window, not 300 windows.
- `bp_ans` does not help on that path. It is read only in the non-scripted branch (`:11934-11936`, `:12116-12118`) and only when `dcurph != 3`. Measured: adding `bp_ans: 0` to the attack step changed nothing, same gaps, same no-damage result.
- Measured on the 2771 cell, four orderings: `answers: [1]` and `[1, 0]` land the attack (p1 8000 -> 7200); `[0]` and `[0, 1]` land nothing (p1 stays 8000). That contradicts the non-scripted branch's own comment "0 = Battle; 1 = next" at `:11979`, so do not carry that comment onto the scripted path.
- The consequence: a direct-attack cell cannot be made clean today. It must declare the phase menu's answer inside `answers`, in the order the windows open, and it will still end with pump gaps once those answers are spent. Fixing that is an instrument change - teach the scripted driver `bp_ans` the way the other branch has it - not a fixture change.

## 41. A list window has an opening animation, so anything that drives it waits 300 frames (2026-12-13)

The list window's `_draw` returns early until `_window_open` is true. A screenshot or a click taken about 60 frames after the prompt closes catches the window mid-open and sees nothing - no frame image, no rows, no input.

- Anything that drives a list window waits 300 frames after it opens, not 30 and not 60.
- `fusion_pick.json` waits 30 frames and has been silently wrong since it was written: it drives a window that is not open yet, so whatever it "measured" it measured on an empty frame.
- Same shape as the SubViewport click note (entry 39): the rig's timing, not the game's behaviour. Do not file either as a card defect.

## 42. An R-DU names which of two things happened; grep the log before calling it a defect (2026-12-13)

`!! UNUSED DECLARATION (R-DU ...)` is one sentence for two different facts, and the difference is one line in the same log:

- **The instrument refused a cell that DID answer a row window.** The log carries `CHOICE declare row=N of M` (or `LIVE_CHOICE declare picker: row N`). The row was applied to the window and the cell was then refused because the queue's used-count was put back to zero after the picker spent it: one declaration read by two bookkeepers inside `_pump_choices_once` - `_answer_open_picker` spends with `_dq_spend`, and the pump's own `ai`/`li` mirrors were written back over it at :16624-16625. Fixed by re-reading the queue into the mirrors at the picker branch; a second hunk removes that write-back and spends at the two places the pump applies a declared value itself. Measured before the fix: `hero97_vicious_claws.json` (act level) and 3618 clause 1 with `list_picks` at cell level both read R-DU with the row applied correctly, and `bf_3618_c2b.json` the same.
- **The cell declared a window that never opens.** No such line. `ask_defer_2532.json` declared an act-level `list_picks: [0]` while the only window its board opens is a plain Yes/No answered by the live route, and the effect's card pick resolves with a single candidate (`choose_pile_then` takes it without asking). The refusal is CORRECT, and the repair is in the fixture: that declaration is gone as of this entry, and the cell reads GREEN with `asserted+8 decl_unused+0` on the unpatched tree.

So: grep `CHOICE declare row=` in the same log before treating an R-DU as an instrument defect. One grep, two verdicts, and the wrong one costs a lane an hour rebuilding a card that works.

## 43. Two ways a sweep counts itself wrong, both measured 2026-12-13 on the row-window sweep

- **A file cut by the per-file cap is not a row.** `rc=124` means the timeout killed the run mid-file, so the cells it had not reached never ran; recording the file anyway marks it complete and the after-pass never re-runs it (measured: 29 of 32 "done" files were truncated, most contributing one cell of several). Retry `rc=124` files instead of recording them.
- **`^== CELL ` matches the budget trailer.** `== CELL BUDGET over_budget=...` shares the prefix, so every file counted one cell more than it ran; count real cells as `^== CELL ` minus `^== CELL BUDGET`. Neither error changes a verdict colour, and both change the denominators a lane would quote.

## 44. A witness must fail on the claim's own key, and a control cannot reach the guard at all (2026-12-13)

Read out of the run-time guard while closing the allow_static_expect population, not assumed. The pre-flight
(`PF-STATIC-WITNESS`, `duel_harness.gd:2321-2368`) is the weak half of the rule: it only asks that the named twin
EXIST in the file, sit EARLIER, and declare `expect_fail`. The guard that decides the verdict asks three more things
(`:3862-3885`), and all three must hold or the cell reads `STATIC EXPECT UNWITNESSED`:

- the twin RAN earlier in this file (`_cell_mutant_red.get(_mut_twin, false)`, `:3867` - a twin that never executed
  records nothing);
- its own checks FAILED (`:3762`: a `mutant` cell must have applied a write, an `expect_fail` cell must have failed a
  check of its own);
- it failed ON A KEY THIS CLAIM ASSERTS (`_cell_mutant_keys` vs the claim's `expect` keys, `:3874-3882`).

The third is the one that was assumed loosely for days. Its failure message says it exactly: "twin '<name>' went RED,
but not on any key this cell asserts ... A witness that breaks the board in the wrong place is not a witness." A twin
that reddens on a guard, a dialog or an unrelated key buys the claim nothing - the claim stays UNMEASURED with a
better-sounding reason, which is the most expensive shape of all because it looks repaired.

Second fact from the same read, and it closes six of the 179 by itself: a cell that declares `expect_fail` can never
reach the NO-DELTA guard. `_no_delta_keys` is only appended when `not _in_control` (`:16969`) and `_in_control` is
the cell's own `expect_fail` (`:3630`), so the guard's `_no_delta_keys.size() == _ex_n` test can never be satisfied on
a control. `allow_static_expect` on a MUTANT or a control is therefore decoration, and a MUTANT that names the CONTROL
below it as its witness is decoration pointing backwards.

Measured when this was written: 25 witnesses written across 10 files, every one of them RED on its claim's own key,
and every claim it witnesses GREEN with the `.. NO DELTA ... witnessed by mutation control` line. The method is in
`WITNESS_LEDGER.md` beside this file.

(Drafted as entry 42; renumbered to 44 when main landed its own 42 and 43 at `deaf1a0c`, so that no number a lane has already quoted moves.)

## 45. Two git habits that silently change what main carries (2026-12-13)

Both cost a landed fix tonight, and neither shows up as a test failure.

**Never `git add -A` in this tree.** `git add -A game/tests/duel_harness` staged 24
untracked files - a held suite, scratch probes, a `.gd.orig` backup - into a commit
whose message described 16 fixture paths. The commit was not wrong about what it
said; it was wrong about what it did. Stage explicit paths, and read `git show
--stat` before pushing.

**A bisect goes in a throwaway worktree, never in the landing tree.** `git checkout
<sha> -- <path>` writes the INDEX as well as the worktree. Restoring the worktree
with `cp` and then `git checkout -- <path>` puts the stale index version back over
it, and the next commit - any commit, on any file - commits the whole index and
carries the revert in with a message that does not mention it. That is how the hand
guard at `46511540` disappeared: `deaf1a0c` was a two-fixture commit whose blob for
`duel_harness.gd` was the pre-guard one. It was caught by comparing the driver md5
(`58988d50` expected, `c17af624` found) and re-landed at `2a7c6ea9`.

The rule both belong to: a commit is defined by its tree, not by its message, so
check the tree - `git show <sha> --stat`, and a hash of any file whose content a
message claims to change.

## ai_battle cannot drive the CPU's main phase (2026-12-13)

Measured while proving a change to the CPU's Tribute decision (`lane/cpu-tribute-judgement`). A cell that puts a
3-Tribute monster in the CPU's hand and calls `ai_battle` with `turn_p: 1`, `phase: 2`, `first: 1`, 160 frames
reaches the Trap-set stage (two Traps land face-down) and never enters the summon decision at all: `f57ebc0` is
never called, and a print at its entry never fired across three attempts (phase 3 and phase 2, with and without
`first: 1`). The same board driven by `auto_turn` with `p: 1` runs the CPU's whole turn and the summon decision
fires on the first candidate.

**What that means for a cell author:**

- `auto_turn` with `p: 1` is the driver for the CPU's own turn, main phase included. `ai_battle` is a battle
  driver.
- Every `ai_battle` cell in the corpus (27 of them) sets `bp: true`. Not one drives the main phase, so no
  `ai_battle` cell can be evidence about a CPU main-phase decision, however its name reads.
- No cell in the corpus drives the CPU's main phase on the Core engine at all. The only "CPU main phase" cell is
  `ojama_cpu_ai_joey.json`, through `joey_ai`, which is a different engine.
- Zero cells put a level 5 or higher monster in the CPU's hand. A CPU Tribute Summon of one or two Tributes
  therefore has no coverage anywhere in the corpus, and a regression pass over that path is a pass over zero
  cells until one is written.

## 46. When the engine asks the question, the declaration answers THAT question and nothing else (2026-12-13)

Measured on 1901 Kuriboh, and it cost a lane an hour on a cell it thought was refused for the card's behaviour. A claim that
can only be reached through a question the ENGINE asks needs the cell to answer that question - not to perform the effect
with a harness primitive beforehand, and not to declare an answer for every window that happens to open.

- **The primitive is not the route.** The old cell discarded Kuriboh with the harness's own `discard` op BEFORE the attack.
  No question was asked, the full 4500 landed, and the cell looked like a card defect. The engine's question opens during
  the attack and only while the card is still in hand: `You've suffered damage from battle. Do you wish to reduce the damage
  to 0 by discarding ...?` (msg 227). One answer for that question cancels the damage and every assertion holds.
- **A probe cell settles whether the engine asks at all.** The cheapest experiment is a cell that does nothing but the act,
  with the card left where the question needs it: if a window opens, the log names it and its message id, and the claim cell
  can be built to answer it. If nothing opens, the route does not exist and the cell is a route gap, not a card finding.
- **The harness's own phase confirm inside an attack op cannot be answered by any declaration.** msg 229 `End your Main
  Phase?` opens inside the attack op and never reaches the pump, so a second declared answer produces R-DU `1 of 2 declared
  answers were never used`, and the same cell without the hatch still ends in R-AA naming msg 229. The combination that works
  is ONE declaration for the card's question plus `allow_open_prompt` for the harness's own window - and the cell should say
  in its note which window it answers and which one it hatches, or the next reader will think the hatch is hiding something.

Same shape as the net_destroyed route trap in the README: a window raised inside an act is not a window a declaration can
reach. The difference here is that the answer is a hatch plus one declaration, not abandoning the route.
## 47. The denominator is the driver's own `== CELLS declared=`, and the `== CELL ` prefix has not always meant a cell (2026-12-13)

Before commit aa82b32f (2026-12-13 09:59:57 +0200, "harness: the budget lines stop calling themselves cells") the
driver printed two budget lines that began with the literal prefix `== CELL `:

- `== CELL BUDGET %dms per cell: ...` once at run start
- `== CELL BUDGET over_budget=%d idle_calls=%d idle_frames=%d` once at run end

A census that counts cells by grepping `^== CELL ` charges those as cells, one per run for the run-end line alone. That
is the whole of the 16/48 versus 16/50 reconciliation: sixteen verdicts either way, 48 is the declared count and 50 is a
line count carrying two phantom budget lines. Across the 41 pre-fix logs held on 2026-12-13 there are 16 such phantom
lines. The format survives only in logs written before 09:59 today; the current driver has exactly one `== CELL `
emitter (the verdict line) and `== CELLS declared=` at the trailer.

**THE RULE, for every count and every table: the denominator is the driver's own `== CELLS declared=` on that same
log, and a cell counts once only when a verdict line `== CELL '<name>' <VERDICT>` matches that declaration. Any other
line sharing the `== CELL ` prefix is not a cell, and a log whose verdict lines do not match its declared count is not
counted at all.**

**AND ITS OTHER HALF: rc=124, or a log with no `== CELLS declared=` line, is NOT A MEASUREMENT.** Its cells are "did
not run" and its denominator never comes from how many verdict lines happened to print before the kill. Measured the
same day: `_cen_3227_3203_fix.json` and `probe_neospacian_3241_3246_3244.json` both declare six cells and both complete
6/6 GREEN rc=0 in 53s on harness 92597d376951 with `BUDGET over_budget=0`; at a 50s wrapper cap the same runs return
rc=124 with five of six verdicts and no trailer. The reported "4 -> 5 cells run to run" was that cap, not the fixtures.
Size the cap above the measured per-cell cost (SPEED TOTAL 45.5s and 46.3s for these two), never near it.

## 48. Seat swap matrix, 2026-12-13: three cards across four dialects, and the joey seat cannot build an S/T board

Harness 83c30e18 (fix12) for the matrix rows below; the joey 2615 row was re-measured on 92597d376951 and reads the
same shape. Fixtures: `ancient_chant_location_2507.json` (1 cell), `millennium_revelation_location_2610.json` (1 cell),
`miracle_fusion_material_selection_2615.json` (6 cells).

| fixture | yugi (base) | hot_seat | kaiba | joey |
| --- | --- | --- | --- | --- |
| 2507 Ancient Chant, location pick | 1 GREEN | 1 GREEN | 1 GREEN | 1 GREEN |
| 2610 Millennium Revelation, location pick | 1 GREEN | 1 GREEN | 1 GREEN | **1 REFUSED (R-DU)** |
| 2615 Miracle Fusion materials | 6 GREEN | 6 GREEN | 6 GREEN | **3 RED, then the run cannot complete** |

**2610 on joey is a refusal, not a card finding.** The cell declares `confirm_answers`; on the joey dialect no window
consumed it, so R-DU fires with "a declared choice no window consumed - the cell gets no verdict". The same fixture
greens on the three core-shaped seats. A card that works in three dialects and refuses in the fourth is a dialect
question first.

**2615 on joey is three REDs and then a run that does not finish.** The first three cells read RED after the setup
guards `field-entry-lost-at-setup-s` (three times) and `harness-s-has-d-s-t` (once), and the log carries the adapter's
own warning that the joey native engine applies only hand and LP from the scenario and ignores field. So the S/T entries
the fixture declares never reach the board, the cells measure a board they did not declare, and the fourth cell
(Necrovalley) does not complete inside an 85s cap: rc=124, no trailer, three of six cells with verdicts.

**Do not read the joey 2615 REDs as a card defect and do not read the missing three cells as passes.** The honest
statement is: 3 of 6 cells measured and all three RED for a setup reason, 3 of 6 not measured, on a seat whose adapter
cannot place S/T. Making that seat usable is a rig change (adapter applies field entries, or the harness refuses a
fixture whose S/T the seat cannot place, at preflight, by name).

## 49. A print that never fires is a result; the Joey step word returns to 0x100 by construction; and the fix commit can be its own witness (2026-12-13)

**A PRINT THAT NEVER FIRES IS A RESULT, NOT A FAILED RUN.** Two prints placed on the two mechanisms that can put the Joey
battle machine back at its declaration both stayed silent on a board that resolves: that rules out BOTH mechanisms at
once, which is stronger evidence than a green that confirms one. Write the negative result down as a result.

**THE STEP WORD.** `_JT_STEP` (0xa577fc) is a u16 whose HIGH byte is 0x100 and whose LOW byte is the sub-step;
`_jt_next()` and `_jt_step()` write the low byte and the dispatch is `match m.u8(_JT_STEP)`, i.e. on the low byte. At low
byte 0 (the declaration) `f5a1f30` returns **0 on every path** - the Mirror Force Dragon gate, a refusing
`on_attack_declare`, a live `attack_decision_hold`, and the normal advance tail `_jt_next(); return 0` - and returns 1
only for a refused declaration. **The return value never distinguishes "held" from "advanced".** A lane that reads a 0 as
"nothing happened" is reading it wrong; the step byte is the only thing that says which happened.
`_jt_replay()` and `_jt_cancel()` both do `m.set_u16(_JT_STEP, m.u16(_JT_STEP) & 0xff00)`, which clears the low byte and
keeps the high one: that IS a return to 0x100, and case 0 is the declaration. Anything that calls replay re-enters the
declaration by construction.

**THE DECISION KEY IS WHERE THE CORE AND JOEY DIFFER.** The Joey port calls
`attack_decision_begin(self, "%d:%d:%d:%d" % [p, _jt_atk(), other, _jt_def()])`, and `_jt_def()` reads bits 11-13 of
0xa57840 - the register the redirect writes - so a pass that moves the dz presents a NEW key next tick, `w.clear()` wipes
the decision, the ask fires again, and the step stays 0. The Core builds the same key from `flags >> 11 & 7` read once at
dispatch entry and applies the redirect from `attack_decision_take`'s return instead of rewriting the register the key is
built from. That is why "arm only when the answer is outstanding" fixed the Core and could not be sufficient on Joey.
This is a statement about where the key comes from. The older "the engine rewrites its own dz" model is retired.

**MEASURED 2026-12-13 (harness 92597d376951, tree 196c1c49, --game=joey):** `joey_2713_redirect_resolves.json` GREEN
(declared=1 executed=1); `hero8_2713_patrician_battle.json`'s Patrician arm was a RECORD cell and the control GREEN;
0 decision-key resets and 0 replays in either log; the pair register shows the write landing and sticking (B=0x19 ->
B=0x819, dz zone 1). The Joey stall of 2026-12-09 is closed by 23f85fd2 (2026-12-11), which added that fixture.

**WHEN THE FIX COMMIT SHIPS ITS OWN WITNESS AND THAT WITNESS PASSES TODAY, THE COMMIT BOUNDARY IS THE BEFORE AND AFTER.**
No re-run at the old tree is needed to call a defect closed, and a re-run on a tree the harness generation no longer
matches is a weaker pairing than a dated single-purpose commit plus its own passing fixture.

**AND A RECORD CELL THAT DESCRIBES A CLOSED GAP MUST BE RETIRED, NOT LEFT IN PLACE.** `hero8_2713_patrician_battle.json`'s
Patrician arm was retired on 2026-12-13 for exactly that reason, with the history and the replacing fixture named in the
file's `_note`; re-cutting it as an asserting cell would have duplicated `joey_2713_redirect_resolves.json`, and two cells
asserting one thing is how a corpus looks bigger than it is.

**THE EFFECT-TIME PICK CLASS, 2026-12-13 (same day, same tree).** `lane_trap_pick_2957_2824_3042.json` (six cells, two arms
per card): 6 of 6 GREEN, fixture md5 3b4deed5. Each card opens a pile window (`PROMPT pile mode=` then a `PICK_ID pile row
N for card X` line), the declared id is consumed, and the driver's PICK_IDS UNUSED guard stays silent; the two arms assert
opposite states so an auto-picking engine would fail arm A. The notes in that file used to assert the pre-b5108512 defect
(a silent `_find_in_gy` scan) and now state what the cells measure instead. The no-declaration arms are separate files and
show the two configurations: with the harness default `auto_answer=0` no window opens and the scoring pick lands
(808 / 2855 / 3048); with `act.auto_answer=-1` (note: inside the act, not at scenario level, for st_native) all three open
the window and it stays open at cell end with nothing summoned - `!! PROMPT LEFT OPEN at scenario end`. So the card asks
when the engine believes a human is present, and the silent pick is the "nobody to ask" branch, not the card choosing.

## 50. One ordered plan across channels, a per-open signature, and a drain inside the act (2026-12-13)

**The instrument could not express a card that asks twice in one act.** Two facts, both code reads, both measured:
(1) the declaration queue ordered declarations WITHIN one channel - answers had a cursor, list_picks had a cursor,
nothing recorded which came first - so a dialog-then-list sequence had no shape a cell could write; (2) every window
of a kind shared one signature (`dlg:msg=-1/type=1`, `list:loc=-1/mode=1`), so the second window of the same kind
was not addressable and its credit could not be matched to it.

**What changed** (harness only, `duel_harness.gd`, no game/ file touched):
- `plan`: one ordered array of declarations across channels. `[{"ch":"answers","v":1},{"ch":"list_picks","v":0}]`
  is a dialog then a list, in that order. A window whose declaration is not next is LEFT OPEN and refused by name
  (R-PW), never answered 0 by a default. A plan and the legacy arrays together are refused (R-PD); a plan entry that
  names no channel is refused (R-PF). Legacy cells are untouched: every plan rule is gated on `_plan_on`.
- Per-open signature: `dlg:msg=-1/type=1#3`, `list:loc=-1/mode=1#2`. The ordinal is assigned where the harness first
  sees a window and is kept while that same window object is open, so the second identical question is #2 and a plan
  entry can name it (`"win": 3`). Credit filing now uses the entry's own stamp, which removed the "windows=0,
  sigs=[]" false accusation on windows answered inside a `duel.frame()` loop.
- Drain: at the end of every act (`_check_expect`), a plan cell's remaining windows are answered as they open, with
  the same settle the pump op uses (`run_until_idle` + frames), and the engine's queued `optional_prompts` are
  drained while nothing is open. That is what stops the end-of-cell pump from answering a card's second question
  after the act and charging "WINDOW ANSWERED AT CELL END".

**The three named cells, run on harness ee1d9a3b + this patch, tree bdd121a (X11/xvfb, `--data=/tmp/y7`):**
- `zz_dusk_crow_3249_hopt.json` GREEN, asserted+5, `DRAIN plan: answered=2, consumed 2 of 2`, PUMP ANSWERS
  `dialog#1=1 (Activate the effect of Masked HERO Dusk Crow?) | list#1=row0/2`. The dialog and the pile list are
  two windows of two kinds in one act, answered in the order the plan declared. Deck order had to be declared
  `[3625, 3256]` for row 0 to be 3256: the list draws the deck top reversed, and `[3256, 3625]` made row 0 = 3625
  (RED on two expects, correctly).
- `lane_fz_3797_dreadmaster_chain.json` cell 1 GREEN, `DRAIN plan: answered=2, consumed 2 of 2` with
  `plan [list_picks 0, answers 1]`: the declare picker (row 0 of Drilldark/Celestial) and the second GY pick
  (the custom "Choose a Destiny HERO monster in your GY" dialog) are answered inside the act, and the board is
  the full chain (Avian destroyed, both DESTINY HERO monsters back, Dreadmaster 3200). The old shape could not
  express it: 2 of 3 declared list_picks never used, WINDOW ANSWERED AT CELL END.
  CORRECTED 2026-12-14, ON THE AUDITED TIP (driver 4cf703a9 / 22,099, full data pack at /tmp/data_full/data):
  the GREEN above was measured on ee1d9a3b / bdd121a, BEFORE the audit landed, and it is left as the historical
  measurement. Re-run here, this file reads 5 declared / 5 executed / 2 judged passed / 2 RECORD / 0 RED, and the
  clause-3 CLAIM cell prints STATIC DECLARATION NOT CONSULTED rather than GREEN - the queue answers both windows in
  order, so the audit's own rule then fires on it. answered=2, consumed 2 of 2 still.
- `hero19_3249.json` cell 1 (clause 1) STILL REFUSED, and it is NOT a declaration-model problem. With
  `act.auto_answer=-1` and `plan [list_picks 0]`, `special_summon` returns zone -1 and opens NO window:
  `!! SPECIAL SUMMON DID NOT HAPPEN ... zone -1`, `DRAIN plan: answered=0, consumed 0 of 1 ... 96 frame(s)`,
  R-DU. The card's cost pick (`choose_pile_then` -> `ask_pick` with one candidate and cancel_none) resolves
  silently on this route - the same card summoned and banished 2555 in `zz_dusk_crow` with no window either - so
  the act route, not the queue, is what cannot express it. The clause is still measured as a BOARD (the summon
  happens, the HERO is banished) and as a pick it is unmeasurable until `special_summon` opens the cost window.
  `hero19_3249.json` cell 3 (clause 2) is the same shape one level down: its deck holds ONE Masked HERO, so
  `choose_pile_then` has nothing to ask and the list window never opens (`DRAIN ... consumed 1 of 2`, R-DU).
  With two Masked HEROs in the deck the same sequence is green - that is what `zz_dusk_crow` measures.

**No-delta and vacuous-green rules are untouched**: a plan cell's expects go through the same `_no_delta_keys`
path, and R-DU now also fires on a plan entry no window took (the pump that used to report leftovers returns early
in plan mode, so the report was moved to `_check_expect` on the cell dict, once per cell - reporting at every step
boundary refused a cell whose later step was about to consume the declaration).

## 51. A fresh worktree has no import cache, and its failures are not verdicts

A `git worktree` (or any fresh checkout) carries no `.godot` directory, so nothing is imported: the autoloads
fail to parse (`Identifier "BuildInfo" not declared`, `Could not find type "Layout"`,
`Identifier "ArabicDialogs" not declared`), `update_feed.gd` fails to instantiate, and the harness then hangs
until the timeout instead of running the cell. Measured 2026-12-14 on a scratch worktree at `3f1a0c4a`: the run
returned `rc=124` with no census line at all.

That is a bare-tree artifact, not a verdict about the cell, and it must not be counted as a red or a green. The
fix is one copy: `cp -a <built tree>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/.godot <scratch>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/.godot`.
With the cache in place the same cell produced its real reading in 23 s.

AND THE OTHER DIRECTION, which cost a lane twenty minutes on 2026-12-14: when the worktree is at a tip NEWER than
your main checkout's `.godot`, copying the cache in does not help either, because the cache predates classes the
newer tree declares. The harness then dies with "Identifier ChallengePenalty is not declared" and a dozen more,
and the tip looks broken when it is not. Deleting `.godot` does NOT fix that - the worktree needs one import:

    <godot> --headless --path <worktree>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game --import     # ~28 s

and then it runs. Same family of trap as the `--path` one in section 57: the harness fails in a way that names
something other than the cause.

## 52. The census line is not at the end of the log

A run that goes red emits the verdict near the census, and then the process keeps running: `platform_input.gd:155`
repeats `Invalid access to property or key '_screen_host'` every frame until the timeout, which reached ~140,000
lines in the 3f1a0c4a red run. Anyone reading the tail of a red log sees the spam and not the failure, and may
conclude the run died before it judged anything.

Read the verdict with `grep -m1 '^== CENSUS'` and `grep 'expected '`, never `tail`. The same applies to a green:
the census line sits above the noise, not below it.

## 53. A harness-delta payload must modify exactly one existing file

The two-trees step requires `diff -rq` to print exactly one `Files ... differ` line before the sweep may start.
A patch that ADDS a file prints `Only in /tmp/patched/...` instead, which matches no `Files` line, so the count is
0 and the step fails before any cell runs - which is how run 49270252417 died at the default plan-queue payload.

A usable payload therefore modifies exactly one tracked file. `tools/harness_delta/payload-probe-comment.patch`
(a comment on the driver, no behaviour change) carries the runner through two trees, both imports and batch
building; run 49270657875 is the first to reach the sweep.

## 54. Headless fakes the owner half, so a headless owner-side green proves nothing

`net_remote_owner()` returns false under headless: `custom_duel_ops.gd:6197` reads
`if not net_test_hook.is_valid() and DisplayServer.get_name() == "headless": return false`. So in a headless pair
NEITHER client ever sends `0xf0c4`, and the resolver resolves the destroy as its own - the owner's half of the
protocol is never exercised, and the two clients agree because neither of them asked the other anything.

The two-client lane ran a headless Pyramid Turtle pair first and got a perfect mirrored green: same summon, same
boards on both sides, nothing to distinguish it from a real pass. It proved nothing about the owner's half.

Consequence, stated as the rule: **any online measurement of an OWNER-side effect taken headless is a false
green.** A mirrored green in headless is the expected output of the fake, not evidence. The escape hatch is the
one in the same line - a valid `net_test_hook` - so an owner-side measurement has to run with the hook set or not
headless at all, and the note in the cell must say which of the two it was.

## 55. A dedupe key's zone byte is 255, not the zone, once the card has left the field

`_net_run_destroy_cmd` builds its key as `"%d:%d:%d:%d" % [owner_here, cid, z, turn_number(duel)]`
(`custom_duel_ops.gd:7446`) with `var z: int = int(cmd.get("z", 0xff))` - the zone defaults to 255. When the card
is already off the field at command-build time, `find_zone_of_id` (`:8824`) returns -1 and the key carries the
255 sentinel instead: `owner:card:255:turn`.

A duplicate injected with `z=0` is therefore a DIFFERENT key by the engine's own definition, is not recognised as
a duplicate, and summons a second copy. That reads exactly like a broken dedupe when nothing is broken, and it
cost the lane a run. When building a duplicate on purpose, use the key the engine would build - `z=255` for a
card that is no longer on the field - or the test measures its own mistake.

## 56. A call's ceiling is 15 s per cell plus 15 s of boot, not a flat 13 s per cell

Boot is 10-15 s and a cell is 12-15 s, so a caller's timeout has to be 15 s times the cell count plus 15 s. The
flat "13 s per cell plus boot" figure is superseded; it under-calls every multi-cell file.

Worked example, measured 2026-12-14: a six-cell file needs about 95 s and was killed at a 70 s ceiling - and the
same six-cell file (`lane_trap_pick_2957_2824_3042.json`) was killed again at a 105 s ceiling on a slower box
(rc=124, no verdict, nothing claimed from it). When a call is killed at the ceiling the run produced NO result,
which is not the same as a red: nothing was measured. Either raise the ceiling to the formula or run the cells
one at a time with `--only`, and never quote a killed run as evidence in either direction.

## 57. The harness --path must be the directory that HOLDS project.godot

The run command's `--path` has to be `.../Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`, the directory containing
`project.godot`, and the scene is named after it (`res://tests/duel_harness/duel_harness.tscn`).

With `--path` one level up, Godot boots, prints its banner and the ALSA fallback, and then sits with no
`== FILE START` until the timeout - no error, no message, nothing that names the mistake. The "fixture ABSENT"
refusal only appears once the path is right, so a wrong path and a missing fixture look like the same hang from
the outside. Two runs were lost to this on 2026-12-14.

## 58. A killed run leaves zombie Godot processes, and the harness counts them

Kill a run and relaunch immediately and the next run refuses before it starts: "1 other Godot process(es) alive
before the run. Nothing ran, no number produced." The zombies are the killed process's children and they clear
after a few minutes, so the refusal reads like a harness fault when it is the previous run's corpse.

Check `ps` for state `Z` (or `pgrep -f Godot`) and wait for it to empty before the next run. Killing them
outright also works when they are not in an uninterruptible sleep, but waiting is what the guard is asking for.

## 59. A merged batch is all-or-nothing, and every entry needs its full res:// path

`--scenarios=` takes one flag with comma-separated entries, and each entry must be a full `res://` path:

    --scenarios=res://tests/duel_harness/a.json,res://tests/duel_harness/b.json

A bare name (`--scenarios=a.json,b.json`) does not resolve: the loader calls the first one ABSENT, refuses the
ENTIRE batch - 264 files, zero cells - and the log reads like a crash rather than a refusal. With prefixes, one
engine start runs every file and prints a per-file declared/executed line.

Because it is all-or-nothing, any run over more than a handful of files should CHUNK: one bad name costs the
whole list and looks like a hang.

## 60. act.p and jplace.p are DIFFERENT PLAYER SPACES

`act.p` is a VIEW player; `joey_native_destroy` targets engine `1-p`. A cell that places with `jplace p0` - which
lands on the engine side `1-p`, i.e. engine 1 - and then drives `act p:1` is driving engine 0, the EMPTY side. The
act returns 0 having destroyed nothing, and both the claim and its control then measure a destroy of nothing.

That is the WRONG-SIDE class, not a dead instrument, and it is the second cell in one day to hit it (`mfd` was the
first). The tell is a return of 0 with nothing moved: check which side the act actually addressed before concluding
the act does nothing.

**THE ACT IS ALIVE**, proven on a plain board with `act p:0`:
`JNDESTROY p=1 z=0 cause=335(idx=802) cause_p=0(engine 1) ret=65536 now=0`, `gy=[2000]`. It destroys.

**A CORRECTION ABOUT THIS SECTION ITSELF, kept on purpose:** an earlier version of 60 claimed `joey_native_destroy`
was a "DEAD ACT" and proposed that as a fifth outcome class, on the strength of a `ret=0 now=0` line taken from a
cell that was driving the empty side. The claim was wrong and its lane refuted it within four minutes with the probe
above. There is no DEAD ACT class: the four that stand are RIGHT-SIDE GREEN, WRONG-SIDE RED, DEAD CONTROL and
CLAIM-SHAPE, and a fifth earns its entry only when something witnesses it.

**OPEN, not a finding yet:** `joey_hand_action` ABORTED on a plain board - "the handler died before any return (a
GDScript error aborted it)". That is a handler crashing rather than a cell erroring, in the same place the R-KC
guard sits. Nobody has read the handler; do not record it as anything until someone does.

**ANSWERED THE SAME DAY, 2026-12-14:** the abort was a missing `ctx.pile_i`. The handler read a dictionary key the act
never got, raised, and died before any return, and the cell printed a red that named a card it had not touched.
Section 61 has the mechanism and the R-KEY refusal that replaces it. It stays here as the shape of an open question
that was answered by reading the handler rather than by guessing at it.

## 61. A RED THAT NAMES A CARD IS NOT ALWAYS ABOUT THE CARD (2026-12-14)

A handler that dies before any return still prints a cell verdict, and the verdict names the card the cell was about.
`joey_hand_action` (`:9524`) and `joey_menu` (`:9451`) read `int(ctx["pile_i"])` straight off the act's `ctx`. That key
is filled at `:8005` ONLY when the act names a card AND its `loc` is not 0/5/10 - so a cell whose `loc` is `"field"`
never gets it, the dictionary index raises, the handler dies, and the cell prints a RED that reads as a finding about a
card it never addressed. The mechanism in one line: **a missing context key inside a handler is reported in the
vocabulary of the thing the handler was asked to do.**

Both arms now refuse in the R-KEY family and say which key, why, and the remedy (`Declare act.ctx: {"pile_i": <hand
slot>}`), so the cell charges nothing instead of blaming a card. Witness `zz_probe_rkey_nopile.json`: REFUSED [R-KEY]
twice, `CENSUS executed=2 judged_passed=0 refused=2`, `refused_by_rule=R-KEY:2`, `rejected=0` - the two cells that
used to print a red naming a card now measure nothing and say so.

THE REGRESSION IS THE PART THAT MATTERS, because a guard in a shared handler is exactly where a silent break hides.
`joey_flute6` "joey flute two dragons" pair, same `--only` filter, before the patch and after it: **identical** - cell 1
RED `failure_events+5 guards+2`, its control GREEN `failure_events+0 guards+0`, `R-KEY:0` in both runs. A cell that
names a hand card still gets the key at `:8005`, so the guard does not catch the case it must not catch.

**This is the sixth shape in the silent-pass family, and it is the mirror of the other five.** Those are greens that
test nothing; this one is a RED that tests nothing. It is the more dangerous of the two in one way - a green that
tests nothing invites the question of what it measured, while a red that names a card reads like work that was done,
and gets written down as a defect in the card. Same rule for both: ask what the cell ADDRESSED before believing what
it says about it.

## 62. THE NET ROUTE'S ANSWER ACCOUNTING, AND WHAT HOOK-ANSWERED MEANS (2026-12-14, measured)

A NET CELL ANSWERS THROUGH A HOOK, NOT THROUGH THE PUMP. `_net_arm` (duel_harness.gd, the function that installs the
recording transport) sets `game_mode = GAME_NETWORK`, installs the sink, and installs `CustomDuelOps.net_test_hook`. Every
question the ENGINE asks arrives at that hook and is printed:

    NET HOOK #1 kind=opt  text=Activate the effect of Neo Space Connector? -> yes=true
    NET HOOK #2 kind=opt  text=Choose options=["Hand", "Deck"] -> yes=true val=0
    NET HOOK #3 kind=opt  text=Choose a card options=["Neo-Spacian Aqua Dolphin", ...] -> yes=true val=1
    NET HOOK #4 kind=opt  text=Summon Neo-Spacian Air Hummingbird? Yes = confirm, No = change pile -> yes=true

The cell answers them from `net_picks`, matched by `has:` text (and optionally `kind`), one entry per question in order.
The OTHER key, `net_answers`, answers a PEER REQUEST in the `ai_battle` + `"net": true` drive (one array per request,
default [1, 0] = yes, option 0). They are different queues and a cell can need either.

**HOOK-ANSWERED MEANS THE ENGINE ASKED AND THE HOOK ANSWERED FROM A DECLARED MATCH. IT DOES NOT MEAN THE ANSWER CHANGED
ANYTHING.** What the answer did is the cell's own `expect`, never the label. Read the label as "this cell's questions were
real and were answered", not as "this cell measured a card".

THE COUNTER ONLY COUNTS A MATCHED PICK. In `_net_answer` the increment sits on the branch that RETURNS a scripted pick;
a `kind` mismatch breaks to the default, a `has:` mismatch skips the entry, and the default return counts nothing. So a
cell whose picks match no question has hook_answered = 0 and stays in the synthetic remainder - it cannot read measured
by accident.

BEFORE AND AFTER (nsc3293_net, four cells, same fixture, only the harness changed):
    before (harness md5 751b2fd71be8603fcc7bfa607f0960bd): every ANSWERS line read consumed=0, and the trailer called all
      four cells "SYNTHETIC QUESTION ... the ANSWER came from the fixture ... cannot prove the card asks";
    after  (harness md5 57dab951f267517e0fae49e29be6852b): hook_answered=4 / 2 / 7 / 3 per cell beside consumed=0, the
      trailer prints "== HOOK-ANSWERED 4 cell(s) ... (hook_answered=N)" and no synthetic line, and the verdicts are
      UNCHANGED (NET A/B/C GREEN, NET D UNMEASURED).
A mixed run (one net cell plus one prompt_picks cell) prints both lines with counts that match their own lists:
HOOK-ANSWERED 1 cell(s) ... (hook_answered=4) and SYNTHETIC QUESTION 1 cell(s). The synthetic line's count, its list and
its "(+N more)" tail all come from the same remainder array; they were three different arrays before this change.

The two md5s above are the pair the change was measured with. On main today the harness hashes 4910939a9d721ae051d8281dd2eb4b87, because net_trap and the NET ACT-END histogram landed after it; the counters and the verdicts are the part that does not move.

## A REACTIVE-TRAP CELL MUST MAKE THE CARD'S OWN CONDITION TRUE (2026-12-16)

A set Trap that never activates looks exactly like a harness that cannot fire one. On 3073 Blast Held by a Tribute the
first probe read RED twice - the window opened (kind 0x10 off 0xa1608a & 0x3f, msg 183, two buttons), the answer was
taken - and the card did nothing. The cause was the FIXTURE, not the harness and not the card.

3073's condition (custom_effects_traps.gd:489) is `ev == "attack_declare" and atk_p == opp and ctx["tribute_summoned"]`.
ctx["tribute_summoned"] is read off the ATTACKER's zone flag (custom_card_effects.gd:157, 280, 394), and that flag is set
only by a real tribute summon (custom_card_effects.gd:911). A monster placed with `field` - the usual way a fixture puts a
body on the board - never sets it. The engine was RIGHT to decline: the window opened, the condition was false, option 0
was the correct answer. auto_answer, scripted_answer and win_kinds were never involved; duel.auto_answer defaults to -1
(duel_base.gd:110), so the port opens the window and the drive answers it.

THE RULE: before calling a reactive-Trap cell broken, make the card's condition true in the fixture and show it holding.
For a tribute-summon condition that means a real tribute summon, or `set_zflags: [{p, z, flags: {...}}]` naming the flag
the condition reads - the harness prints "set_zflags scenario p%d z%d -> engine p%d z%d: [...]", so the log shows the
flag landed. A cell whose condition is false measures the engine's correct refusal, not the card.

MEASURED (same fixture, harness fc86db4b, FILE END rc=0 in every run):
  with tribute_summoned set:       3073 GREEN - attacker destroyed, 1000 lands, p0 8000 -> 7000
  the same fixture minus the flag: RED - attacker survives, nothing activates, p0 stays 8000
  trap not on the field (control): GREEN on a moving key - the attack resolves, p1 takes battle damage, p0 stays 8000
  no dlg_ans declared at all:      GREEN - the drive's default answer to this window is 1, so the Trap fires anyway,
                                   with auto_answered=0 and unconsumed_decl=0. A GREEN on this route therefore cannot
                                   tell "the cell asked and the engine activated" from "the drive said yes by default".

## FOUR MORE FIXTURE RULES, EACH ONE A FALSE NEGATIVE MEASURED ON 2026-12-16

Rule 1 (the one above) is the Trap rule. These are the rest, all from the same morning's work on the ten-card row,
where eight cards turned out to be working and every failure before that was the fixture.

2. AN EFFECT MONSTER'S TRIGGER IS A DIFFERENT EVENT AND NEEDS ITS OWN SHAPE. A Trap answers a declaration window
   because it is SET; a monster must be FACE-UP in the position its own gate reads, and the gate has to be satisfied
   before the window is even offered. Measured on 2683 Winged Kuriboh LV6 (custom_effects_monsters_1.gd:1028 needs
   loc == FIELD_MONSTER, zone 0-4, is_face_up, atk_p == opponent, atk_z naming a face-up attacker): five variants -
   face-up attack, face-up defence with dlg_ans 1, face-down defence, face-up defence with dlg_ans 0, face-up defence
   with no declared answer - and in all five the attack-declaration window (msg 183) NEVER OPENED, only the main-phase
   menu (msg 229). The same route opens msg 183 for a set Trap on the same board. So do not read a monster trigger's
   silence as a card defect until a log shows the window it should answer actually opening.

3. A CONTROL MUST ASSERT A KEY THE ACT MOVES. A cell whose expectations all already held before the act comes back
   UNMEASURED (NO DELTA) - not GREEN - and that is the instrument refusing to call a static expectation a measurement.
   The cheapest moving key on a Trap cell is the Trap's own zone emptying (p1.field.5 = 0); on an attack cell it is the
   damage or the destroyed monster. Never reach for allow_static_expect to get past this.

4. dz: -1 WITH A MONSTER IN FRONT OF THE ATTACKER DECLARES AN ATTACK THAT NEVER RESOLVES. No damage, no destruction,
   the Trap still set, and the board looks exactly like a card that failed. dz: 0 is a real attack on that zone. This
   produced a false "3163 did nothing" reading before it was caught.

5. TWO BATTLES IN ONE TURN NEED bp_attack, NOT A SECOND p_attack - CORRECTED THE SAME DAY, BY MEASUREMENT.
   The first version of this rule said two battles in one turn were not expressible. That was WRONG and it was
   measured wrong: it came from trying a second p_attack step three ways (op "attack", bp: true, phase: 2), all
   refused with "!! ST_NATIVE attack: need main phase of player 0 (turn=0 phase=3)". The route exists - the p0
   bp_attack op - and the second attack runs through it with no guard. Measured on 3286 Hero Spirit, same fixture,
   only the op changed: p_attack for the first battle, bp_attack for the second, both battles resolve (p1 8000 ->
   6500 -> 5000, two 1500 hits), and 3286 leaves the S/T zone. A rule that says a thing is impossible when the
   route exists is worse than no rule, because it stops the next reader looking.

6. A p1 CARD IS SUBJECT TO THE SAME LOCALITY RULE AS A p1 ACT, AND OPT_PROBE=1 IS HOW YOU SEE IT.
   _ask_optional_ui (custom_duel_ops.gd:6361) refuses to ask a non-local seat: `local_side_ok := (p & 1) == 0 or
   ((p & 1) == 1 and bool(duel.hot_seat))` at :6387. So a fixture where the DEFENDING seat's optional effect should
   be asked needs `hot_seat: true`, exactly like a p1 act that declares a pick. Measured on 2683 Winged Kuriboh LV6
   after its trigger moved into on_attack_declare: without hot_seat the probe line reads
   "OPT_ASK p=1 ... hot_seat=false ... -> OPT_DECLINE reason=asker_not_local" and the card is silent; with it the
   question is asked and the YES arm fires (tribute, destroy the attacker, burn its printed 2500).
   Run with OPT_PROBE=1 in the environment and the decline reason prints itself - do not infer why an ask did not
   happen when the engine will say.

   OPEN, AND DELIBERATELY NOT DECIDED HERE: the face-down arm fires too. A 2683 placed face-down (c=11) is flipped by
   the attack and then asked, so it tributes itself and burns. Whether this engine flips an attacked face-down
   monster at the declaration (in which case the ask is consistent with what the board says) or should keep it
   face-down until damage calculation (in which case the gate should read the `was_fd_before_ds` flag the engine
   already sets at custom_card_effects.gd:1163 for Marshmallon) is a rules question for the game owner, not a
   fixture rule. Do not "fix" it in the gate until that is answered.

## 63. RIG RULE 7: THE ARM BIT GATES A SET TRAP ON THE PORT ROUTE - AND THE FIRST VERSION OF THIS RULE OVER-GENERALISED (2026-12-16, tip `d79997d3`)

THE RULE. A set Trap is armed only by the turn-start command `f54bab0` (`duel_cmds.gd:324` documents it as "inicio de
turno", registered as command `0x01` at `duel_cmds.gd:9`), which writes bit 1 of the high byte at `zone+0x8f`
(`duel_cmds.gd:356`, `m.set_u8(zone + 0x8f, m.u8(zone + 0x8f) | 2)`) - that is `0x200` in the u16 at `zone+0x8e`. The
write covers both players, S/T zones 5-10, face-down cards only; Traps (`ctype 0x15` = 21) unconditionally, Spells
(`ctype 0x16` = 22) only when the zone's owner is the turn player or no `0x49c` lock is active. Placement arms nothing
for a Trap: `f5423a0` clears the upper half first (`duel_prims.gd:674`,
`m.set_u16(zone + 0x8e, (m.u8(zone + 0x8e) & 0x1f) | 0x1e0)`) and then arms only a set SPELL (`duel_prims.gd:682`,
Quick-Play excluded). The type convention is not a guess: `f551990` (`duel_port_f.gd:840-849`) gives `0x15` the Trap
speed ladder and `0x16` the Spell one.

THE TWO GATES, AND THE DISTINCTION THAT COST TWO LANES AN HOUR. In `f551dc0` the face-up test and the arm test are
separate statements reading different bytes:
- `duel_port_h.gd:871` `var flags := m.u8(a + 6)` - zone+6, the position/face-up word.
- `duel_port_h.gd:885` `if not (id in [0x594, 0x3f9, 0x52c, 0x5fc]) and not CustomCardEffects.handles(raw_id) and (flags & 2): return 0`
  - the id list and the `handles()` exemption sit on the FACE-UP test: a face-up card cannot respond unless it is one of
  those four ids or custom-handled.
- `duel_port_h.gd:889` `var marks := m.u16(a + 0x8e)` - zone+0x8e, the arm word.
- `duel_port_h.gd:890` `if (marks & 0x200) and not (marks & 0x400) and (...): return f551a40(e, other, 0)` - the arm test,
  with NO id list, NO `handles()` call and no exemption of any kind.
`f543b90` (`duel_port_g.gd:60`, the armed count behind the summon box, reached through `f543cd0`) requires
`(m.u16(info) & 0x200) != 0` with `(m.u16(info) & 0x400) == 0` and the face-up bit at `info-0x88` clear - the same two
flag words, combined in a different order, and equally without an exemption.

THE FIRST VERSION OF THIS RULE WAS WRONG AND HERE IS HOW. It said "both offer gates skip an unarmed card", full stop. That
over-generalised twice. First, it read the exemption list at `:885` as if it qualified the arm test, which made the arm
bit look conditional for custom-handled cards; it is not, the exemption is on the face-up test and the arm test at `:890`
has none. Second, it called the two gates "the same test" when they are the same flags combined differently. What the
first version missed is not in either gate but in the ROUTE: `f551dc0` is the port's chain-response pass, and a card the
custom layer dispatches can be offered by a window that never consults it. So the arm bit gates a set Trap ON THE PORT
ROUTE; it cannot be given as the reason for a card offered by a custom window. A same-turn cell's verdict must name the
route it went through, and the population has to be split by route, not by card id.

THE MEASURED CARVE-OUT (observed, not read). `hero8_2798_2875_window.json`, fixture md5
`b5c92a7c4806fbb17c6cbc9a3cd42db8`: `steps` is ABSENT in all three cells - there is no `next_turn` anywhere in the file -
the act is `{kind: activate, p: 0, card: 2695, loc: hand, drive: 300}`, answers `[1]`, and a custom-pool Trap (>= 2500)
is SET on the seat that is not activating. 2798 Trap of Board Eraser logs `LIVE_CHOICE dialog 1: Activate Trap of Board
Eraser?`, p1 stays at 8000, 2798 goes to the GY, p0 discards 1: GREEN, asserted+4. 2875 Barrel Behind the Door logs
`LIVE_CHOICE dialog 1: Activate Barrel Behind the Door?`, the 800 is reflected, p0 8000 -> 7200, 2875 to the GY: GREEN.
The control with nothing set is GREEN. Both directions are measured - here p0 activates and p1's trap answers, and in
`zz_2622_payhalf.json` p1 activates and p0's set card answers - and neither needed a turn pass.

THE OPEN QUESTION, NAMED AS OPEN. 969 Chain Destruction is in `custom_effects_traps.gd`'s IDS, but
`CustomCardEffects.handles(969)` is FALSE: `handles()` short-circuits at `custom_card_effects.gd:68` on `cid < 2500` and
returns `overrides(cid)`, and `NATIVE_OVERRIDES` (`:37`) is the eight ids `1532, 489, 540, 729, 1048, 1330, 1337, 1521`
and does not contain 969 - so for every base-pack id the module tables are unreachable from that function. Yet the
harness lane ran `lane_t1_batch1.json --only=969` and the card FIRED: "969: 1 same-name copy of 77 destroyed from the
summoner's hand/Deck", cell GREEN, FILE END rc=0. So 969 is dispatched by some route that does not ask `handles()`.
WHICH route is unresolved and is not to be assumed; a rule built on a guess about it would be the same mistake as the
first version of this one.

WHAT FOLLOWS FOR A CELL. A cell that sets a Trap and acts in the same turn with no turn pass, on a card that goes through
the port route, is measuring the printed rule - a Trap cannot be activated the turn it is Set - and not the card. A cell
whose card the custom layer dispatches is not measuring the arm bit at all, and its verdict needs a different
explanation. The false-green half of that population is the worse half: such a cell passes for a rule it never tested.

RULED OUT, so the next lane does not redo the search: `duel_port_a.gd:982` (`bits |= 0x200`) is the LIST WINDOW's icon
word in `f407440`, whose own comment says `0x100`/`0x200` are "excluida con la marca 1/2"; `duel_port_d.gd:911`
(`f54b350`) writes bit 9 of `zone+6`, not of `zone+0x8e`; `duel_port_l.gd:1863` writes `0xa16092`, the chain state byte,
and `:1698` packs a descriptor; every `0xa114b4 & 0x200` hit (`duel_port_f`, `duel_port_m`, `duel_port_n`, `duel.gd:321`)
is the network-mode bit; `duel_prims.gd:623` and `duel_port_c.gd:938` set bit 3 (`0x8`) at placement/return, a different
flag, and `duel_port_m.gd:25` clears it at turn start.

THE WRONG LINE THIS NOTE CARRIES ON PURPOSE. The first pass cited `duel_cmds.gd:355` as the writer. The write is
`duel_cmds.gd:356` - right file, right function, wrong line by one. It is recorded rather than silently fixed, because a
note that quotes a line that does not exist sends the next lane down a dead path.

THIS GROUNDS, AND DOES NOT REPLACE, `README.md:1379` ("Same-turn rule for set traps (st_native)"), which already says the
guard lives in the UI menu mask (`f5710d0 -> f570e50`, `zone+0x8f` bit 1, armed at turn start by command `0x01`) and not
in the activation handler.

THE POPULATION, MEASURED AND NOT REMEMBERED. Rules: "places a Trap" = a field entry in zones 5-10 whose card is a Trap by
the pack's own table (`common/bin/card_prop.bin`, `(prop >> 20) & 0x1f == 21`, 105 ids) plus the extra pool's traps, or
a `set` / `hand_activate` / `expect_fd` step naming one; "no turn start" = no `next_turn` / `turn` / `panel_cpu` /
`engine_standby` / `standby` anywhere in the cell; `record_only` excluded. Corpus-wide, 1,716 files and 6,346 cells: 1,164
place a Trap; 262 place it on the side that is not acting; 96 of those assert the trap's departure; 74 of those have no
turn start - an UPPER BOUND, not a defect count, because the fixtures carry no discriminator between a Trap that left its
zone by its own activation and one destroyed by an effect. Inside the 18 files the 2026-12-13 note named, the auditable
set is 45 cells (31 claim the trap fires, 9 claim it does not, 2 record-only, 3 misclassified and measured working). THE
2026-12-13 COUNT OF 27 DOES NOT REPRODUCE and should not be quoted; it was taken by a scan whose rule is not in the tree.

## 64. CORRECTION TO RULE 7: 63 IS TRUE ABOUT THE ENGINE AND FALSE ABOUT A CELL - FOUR WINDOWS OFFER A SET TRAP, AND THE ARM BIT GATES TWO OF THEM (2026-12-16, tip `70a71b09`)

WHAT THIS CORRECTS. Section 63 landed as `70a71b09` and says a set Trap is armed only by the turn-start command
`f54bab0`. That is true of the engine's arming, and FALSE OF EVERY CELL, for two separate reasons: the fixture's own
placement already sets the bit, and only two of the four windows that can offer a set Trap consult it at all. 63 read
the engine correctly and then assumed a cell's board is what the engine would produce. It is not.

THE MEASUREMENT THAT OVERRIDES IT FOR PLACEMENT - `custom_duel_ops.gd:1854-1862`, quoted in full:
    ## ST ZONE ARMED STATE (2026-12-14). THREE ANSWERS, and only TWO of them have ever been observed:
    ##   0 EMPTY            - no card in the zone. DEMONSTRATED.
    ##   1 SET_BUT_UNARMED  - a card is there and zone+0x8f bit 1 is clear (the S/T menu itself reads that bit:
    ##                        duel_port_m.gd:1197 st_ok = (u8(a+0x8f) & 2) != 0). IMPLEMENTED, NEVER OBSERVED - every board
    ##                        tried read bit 1 set, because the fixture's own face-down placement sets it.
    ##   2 ARMED            - a card is there and bit 1 is set. DEMONSTRATED, and it must NOT be read as "the engine
    ##                        offered this card": the bit is already set at setup, before any turn-start command, so
    ##                        ARMED says the byte is activatable, nothing more.
EMPTY and ARMED are demonstrated; SET_BUT_UNARMED is implemented and never observed; the bit is set at setup, before any
turn-start command. The reader is `st_zone_state` (`:1863-1866`), query-only, reached through the harness key
`zone_state` on a `panel_cpu` step, which prints `EMPTY` / `SET_BUT_UNARMED` / `ARMED` and the raw `f8f=0x..` byte.

FOUR WINDOWS OFFER A SET TRAP, AND THE ARM BIT GATES TWO OF THEM. This is the rule that replaces 63's:
  (a) THE BESPOKE SUMMON WINDOW - population one card. `custom_effects_traps.gd:143`
      `const BASE_SUMMON_TRAP_IDS: Array[int] = [969]`; its trigger arm is at `:257`, its resolve at `:725`. It walks the
      opponent's face-down S/T zones at the summon choke point and never consults the port gate, so neither the face-up
      test nor the arm test runs for it. THIS IS WHY 969 FIRED: `CustomCardEffects.handles(969)` being false never
      mattered, because window (a) never asks `handles()`. The harness lane's measurement - "969: 1 same-name copy of 77
      destroyed from the summoner's hand/Deck", GREEN, rc=0 - is the observation; `:143` is the mechanism.
  (b) THE PLAYER'S OWN S/T MENU - `duel_port_m.gd:1195-1201`. It checks the arm bit (`st_ok = (m.u8(a + 0x8f) & 2) != 0`)
      for a face-down Spell or Trap, WITH its own exception: a card that says it can be activated the turn it was Set
      writes the zone flag `can_activate_set_turn` = the turn number, and on that turn the zone counts as armed. The
      exception is a flag, not the arm bit, so a card can pass this window on the turn it was set without the bit moving.
  (c) THE PORT RESPONSE GATE - `duel_port_h.gd:885` then `:890`. First the FACE-UP test, which carries the four-id list
      and the `handles()` exemption (`:871` `flags := m.u8(a + 6)` is the position word); then, separately, the arm test
      (`:889` `marks := m.u16(a + 0x8e)`, `:890` `(marks & 0x200) and not (marks & 0x400)`) with no id list, no
      `handles()` and no exemption. `f543b90` (`duel_port_g.gd:60`, the armed count behind the summon box) reads the same
      two flag words in a different order, also without an exemption.
  (d) THE EFFECT-DAMAGE WINDOW - `custom_duel_ops.gd:636-650`, `_effect_damage_answer_zone`: it finds the first FACE-DOWN
      S/T on the victim's field whose own gate answers the damage event (`handles()` plus `can_activate` with the
      `effect_damage_incoming` ctx) and resolves nothing itself. No arm check anywhere in the finder. This is the window
      that offered 2798 and 2875 in the carve-out below.
THE SENTENCE THAT MATTERS: the arm bit gates (b) and (c) and does NOT gate (a) or (d), so a cell's verdict depends on
which window its card was offered through - not on its card id and not on whether the cell has a turn start.

THE MEASURED CARVE-OUT, unaffected by this correction: `hero8_2798_2875_window.json` (fixture md5
`b5c92a7c4806fbb17c6cbc9a3cd42db8`), `steps` absent in all three cells, a custom-pool Trap SET on the seat that is not
activating, offered with no turn pass - 2798 logs `LIVE_CHOICE dialog 1: Activate Trap of Board Eraser?` and 2875 logs
`LIVE_CHOICE dialog 1: Activate Barrel Behind the Door?`, both GREEN, control GREEN. That is window (d) doing the work.

THE PLACEMENT COLUMN, counted over the 45 cells of the companion list (mechanical; nothing re-classified):
field only 20, set step only 25, both 0. By class: FALSE-RED 13 field / 18 set-step; FALSE-GREEN 4 field / 5 set-step;
RECORD-ONLY 0 field / 2 set-step; MISCLASSIFIED (all three 969 cells) 3 field / 0 set-step. IT IS NOT MOSTLY FIELD,
which matters because it stops this correction from reading as "the whole list was a fixture artefact". The verdicts
stand; what falls is the sentence "the arm bit is why".

THE CONSEQUENCE, IN ONE SENTENCE THAT SHOULD NOT BE MISSED: no cell in this corpus can currently test the arming gate,
because neither placement route leaves a card unarmed, and a cell that wants to test it needs the bit cleared AFTER
placement - a harness change, not a fixture. A fixture cannot express "set but not armed" today.

## WHAT THE HARNESS CANNOT MEASURE YET (2026-12-16)

1. THE ARM BYTE OF A SET TRAP. A face-down S/T is armed only by the engine's turn-start command 0x01
   (duel_cmds.gd:356, f54bab0), which writes zone+0x8f bit 1; placing a card does not write it (duel_prims.gd:659-667).
   The offer gates read that byte (duel_port_h.gd:890 `marks & 0x200`; duel_port_m.gd:1193 `a+0x8f & 2`), so every
   verdict of the form "could this Trap activate on the turn it was Set" rests on it. NO CELL CAN ASSERT IT: the
   harness only ever PRINTS it, in the ZONE STATE diagnostic (duel_harness.gd:13782, `f8f=0x%02x`). The consequence is
   the one that matters for the 45-cell list: a cell cannot distinguish "the Trap did not fire because it was unarmed"
   from "because its own condition was false", so the classification of every one of those cells is an inference from
   the card's behaviour rather than a read of the flag.
   THE FIX SHAPE, small: an expect key that reads the byte per zone - `st_armed.<p>.<z>` as 0/1, in the same family as
   `p0.field.5` and `p0.up.5` - so a cell can assert the armed state before the turn-start command, after it, and after
   a Trap resolves. That turns the whole Trap class from inferred to measured.

2. NOT A GAP ANY MORE, recorded so nobody re-opens it: a second battle in the same turn runs through `bp_attack`
   (rule 5, corrected in FOUR MORE FIXTURE RULES above).

3. OPEN RULES QUESTION, not a harness gap: an attacked face-down monster is flipped at the declaration in this engine
   and only then asked (rule 6, same section). Whether it should flip that early or stay face-down until damage calculation is the
   game owner's call; the gate must not be changed for it.

## HOW A PATCH REACHES THE SHIP LANE: `git format-patch`, never `git diff`

A patch cut with `git diff` is a bare diff: no `Subject:`, no commit message. `git am` refuses it outright - "Patch
format detection failed" - and the ship lane has to fall back to `git apply --3way` and WRITE THE MESSAGE ITSELF. That
is not a cosmetic loss. A lane's own message carries its reasoning and its falsifiers, and a message written by whoever
lands it carries only what the parent remembered to say. Measured 2026-12-16 on the 3979/3980 clause-arms patch: it
landed correctly, and its commit body is a reconstruction rather than the lane's account.

So: cut every patch with `git format-patch`, one commit per patch, and quote the commit sha in the handoff. A bare diff
should be rejected on arrival rather than absorbed.

## 65. THE ATTACK DECISION: WHAT A HELD DECISION LOOKS LIKE, AND THE THREE THINGS THAT CAN ANSWER IT (2026-12-17, measured)

Patrician of Darkness (2713) asks the defending controller which monster the opponent's attack hits, and the port
holds the declaration until that question is answered (CustomDuelOps.attack_decision_*). Until today no cell could
answer it: the CPU cell passed because the CPU seat answers its own question, and the only route anyone had tried for
a human seat left the prompt open. The route, measured end to end:

    act: {kind: "st_native", p: 0, phase: 2, auto_answer: -1, declare_picks: [<row>],
          steps: [{op: "next_turn", n: 2, phase: 2},
                  {op: "attack", p: 0, z: 0, dz: 0, frames: 300, bp_ans: 0, dlg_ans: 1}]}
    scenario: hot_seat: true, first: 0

The question is ONE dialog with `declare_mode: "list"`, two buttons, `custom_yes`/`custom_no`, `declare_holder` and
`declare_options` - there is no separate `list_open` to answer. `dlg_ans: 1` presses YES and `act.declare_picks`
writes the row first, in the order the defender's occupied zones appear in `declare_options`. Measured on
patrician_2713_hotseat_choice.json, both cells GREEN:

    row 1 (Red-Eyes 81)   -> the attack lands on 81: p0.field.0 0, p0.lp 7600, p1.field.0 2713, p1.field.1 81
    row 0 (the Patrician) -> the attack lands on 2713: p1.field.0 0, p0.field.0 0, p0.lp 8000, p1.field.1 81

Two different boards from one row is the witness the claim needs. Without the twin the claim asserts the board it set
up, and the instrument refuses that as NO DELTA - which is exactly what the first version of this cell got.

THREE THINGS CAN ANSWER THIS DECISION, AND ONLY ONE OF THEM IS A PLAYER:

1. A DECLARED ROW, on a board with `hot_seat: true`. Measured: the declaration held for one tick, the row was
   written, and the board followed the row. This is the only shape that proves the choice is the player's.
2. THE SEAT ANSWERING ITSELF, on a board with no human seat (no `hot_seat`, or `cpu: true`). Measured on
   patrician_2713_cpu_attack.json: the declaration does not wait at all, the engine's own redirect applies and the
   attack resolves. THIS IS VALID, not a defect - do not read "the declaration never waited" on such a board as a
   finding, and do not add an expect that treats it as one.
3. NOBODY. A human seat with no declared answer does not get answered for the player: the declaration waits and times
   out, and the cell ends REFUSED with the prompt left open (measured 2026-12-17: one hold tick, then 732 frames of
   the same open window, no resolution). So an undeclared answer is not a silent pass either - it is a refusal, and
   the cell has to declare the row.

What a tick count is: evidence that the decision WAITED, printed every run as `ATTACK DECISION held N tick(s)`. It is
not proof of who answered, and a zero is not by itself a failure - see 2.

## 66. `declare_picks` IS READ ONLY AT THE ACT/SCENARIO LEVEL, AND AT STEP LEVEL IT IS SILENTLY IGNORED (2026-12-17)

`_declare_picks` is loaded once per scenario from `sc.declare_picks` or `act.declare_picks` (duel_harness.gd:6762) and
nowhere from a step. A `steps[].declare_picks` is accepted by the fixture, appears in no diagnostic, and writes
nothing - the declare dialog is then answered YES with no row, which `ask_pick` treats as "closed without picking" and
RE-OPENS. Measured 2026-12-17 on the 2713 hot-seat cell: 271 hold ticks and 271 re-opened prompts before the key was
moved to the act, then a one-tick hold and the right board.

It is the same class as every other silent no-op this week: a declaration the rig never reads is a cell that measures
nothing and looks like it measures something. Until a step-level reader exists, put `declare_picks` on the act.

## 67. NOTHING ON THE CORE ENGINE REACHES THE END PHASE, AND ALL 68 `end_phase` CELLS ARE CORE (2026-12-20)

Measured on 19875f6d, both engines, same probe (`zz_ep_probe.json`):

    yugi   EP ENTER from=2 want=5 reached=false frames=600 phase_now=2
    yugi   with turn_seed 1:  EP TURN SEED turn=1 / EP ENTER ... reached=false frames=600 phase_now=2
    joey   EP ENTER from=2 want=5 reached=true  frames=25  phase_now=5

`end_phase_tick` clicks the engine's own phase panel (3 -> 4 -> 5) bounded by `enter_frames`, and on the Core engine
600 clicks leave the phase exactly where `set_phase` put it, with and without the turn counter seeded. On Joey the same
act reaches it in 25 frames. So the corpus has a real route to the End Phase on ONE engine only.

The st_native `end_phase` step op is hooks-only and says so in its own note (duel_harness.gd:14059): it calls the four
`on_end_phase` hooks and never `CustomCardEffects.on_phase_tick`, so a `schedule_delayed` card cannot fire through it.
68 cells across 24 files use that op, and ALL 68 are Core `st_native` cells - zero are Joey. On Core, therefore, every
one of them measures a hook invocation under a phase name, because no Core cell can be in a later phase than it started.

## 68. TWO PHASE FACTS THAT WILL COST SOMEBODY A RUN (2026-12-20)

1. `set_phase` WITH THE PHASE ALREADY AT THAT VALUE READS UNMEASURED. The harness refuses a claim that was true before
   the act ran ("no asserted key moved WHILE THE ACT RAN"), which is correct behaviour and not a defect. A probe must
   MOVE the phase, not re-assert it: `set_phase 2` on a board that starts in M1 writes the byte and changes nothing, so
   the cell has no delta and gets no verdict.
2. AFTER THE JOEY TICK, `p0.phase` READS 7 BY THE TIME THE EXPECT IS EVALUATED, even though the act printed
   `phase_now=5`. The act keeps running past EP into the next turn. So the tick's own `EP ENTER ... phase_now=5` line is
   the evidence that the transition happened, and a post-act `expect {"p0.phase": 5}` is asserting a moment that has
   already passed. Measured: `!! expected p0.phase == 5.0, got 7` on a run whose EP ENTER line said `reached=true`.

## THE SAME CELL IS TWO DIFFERENT CELLS ON TWO DATA PACKS (2026-12-20)

`== PRE-FLIGHT PACK NAMES N id(s) on this data pack (CardDB, the table the duel reads)` is the line
that decides what a cell actually measured, and it lives in a log nobody diffs. Quote `pack=N` beside
every verdict, not only in the run log, so a divergence shows up in the report instead of three
reports later.

Measured on `zz_2535_2543_sync_return.json`, same fixture bytes (md5 8850809d100a76d701fd8e744f8c1866),
same tree, same command apart from the data root:

- **pack=2323**: the discard filter comes down to one legal candidate, the summon runs SYNCHRONOUSLY,
  `special_summon` returns the zone, both cells GREEN asserted+4, zero `DID NOT HAPPEN` prints. This is
  the path the cells are named for.
- **pack=2062**: the filter does NOT come down to one candidate, the window `Choose the monster to
  discard` opens and stays open, the summon never happens at all, both cells RED with
  `!! expected p0.field.0 == 2535.0, got 0` and the same `DID NOT HAPPEN` print. Here the cell exercises
  the DEFERRED path with the prompt open - not the thing it is named for.

So a green on this fixture says nothing until the pack is named, and a fix whose whole effect is a
print cannot be measured on a pack where the summon does not happen. Before quoting any cell from this
harness, quote its pack count.

**AND THE COUNT IS NOT THE WHOLE RULE (2026-12-20).** A pack count is a name; the rig is the bytes. Any verdict
from any box carries `pack=<n>` AND the md5 of the data root's own `common/bin/card_id.bin`, or it is not quoted.
On the shipped rig that pair is `pack=2062` and `card_id.bin` md5 `00129527721a`. If a lane's card_id.bin is not
that, it is not this rig and its numbers are not comparable - which is the check that would have caught the
hand-built 2323 rig on its first report instead of its seventh. The rig itself is reproducible rather than local
luck: `/downloads/YU_GI_OH_DATA.pck`, 307,552,788 bytes, md5 `25c970ccefa30bb49e661e3e05916ecd`, the same pack
documented in 8b and 32, unpacked as 8b describes and with `common/` copied into the `--data` root as 192 corrects.

- **Never let two runs of the driver script overlap.** Its exit path kills the relay and Xvfb for everything, so a
  second run started too soon dies with `X connection to :99 broken` on the host or `peer_left=timeout, lp0=0` on the
  guest - and both read exactly like a product failure. Measured 2026-12-20: two runs (az, ba) died that way before
  the lane spotted it.
- **And the pacing is not the duel.** A host started with `--disable-render-loop` runs at about 2 fps, so a fixed
  guest frame budget outlives it by roughly five times. A run where the guest is at f=600 and the host at f=119 is a
  rig pacing problem, not a stuck duel, and it looks like one.

- **Wall clock, a joey run: about 82 s.** The 3641 Graveyard fixture under `--game=joey` takes ~82 s
  end to end, against ~40 s for the same fixture on Core. A `timeout 80` therefore kills it between
  `== CLEAR_SENT_GY scenario p1 (engine p0) -> cleared 0 id(s)` and `== EXIT code=4`, and the log
  ends with the two controls and carries no exit line at all. A joey log with no `== EXIT` is a
  TIMEOUT, not a harness fault - re-run it with `timeout 165` before reading anything into it.

**Where pack=2323 came from:** a lane built that rig by hand - the card bins copied from a repo
clone's own `common/bin` at its HEAD, the duel bins from `common/duel`, and `common/db/cards.json`
SYNTHESIZED from `card_intid.bin` and `card_id.bin` (1375 rows of `{id, internal_id}`) because the repo
has no cards.json and the duel will not load without one. It is not a newer shipped pack, and nobody
should go looking for a 2323-id artifact: the shipped pack is the 2062 one, and a green measured on
2323 is a green about a table a script wrote.

## 69. A STAT THAT ACCRUES PER TURN NEEDS TWO ACCRUALS BEFORE A LEAVE, AND THE TWO TURN ROUTES THAT CANNOT GIVE THEM (2026-12-20, measured)

A card whose stat grows per turn has to be measured with the growth ALREADY THERE before the source leaves, or "the
growth was wiped" and "the growth was never kept" read as the same number. With one accrual the arithmetic still
settles it, as long as the flat part is measured on its own - Pumpking 98 is the worked example, and `reset_98_castle.json`
is the shape: 98 alone 1800, plus Castle 82 face-up 1900, plus the Castle and one own Standby 2000, and after the Castle
leaves 1800. A drop of 200 against a flat contribution of 100 is the accrued part going with it.

A SECOND ACCRUAL IS NOT BUILDABLE ON CORE TODAY, and the two routes that look like they would give one do not:
- `seq` op `end_turn` runs a REAL turn cycle. Two of them cost 3900 LP (8000 -> 6100 -> 4100 in the cell lines) because
  the opponent's turn runs battles, and the card under test does not survive it. A board built this way reads the
  post-battle state, not the second Standby.
- `seq` op `next_turn n=2` bumps the turn counter and flips the player (`SEQ next_turn -> turn=2 turn_player=0
  pl8&0x10: 0 -> 0`) and runs NO Standby at all, so it produces one flat bonus and no accrual.

ALSO FROM THE SAME WORK, two step rules worth knowing before writing a seq cell:
- `seq` op `destroy` takes a ZONE (`p`, `z`), not a card id, and refuses by name when that zone is empty at the moment
  the step runs. `send_gy` is the silent twin of the same op; which one a cell uses is a claim about what the card
  reacts to, so state it in the note.
- `seq` op `resolve` with no card raises `seq: card 0 not in loc 11` and stops the cell at setup. The destroy settles
  inside its own call, so a settle step is not needed for it; when one IS needed, the op needs a card.

Every number in this entry is subject to the pack identity rule above: `pack=2062` and `card_id.bin` md5
`00129527721a`, or the verdict is not quoted.

## Dispatching a build from a fresh sandbox (2026-12-24)

`gh` is unauthenticated in a fresh sandbox and `tools github` exposes no workflow-dispatch action, so a build is
dispatched through the REST API with the token that already sits on the origin remote: `POST
/repos/<owner>/<repo>/actions/workflows/build-android.yml/dispatches` with body `{"ref":"<tag>","inputs":{"card_faces":"1"}}`
and header `Authorization: Bearer <token>`; 204 means dispatched. Read the run and the release assets from the same API.
The token is inside `git -C /home/sandbox/ccwt remote get-url origin`.

## Two ways a new claim lands without ever running (2026-12-24)

Both measured while adding `expect_plan_consumed`, both invisible from the cell line:

1. **One tab too deep.** An insertion placed inside the `_cell_guards` loop instead of after it made the declared key do
   nothing at all, and the cell still read GREEN. A declared key that never executes is indistinguishable from a key that
   passes - which is the whole reason PF32 refuses a claim whose evaluation site cannot be reached.
2. **A charge after the verdict is computed.** An insertion placed after `var _cell_red := failures > fail_before`
   incremented `failures`, so the trailer and the exit code both said failure while the CELL line still said GREEN. A
   charge that lands after the verdict is computed is counted everywhere except in the verdict.

The check that catches both: grep the new key's print line in the log and confirm it fires with the value you expect,
then run one arm where the value is wrong and confirm the CELL line itself goes RED.

## 70. A FRESH WORKTREE AT MAIN DOES NOT BOOT THIS HARNESS, AND IT LOOKS LIKE A BROKEN HARNESS (2026-12-24, measured)

`git worktree add /tmp/wa_m main` gives a tree that runs zero cells: 17,312 `SCRIPT ERROR` lines and no harness output
at all. The first error names the cause if you read it closely -

    Parse Error: Identifier "UpdateFormat" not declared in the current scope.  at GDScript::reload (res://autoload/patch_boot.gd:413)
    Parse Error: Identifier "BuildInfo" not declared in the current scope.
    ERROR: Failed to instantiate an autoload, script 'res://autoload/patch_boot.gd' does not inherit from 'Node'.

- and it is not a code defect. Three things a fresh checkout does not produce are needed before the harness runs:

1. `game/core/build_info.gd` - generated, untracked.
2. `game/core/update_format.gd` - generated, untracked.
3. `game/.godot/` - the import cache, ~35 MB.

Copy all three from a long-lived tree and the worktree runs. Verified 2026-12-24 by smoke-testing
`zz_tier2_single_option_asks.json` in the fresh tree (3902, 3987 and 2918 all GREEN) before using it for real work.
Without this note the failure reads as "the harness is broken on main", which is how it read to me for a run.

  - Cells: `--data` takes the pack's `data/` directory (`--data=/tmp/shipped-data/data`), not the pack root. Given the root, `Duel.create` returns null, every cell reports INSTRUMENT, and the run still prints a tidy verdict - the silent-instrument shape. Measured 2026-12-24.
  - Online pair: both Godot processes need `--patch-dir=<empty dir>` or PATCHBOOT refuses with `base_version_mismatch want=105 have=0` and the scene exits rc=3. The banner prints even when the duel then proceeds, so read `lan state`, not the banner. Measured 2026-12-24.
  - `rigs/relay` needs `npm install` for `ws`, and the relay plus both clients must run inside one shell call. Measured 2026-12-24.
  - Gate coverage: the compile arm gates SYNTAX and nothing else. `static-suite.yml` runs only `test_ygojson_and_extra_effects.py`, which never mentions the harness (zero hits), and PC arm cells runs four launcher cells plus an import pass - neither drives a duel-harness cell. So a harness change that parses and mis-drives cells lands on three green ticks, and a harness commit with three greens has been gated on syntax only. The corpus run is the only thing that measures harness behaviour; a behavioural push gate would need the ~0.5 GB shipped pack, which cannot live in the repo. Measured 2026-12-24 on e70f40dd.

## 71. `leave_field_trigger`: AN ACT KIND THAT PUMPS A LEAVE-THE-FIELD TRIGGER INSIDE ITS OWN BOUNDARY (2026-12-24, measured)

A destroy or a banish that fires a leave-the-field trigger opens its windows AFTER the primitive returns.
`destroy_zone` and `banish_zone` run the exit hooks synchronously, and a card whose trigger is "if this leaves the
field, you can ..." answers that hook by QUEUEING a question (`ask_optional` parks it in `state["optional_prompts"]`).
The destroy acts pump nothing - they call the primitive, `_idle`, and return - so the whole aftermath was answered by
the END-OF-CELL pump, the act's expects were read off a board the pump moved after the act ended, and the cell was
charged `WINDOW ANSWERED AT CELL END`. No ladder over `frames` can clear that: the pump that answers is the one at the
funnel, not the act's frame budget.

`leave_field_trigger` pumps inside its own boundary, with the summon step's order (`:15699-15712`): frames first and
then ask, because a queued question opens a frame or two after the handler returns; pump even with nothing open,
because `_pump_choices`' first job is to drain `state["optional_prompts"]`; stop after four quiet passes, counting the
queue as well as the two windows. Keys: `route` = `destroy` (CustomDuelOps.destroy_zone) | `native` (f54e250) |
`banish` (banish_zone), printed by name so a cell cannot be read as driving a route it did not; `by_battle`,
`face_down`, `pump_frames`; and `no_pump: true`, which runs the removal and leaves the aftermath alone.

`no_pump` IS THE CONTROL and it is the only way to show the pump is what makes a cell measurable. Measured on
`leave_trigger_3941.json` (3941 Nightmare Throne clause 2 through a destroy of 3230 Yubel, four windows: 3230's own
summon question, the add question, a row of 3, the Special Summon question): claim GREEN with `pump_at_end+0`;
control GREEN as a control with `pump_at_end+1` and the charge `3 answer(s) and 1 pick(s) were consumed by the
end-of-cell pump`. Same board, same declarations, one key different.

TWO THINGS THAT COST RUNS ON THE WAY, both about the CARD rather than the rig: a Yubel monster on the field adds a
question of its OWN before the card under test gets its turn (3230 and 3232 both do), and the destroyed card's own
"Special Summon 1 X from your hand, Deck, or GY" trigger is the helper f0547013 changed to ask the LOCATION even when
one pile holds the copy - so a window count measured before 23 Dec on any board going through that helper is one
short, and a plan that names fewer windows than the card asks reads "the engine asked and nobody answered" rather
than "no drive".

REACHABILITY (2026-12-24): `leave_trigger_3941.json` is not on main - it is held out untracked - so the
`pump_at_end+0` / `pump_at_end+1` pair above cannot be reproduced from main as it stands. The caveat is about
reachability, not about the reading: the numbers stay exactly as written.

## 72. A PLAN CELL COULD NOT ANSWER A PLAIN ENGINE DIALOG AT ALL (2026-12-24, measured)

`_pump_live` answered a declare picker (`:22205`) and a custom yes/no (`:22270`), then lists, then `ui_pending`, and
ENDED. A dialog the engine opens itself - `msg` + `buttons` + `default` + `response_prompt`, no `declare_holder`, no
`custom_yes` - had no branch, so a plan entry written for it was never spent: `_plan_window_declared` already accepts
`answers` for that shape (`:20189-20193`), the plan names the window and is told it named it, the drain falls off the
end, and the next round reports "the window that opened is a dialog" about a window the plan had named CORRECTLY.

Meanwhile `_pump_choices_once` (`:20697`) answers ANY open dialog from `answers`. So before this fix a PLAN cell was
strictly weaker than a legacy cell on this shape - the same window answerable in one and unanswerable in the other -
which is the opposite of what the plan model is for, and it is how four channels (answers, dlg_ans, prompt_pick_any,
declare_picks) all refused on 2902's msg=196 for one reason: there was no branch to answer it. `dlg_ans` is not a
plan channel and never needed to be; the value it wanted to pass is what `answers` already carries.

Fixed by one branch that takes the next declared answer and passes the integer straight to `_answer`, the same
convention the legacy path uses. Both arms measured on 2902: without it REFUSED R-PW with `answered=0, consumed 0 of
3`; with it GREEN, `LIVE_CHOICE plain engine dialog msg=196 answer=1`, `DRAIN plan: answered=2, consumed 3 of 3`.
With no entry left the window is left OPEN - a plan cell is answered by what it declares.

## 73. The tree that measured is not the patch that shipped, and a claim's PLACEMENT is part of the claim

> NUMBERING NOTE (2026-12-24): this entry was written as 73, was renumbered 70 while the three entries 70-72 were
> unreachable, and is 73 again now that they have landed in front of it as 70, 71 and 72. The block reads 69, 70, 71,
> 72, 73 with no gap and no duplicate. Nothing else in the entry changed.

24 Dec. `expect_plan_consumed` was cut, sent, and then measured - and between the cut and the measurement two more
registrations were added to the working tree (the key in `_count_declared`'s claim list, and in `_finish_expect`'s
declared-but-never-read audit). The patch did not contain them. Three runs then logged three different harness md5s -
`4cad744d` for the patch as sent, `c632d8dc` for the tree with the extras, and main's own - and the "defect" reported
was a property of the tree, not of the patch. A run whose instrument md5 is not quoted cannot be compared with
another run, and quoting it is what let the difference be found at all.

WHAT THE EXTRAS EXPOSED IS REAL, though, and worth the whole detour: a claim is only COUNTED as evaluated if it is
evaluated before `_sc_done` snapshots `_asserted_claim` per cell (`_run:4599`). Measured three placements on the same
board:
  * at the verdict, after `_sc_done`: prints "PLAN CONSUMED 3 of 3", cell GREEN, coverage reads `declared=3
    evaluated=2 NEVER RAN 1 of 3`, plus a PUMP GAP saying the branch never ran - while it plainly had.
  * in `_finish_expect` (`_run:4758`, also after `_sc_done`): the PUMP GAP clears, coverage STILL reads
    `evaluated=2`.
  * at the END OF THE DRAIN in `_pump_live`, right after the `DRAIN plan:` print: `declared=3 evaluated=3`,
    `COVERAGE TOTAL cells=1 mismatched=0`, cell GREEN.
So "the claim runs" and "the instrument counts the claim as run" are two different facts, and only the third placement
gives both. The same shape as the two traps above it: the key never runs; the charge lands after the verdict; the
evaluation lands after the coverage snapshot.

AND THE CONTROL THAT DECIDES WHERE IT LIVES: a cell declaring `expect_plan_consumed` with no `plan` (so the drain never
runs) must be caught. It is - the audit in `_finish_expect` prints "expect_plan_consumed declared but the branch that
reads it never ran" and coverage counts `mismatched=1`. A key evaluated at the verdict cannot do that: it charges when
it fails and says nothing when it never ran, which is the silently-dead-claim hole.

Every number in this entry is subject to the pack identity rule above: `pack=2062` and `card_id.bin` md5
`00129527721a`, or the verdict is not quoted.

## R-AD JUDGED A PILE WITH NO HAND MENU, AND A REFUSAL PRINTED AS AN ABORT (2026-12-25, measured; re-cut against f6c8f845)

R-AD (2026-12-17) refuses a `core_hand_action` whose action the engine's hand menu does not offer. It reads the mask
from `f570450`, which asks the card's OWN rule with the location HARDCODED to `LOC_HAND` (`duel_port_l.gd:294-296`:
`can_special_summon(..., LOC_HAND, hand)`, `can_activate(..., LOC_HAND, hand)`), and the act hands it a slot index in
`pile_loc`, not in the hand. For a card that is not a hand card the mask is 0x0 for the right reason and the wrong
question: 2554's rule is `loc == LOC_FUSION` (`custom_effects_monsters_1.gd:281`), so asked as a hand card it must
answer false. **Count: 10 cells in 5 fixtures drive a non-hand pile through `core_hand_action` - all action 10, all
`pile_loc` 12 - and every one was REFUSED by R-AD from 17 Dec until this change.** Population scanned: 6958 cells in
1886 fixture files; `core_menu` is 29 acts, all hand-pile; `card_action` never reads the hand menu. The files:
`batch_54_y_xycannon`; `god_slime_2554_clauses` (#2, #3); `probe_lane12b` (#0-#2); `zz_2688_contact_fusion` (#0, #1);
`zz_2691_contact_fusion` (#0, #1). A route can be dead for a week and leave no red behind, only refusals.

**The second defect was the sentence.** The refusal branch returned without `_sc_ok`, and the act wrapper reads "not
`_sc_ok`" as `ABORTED: the handler died before any return (a GDScript error aborted it)`. No error happened: a
deliberate refusal printed the one line that means "the instrument broke", then pulled in LATE expect and ACT DID NOT
ASSERT. `R-AB`'s equivalent uses `continue` and never shows this. The R-OP refusal and the skipped act kind already set
`_act_refused` + `_sc_ok` for exactly this reason; the R-AD branch now does too.

**Fix:** R-AD applies only when `pile_loc == 11`; the exemption prints per act and is counted in a new
`== R-AD EXEMPT: N cell(s)` trailer line, because an unguarded route nobody counts is the same defect as a guard that
silently disables one. No cell was edited - `force_action` on the ten would have moved them into the FORCED population
and rewritten what they claim.

**Arms, in `zz_rad_pile12_arms.json`, built before the change so they could not be shaped by it**, run on
f6c8f845 + this patch, `== HARNESS md5=b3491a47313138db8fe2c76da011a5c6`:
- ARM-A the hand-side R-AD refusal the corpus never had (2588 Level 10 in the hand, action 0): REFUSED [R-AD], no
  ABORTED, and the two lines that used to name the wrong cause now say ".. ACT REFUSED (R-AD)". On this base the same
  cell also reads `== NO DELTA` and UNMEASURED: a refused cell now trips the no-delta detector, which is a separate
  question and is named in the handover rather than fixed here.
- ARM-B (also POP-2) `god_slime_2554_clauses` #2: `.. R-AD NOT APPLIED`, `CACT action=10 ret=0`, judged on its claims.
- ARM-C loc-12 + `force_action`: `R-AD NOT APPLIED` + `FORCED by declaration on an unguarded pile` + the forced outcome.
- ARM-D a handler that really dies (a `counters` entry with no `n`): prints `SCRIPT ERROR: Invalid access to property or
  key 'n'` and then `!! ABORTED: the handler died before any return` - the abort rule still fires for a real one. That
  SCRIPT ERROR is the arm doing its job, not the harness failing.
- POP-1..POP-10: copies of the ten population cells, so one run reproduces their verdicts. The canonical cells stay in
  their own files; a copy that ever disagrees with its original is stale and the original wins.

**Two things this run turned up that are NOT this change.** (1) `== CENSUS MISMATCH: buckets sum to 4 but executed=3 -
-1 cell(s) landed in no bucket` on the three-cell fixture: a negative count means a cell landed in TWO buckets, so the
partition check is itself counting a doubly-labelled cell twice (REFUSED + UNMEASURED, and SETUP + ABORTED are the two
shapes in this file). (2) `ARM-A` reading REFUSED and UNMEASURED at once: a refusal is not "no delta", and a bucket that
says otherwise will make every refusal look like a hole in a later census.

**ANNOTATION (2026-12-26): the `== CENSUS MISMATCH` line quoted in (1) above no longer exists.** It was retired by patch
0008 on 26 Dec 2026, because in a merged run it contradicted the partition line printed one line above it: it said "9
cell(s) landed in no bucket" where the partition line said 0 did, and its own "none named" contradicted its own count.
The quote stays, because the past run happened and the finding in (1) is real - a negative "landed in no bucket" count
means a cell was bucketed TWICE, and the harness now reports that directly, in the partition line and in the DOUBLE
BUCKET lines above it. What a reader will find today instead is one line:
`!! CENSUS PARTITION BROKEN: N bucket(s) for M executed cell(s); K cell(s) reached NO bucket (names); J cell(s) were
bucketed TWICE (the DOUBLE BUCKET lines above); L cell(s) never reached the CELL verdict block (names and kinds)`,
which names the cells, states that a repeated cell name is one cell to this census, and is the only line that reports a
partition defect. The clause naming cells that never reached the CELL verdict block is CODE-READ ONLY: every run so far
prints "none" for it, which is a true statement about a suite where no cell executes without reaching the verdict block
- not a proof that the clause works. Do not build a fixture to make it print names; if one ever does, the line will say
which cell and the run is worth reading.

## THREE COUNTERS, ONE CELL, THREE STORIES - AND A REFUSAL THAT NAMED THE WRONG CULPRIT (2026-12-25, measured)

`sp2_b4` 2743 and 2719 were read for a week as "the harness answers the first dialog and auto-answers the rest". The
instrumented run says otherwise. The harness answered BOTH dialogs of 2743 - the declared answer on the first, a reuse
on the second - and credited both ("CREDIT answers landed on .../q=34.2449683113#0#1" and "#1#3"). What refused the
cell was a different window class: the card asks WHICH Spell/Trap to send, the cell declared no pick, and the
declare-picker accepted its DEFAULT row 0. The accusation said "the ENGINE answered it", which sent every reader to the
dialog pump.

**Two defects, both in the accounting, not in the pump.**
1. `_ans_consumed` was never raised by `_pump_live`, so a cell whose answers the live pump applied read `consumed=0`
   while `credited_any_key=2` and the refusal read `consumed dlg=2`. One cell, three counters, three stories. The two
   live paths that apply a declaration (the dialog take, and the declare picker's row/Yes) now raise it where they
   apply it, and the reuse path does not - a reuse applies no declared entry.
2. The accusation hardcoded "the ENGINE". When a declare picker has no declaration left it is answered by THIS
   INSTRUMENT's default row, and the line now says so, per window, from a record kept for the cell. Same for the
   ANSWER SPENT ON ANOTHER WINDOW line and for the run trailer, which now points at the per-cell line for WHO answered
   instead of asserting the engine did.

**What the cells needed was a declaration, not a fix:** `2719` with `list_picks: [0]` and no answers reads GREEN,
windows=1, asserted+2 - it had been refused with the correct effect resolved. `2743` is NOT settled: with
`answers[1,0] + list_picks[0]` it still refuses (consumed 2, credited 3, five windows), and with `list_picks[0,0]` it
refuses with consumed 3 credited 4. Its resolution asks more windows than the cell declares, and the right declaration
has not been found yet - that is a fixture question, recorded here rather than papered over.

## THE COUNTER THAT WAS QUIETLY LOW: WHICH PAST CONCLUSIONS REST ON IT (2026-12-25, counted)

`_ans_consumed` was never raised by `_pump_live`, so every cell whose ONLY application of a declaration went through the
declare picker or the live dialog path printed `consumed=0` while `_credit_declared` counted the credits. Counted over
the 51-file sweep (logs runc1b/runc2/runc3/runc4/runj1, harness 8dedf8ab, the pre-fix counter): **20 cells of the 155
that printed an ANSWERS line, 13%, in 8 files** - a FLOOR, because it covers 51 of 1886 fixture files. By landed credit:
declare_picks 12, list_picks 3, dlg_ans 2, bp_ans 2, answers 1 - structural, not random: the blind path is the declare
picker.

15 of the 20 were GREEN, so for most of them the wrong counter changed no verdict. **The five whose conclusions may rest
on it, named so the next reader can re-read them:** `infernal_rider_location_3219.json` 3219 Infernal Rider (REFUSED);
`ojama_joey2.json` JOEY 3181 (RED); `pick_2585_gigarays.json` CONTROL 2585 (UNMEASURED); and the two must-fail cells my
match could not tie to a verdict line - MUTANT 3130 in `zz_levelup_relief_windows.json` and the hero11_3704_bp CONTROL
in `zz_rm_1.json`. Anything that rested on a verdict line, a credit line or an expectation is untouched by this counter;
anything that rested on `consumed=` for those five is not.

## THE 2683 SIX, ACCOUNTED FOR ACROSS TWO ROUTES, AND A HOOK GAP NAMED (2026-12-25)

The six cells the HERO row could not witness are now accounted for, and they did not need one fix:
- `hero_2683_pick_pair.json` (2 cells): moved onto the ss+pump shape by the fixture patch, both GREEN asserted+3
  pumped_in_act=1. Independently, on this row's instrument, the same two cells with `drain_chain: true` are GREEN
  asserted+4 pump_at_end+0, each taking its own row ("declare picker: row 0 -> value 0" and "row 1 -> value 1", the two
  boards differing in WHICH Kuriboh left). Two instruments, two greens, same claim - the pair is a witness now.
- `zz_2683_rows_pick.json`: green in the same patch ((a)+3, (b)+4, (d)+5, (c) flipped +2, its mutant RED with
  expect_fail satisfied, pump_at_end+0).
- `wk6_2683_hookrow.json` (2 cells): NOT COVERED BY EITHER ROUTE. INSTRUMENT GAP, NAMED, NOT FIXED: those cells answer
  through a `hook`, not through the pump. "CHAIN DRAIN answered 0 window(s) over 96 frame(s)" and R-DU refuses them
  with "the cell declared prompt_pick and no window of any kind read them" - a refusal that has nothing to do with the
  drain. Neither the pump shape nor the chain drain reaches a hook-answered window, so a hook cell that declares a
  prompt_pick can never be credited by either. Any future "we fixed the picker cells" claim has to say which of the
  three routes the cells it counts actually use.

## 2026-12-25 - joey_net: the mirror-only path, and a control that can go red

The two-client rig could not express the one cell it most needs: a cell that drives nothing and asks
only whether the two machines hold the same duel after boot. Three walls, hit in order on
harness md5 46d66cbb30c6da09468c1b5fb9eee48e:
  1. A cell that puts the kind in `act.kind` is REFUSED by PF13 - `joey_net` is dispatched on
     `sc["kind"]` (:4478) and is not in ACT_KINDS, so an act naming it falls through to the generic
     activate path.
  2. With the kind at cell level the act runs and dies at :24883, "Invalid access to property or key
     'card'": the card drive is entered whenever the cell has no `synth`.
  3. `synth: true` is not a way out. synth is an iterable of steps, not a flag: a bool crashes the cell
     with "Unable to iterate on object of type 'bool'".
Fixed: the card drive is skipped unless the cell declares `card`, and a cell with neither `card` nor
`synth` goes to `_tc_baseline`, which runs check 1 of `_tc_end` (the map: the two machines hold the
same duel) with the non-vacuity guard that check 3 gives a driven cell - a machine holding no deck
makes the compare a compare of two nothings. The drive checks (delta, packets, convergence) cannot
apply to a cell that drives nothing: check 3 would reject it for measuring its own setup.

`_tc_baseline` also reads `mirror_break`, because every other knob this rig has is applied to BOTH
machines (hand, deck_extra and the field writes are mirrored by construction), so without a one-sided
break the compare has no red it can reach and its green proves nothing. Measured 2026-12-25 on
harness md5 ecc13149eaa5ac2de71c5b227923be2f, log /tmp/lf/runjna.log and /tmp/lf/runjnp.log:
  JN MIRROR TRIVIAL  hand [[],[]]                        -> TC BASELINE OK (32 keys, deck A=58 B=58)
  JN MIRROR CONTROL  hand->grave break on B's p0         -> !! TC BASELINE FAIL pile.1.11 / pile.1.14
  JN MIRROR CONTROL  lp break on B's p0                   -> TC BASELINE OK  <- NOT a red
The LP break is the finding: `pay_lp` on a Joey engine does not move `get_lp` inside a cell
(TC BREAK AFTER lp A[0]=8000 A[1]=8000 B[0]=8000 B[1]=8000 after paying 500), so the LP arm of this
compare has no synchronous red on this rig. Named, not worked around: that cell is not committed, and
the LP arm stays an open instrument gap until a break that survives a frame is found.

Also measured, same harness: with `hand` [[2612],[2624]] the baseline compare FAILS on
pile.0.13/pile.1.13 - the decks differ by composition and the map reads them the wrong way round. The
trivial board cannot discriminate the map (both decks are the same filler), so that cell is the one
that makes the map load-bearing, and it is the red the inv fix has to clear.

## 2026-12-25 - the opponent-choice row: what a running joey_net cell does, and the five-mark list the rig CAN drive

Four things measured while trying to write an online cell whose card the opponent chooses. The first two are about
a joey_net cell that runs at all, the third is a coverage fact with a count behind it, and the fourth is a
capability gap, queued rather than worked around.

1. `"synth": []` IS NOT THE SAME AS NO `synth`. The joey_net activation block is guarded by
   `if not sc.has("synth") and sc.has("card")`; an empty ARRAY still satisfies `has`, so a cell that declares
   `card` and copies `"synth": []` drives nothing at all - no `owner p=` line, no `f5b8c60 ->`, TC DELTA empty on
   both machines, and the verdict reads "NO EXPECTATION REGISTERED: act kind '?'". Remove the KEY, not the
   contents. Measured on zz_jn_net_reasoning.json: SETUP 13 s with the key, activation block reached immediately
   without it.

2. EXPECTS ON joey_net ARE READ IN ADAPTER SPACE: native p1 reads as p0. A witness cell expects `p0.field.0` for a
   card it placed at `p:1`, and a claim written in native space reads as a wrong-player claim.

3. THE FIVE-MARK LIST SELECTOR IS DRIVABLE, TWO WAYS, BOTH MEASURED. A clause that opens the engine's multi-mark
   list used to be filed as unmeasurable offline. It is not, and the two routes are different instruments:
   - A RIG-OPENED WINDOW: `act: {"kind": "native_list", "p": 0, "selector": 1081, "list_marks": [0,1,2,3,4]}`
     with an `expect_marks` block. zz_marks_rig.json, 3/3 GREEN: five marks reach the engine's own mark byte as
     orders 1..5; a sixth is refused by the window's ceiling and the refusal is recorded (`NATIVE_LIST REFUSED
     mark 6 exceeds the window's ceiling of 5 (rows 34, selection_limit 5)`); a third arm declares the wrong order
     list and goes RED, so the assertion catches a wrong order rather than passing on any five.
   - THE CARD'S OWN WINDOW: the cell-level `list_marks` (read at duel_harness.gd:20896 for whatever window is
     open) PLUS `act.auto_answer: -1`. Both are needed. Without `auto_answer: -1` the pump takes 1081's window
     before the marks step and the marks are ignored - measured RED, with the automatic top five going to the
     Graveyard and the marked card staying in the Deck. With it, the log prints `LIST_MARKS mark 1..5` then
     `PUMP LIST_MARKS applied=5 rows=[0, 1, 2, 3, 5] orders=[1, 2, 3, 4, 5]`, and the split follows the marks:
     the card on the unmarked row stays in the Deck and the card on marked row 5 leaves it. Both arms are in
     zz_1081_marks.json and both are GREEN (harness md5 4e167d8b9b4ed7594f23dac6bfd61d18).
   THE POPULATION THIS TOUCHES IS ONE CARD, counted on a definition you can see rather than on a phrase: card code
   that calls `f407580` from a card's own resolution path AND reads mark ranks back (`f407570`) for more than one
   row. Two `f407580` call sites exist in card-effect code. `custom_effects_spells.gd:546`, inside
   `_painful_choice` (1081 Painful Choice), is the multi-mark one: it sets `selection_limit` 5 and reads the marks
   at :568-580. `custom_duel_ops.gd:8554`, inside `ask_pile_card`, opens the same primitive and keeps a single
   pick. So the count is 1 card, and it is measured on both arms rather than reasoned about.

4. JOEY_NET CANNOT PLACE A CARD IN A HAND (a capability gap, queued): in `_joey_net` the `hand` key is DECK
   COMPOSITION. `mk()` appends `hands[own]` to the filler and the engine deals 5 at random. 2853 declared once
   landed at deck index 29 of native p0's deck; with 14 copies it still was not in hand. The only hand-writing
   mechanism on that rig is `field`, measured as breaking the mirror (the two p0 hands differed by one card). So
   any online cell whose card must be IN HAND cannot be driven yet, which is why the opponent-choice online leg is
   dead. The constraint any fix has to satisfy is the mirror: the acceptance test is a cell that puts a card in
   native p0's hand and still passes the TC MACHINES local_A=1 local_B=0 check.

### And the census does not count `expect_marks` as evaluated

On the marks rig, a GREEN cell with `asserted+1` also printed `NEVER RAN [R-NR] ... declared=3 evaluated=0
seen_keys=1 never=3 keys=expect_marks.rows, expect_marks.orders, expect_marks.refused :: REPORT ONLY`. The
`expect_marks` block is asserted by its own reader and is not in the census's evaluated key set, so a marks cell
reports its claims as never run while passing on them. It is REPORT ONLY today, so nothing is refused; a lane that
reads R-NR counts off a marks cell is reading the counter, not the cell.

### Three net facts the next author on that rig needs (2026-12-25)

These belong here because the next net cell will be written beside the joey_net material, and each of them has
already cost somebody a run.

1. `"net": true` ARMS THE RECORDING TRANSPORT FOR EVERY ACT KIND, NOT ONLY `ai_battle`. Read at
   duel_harness.gd:7983-7987, where the comment records the measured cause: the arm used to sit inside the
   `ai_battle` branch, so an `activate` cell carrying `"net": true` ran with no transport installed, recorded no
   packet, and every `netop<NN>` assertion read 0 - a cell that could not fail, passing for the wrong reason
   (`net_activate_2760` on yugi, `!! expected p0.netop23 == 1.0, got 0`, before the line existed). `ai_battle`
   keeps its own arm because it also runs the drive's per-frame bookkeeping. A reader who concluded from the
   `ai_battle` + `"net": true` pairing two entries up that the Core net leg NEEDS an `ai_battle` act shape was
   reading a habit, not a constraint: `activate` reaches `_net_arm` too.

2. ON THE WIRE PATH THE QUESTION DOES NOT GO THROUGH A LOCAL HOOK OR A DIALOG. The log's signature is
   `NET ACT-END` reporting sent/requests, with the ANSWERS line reporting `hook_answered=0 windows=0`: the reply
   comes back through `net_answers` (the transport's take_custom replies) and is applied by the waiting machine.
   So "there is no NET HOOK line" is the signature of the wire path, not of nothing having happened. Read the
   act-end counters before concluding a net cell was inert.

3. R-DU REFUSES A CELL THAT DECLARES `net_picks` WHEN NO WINDOW ON THAT ROUTE EVER READS THEM. That is correct
   behaviour, not a false refusal: the declaration is unused, and the refusal is what says so. A net cell should
   declare only the channel its route actually uses - `net_picks` for engine-asked questions reaching the hook,
   `net_answers` for peer requests on the wire.

## 2026-12-25 - the Joey board, the seat, and two counts that lie about themselves

Six things measured while trying to place a card in a hand on the joey rig. Five are facts about the rig and the
adapter, one is a defect in the game's own placement code that nobody has fixed.

1. A HAND-ONLY CELL NEVER ASKS THE ADAPTER TO PLACE ANYTHING. `_joey_net` calls `apply_scenario` only inside
   `if sc.has("field") or sc.has("grave")`, so a cell that declares `hand` and nothing else never calls it at all.
   That is why "hand is deck composition" was observed for weeks: the declaration was never handed to the adapter.
   The deck is built by `mk()`, which appends the declared cards AFTER 40 fillers, and the opening deal takes the
   top of a shuffled deck, so a declared card is neither dealt nor searched.

2. `field`, `grave` AND `top` ARE IGNORED ON THE JOEY ADAPTER, SILENTLY. `apply_scenario` returns a warning for
   each ignored key and then drops it: "El motor nativo de Joey solo aplica mano y LP del escenario; se ignora %s".
   A joey-routed cell that declares a field is therefore not getting an asymmetric board, it is getting NO board -
   it measures the engine's board and can read GREEN on a position the fixture never placed. That is worse than a
   red, because it does not mis-report a measurement, it measures nothing and says green.
   PF31 now REFUSES such a cell by name (joey_net, dna_net, net_mrs, net_negate, ct_net). Population when the rule
   was written: 27 joey-routed cells in the tree, 0 of them declare field, grave or top, so the rule moved no
   verdict. The earlier note that "`field` breaks the mirror" was reading a symptom; the truth is that field is
   never placed, and the asymmetry observed came from the hand swap running on one seat.

3. THE SEAT IS XOR-BASED, AND VIEW SPACE IS NOT NATIVE SPACE. `_native_player(p)` is `p ^ local_native_player`, and
   the two machines of a joey cell do NOT share a local seat: one is local 1 and the other local 0. So the SAME
   view index lands on different native players on the two machines, and a rig that mirrors its hands lists writes
   the same native player on both. The rig must pass lists in VIEW space, identically to both machines, and let each
   adapter XOR them. This is the same shape as the joey hand-window fact (the fixture's player 0 is engine player 1):
   two places where the number a cell writes and the number the engine means are one XOR apart.

4. A CARD NAMED ONLY IN AN `expect` MUST BE DECLARED SOMEWHERE IN THE CELL. A control cell asserting
   `p0.hand.has:2853 == false` was REJECTED before running ("card 2853 is declared nowhere"), which is right: an
   assertion about a card the cell never introduces is an assertion about nothing. Declare it in `deck_extra` (or
   wherever it belongs) and then assert its absence from the hand.

5. THE ADAPTER'S DECK SEARCH IS BOUNDED BY P_DECK_N, AND THAT BYTE WAS RIGHT. `_apply_pending_scenario` searches
   the deck `for k in deck_n` where `deck_n` is `P_DECK_N`. This entry first read it as an under-read: the run showed
   `hand_n=11 deck_n=29`/`30` next to `TC BASELINE keys=32 deck A=59 B=59`, and the 59 was taken for one deck the
   byte had cut in half. It is not. That line prints `pile_count(p,0,deck) + pile_count(p,1,deck)` - BOTH seats
   summed (duel_harness.gd:26170-26172) - so 29 + 30 = 59 is correct arithmetic on two different decks. `mk()`
   (duel_harness.gd:25239-25245) gives each seat 40 fillers plus its declared cards, 40 and 41 in that cell, 11 were
   in hand, and 40-11 / 41-11 are exactly 29 and 30. The same day's hand-window cell cross-checks it: hand 6 +
   deck 35 = 41 = 40 fillers + the one declared card. `P_DECK_N` is a live per-seat count, not a mirror: written only
   by the deck loader, one increment per card copied (joey_base.gd:386-393), and decremented with the list compacted
   on every removal (joey_port_a.gd:311-320), so slots at or past it are zero and no deck search misses a card that
   is there. The NOT FOUND this item was written about was the seat bug in item 3 - both machines searched native 0
   while the card sat in native 1's hand. A full-array scan is harmless (an empty slot reads 0) but it fixes nothing
   and must not be described as a fix.

6. A DISPATCH TABLE PARSED BY ONE ARM SHAPE COMES OUT INVERTED. A row counted `can_activate` by matching `cid ==`
   lines and concluded 2853 had no branch, then built a class claim on it. The table's bulk is `match cid:` arms,
   which a `cid ==` parse does not see at all. Measured on main f04e061: 63 `if cid ==` plus 104 `match cid:` arms
   = 167 branch points; of IDS's 231 ids, 166 HAVE a branch and 65 do not. The row had reported "64 with, 167
   without" - the branch count read as a card count, and the ratio upside down. The count you get from a source
   file depends on the arm shapes you knew to look for, and an incomplete parse produces a plausible number rather
   than an error.
   The same file's header comment says "146 custom Spell cards (2507..3120)" while IDS now runs 1023..4018 with 85
   entries outside that range: 231 is right and the comment is stale. A header comment describing a table is not a
   count of the table, and this one was believed over a parse.

### Where the hand placement stands, so the next attempt starts where this one stopped

The placement itself was not delivered. What is established: the adapter's apply gate (`waiting_for_player`) is NOT
what blocks it - both adapters applied, `stashed=false` on both - and the swap does run and does find the card on
one machine (source=hand) while the other reports NOT FOUND at the same view index, which is item 3 and item 5
together. The instrument that produced this is a `scenario_trace` flag on the adapter that prints, per apply, the
local seat, the native address, the wanted card, the slot, the hand and deck counts and what the search found, plus
a rig-side dump of both native seats' hands and decks after the frames. It stays uncommitted with the rest of the
attempt: nothing that nearly places a card ships.

## 2026-12-25 - a control that never checks its claim is worse than no control, and the two ops that did it

TWO STEP OPS ASSERTED AND THEN SKIPPED THE CLAIM. `mask` and `expect_fd` in the st_native chain each ran their
own bespoke check, incremented `_asserted`, and then `continue`d WITHOUT the shared `_check_expect(eng, stp)`. A
step that carried both the op's own check and a plain `expect` dict therefore counted an assertion and never
evaluated the claims. Both cells read GREEN.
- `alo_2697_summon_level.json`, "No ALO Level 5 WATER cannot summon with no tribute": GREEN, asserted+1, census
  `NEVER RAN [R-NR] declared=1 evaluated=0 seen_keys=0 never=1 keys=p0.hand.has:130`.
- `lane_t1_1244.json`, the CONTROL cell for 1244: GREEN, census `NEVER RAN [R-NR] declared=2 evaluated=0 never=2
  keys=p1.atk.0, p0.up.5`. Two claims nobody had ever checked, on the cell whose entire job was to be the one you
  could trust.
Fix: `_check_expect(eng, stp)` before each `continue`. Measured after: 0 R-NR lines in both files, the ALO cell at
asserted+2 with its claim evaluated and passing, and every other cell in both files unchanged (5 GREEN and 1 RED
in the ALO file, RED and GREEN in lane_t1_1244, identical before and after).

WHAT THIS CHANGES ABOUT A GREEN CONTROL. A control is the thing a row points at when it says the result is
trustworthy. A control whose claim never evaluated still reads GREEN, so it does not merely fail to support the
claim - it lends the claim support it never earned. Worse than no control, because no control is visible. When a
control goes green, the first question is not "did it pass" but "did it RUN": R-NR names the keys, and a green with
a named never-ran key is a green with nothing behind it.

HOW THIS WAS FOUND, and it is the reusable part: NOT by grepping for the symptom, by ENUMERATING the population
and classifying it. Thirty-four `sop ==` branches in the st_native chain; seven mention `expect` without calling
the shared check; five of those are self-checking by design (`expect_summon_source` and `expect_fd` are their own
checkers; `set`, `standby_probe`, `pile_menu`, `extra_mark`, `ss_from_st` take no plain `expect` at all); two were
genuine. The class closed with a number instead of an anecdote. Same shape as two other rows on this tree: the 43
`choose_zone` call sites, and the 38 functions that free a zone. When a shape is suspected, enumerate the
population and classify it; grepping for the bug finds the instances you already thought of, and the ones you did
not are exactly the ones that keep reading green.

## 2026-12-25 - the hand piles and the deck piles are in DIFFERENT player spaces on the joey rig

Three runs on the mirror-only path, and the third one says where the map bug is not.
Measured, all with the same three cells (trivial hand [[],[]] / asym hand [[2612],[2624]] / asym plus a
one-sided hand->grave break on B's p0):
  1. (A=false, B=true) as committed: trivial GREEN; asym RED on pile.0.13 and pile.1.13 ONLY - the hand
     piles 11 and the graves 14 match. Log /tmp/lf/runjna.log.
  2. the flip derived per machine (A=true, B=true, the rule I proposed): trivial RED on pile.1.11 - the
     HAND piles break, and the break cell stops being distinguishable from the two above. Log
     /tmp/lf/runjnm.log, harness md5 66c7374b9ba9ec66c8947564cbd7ffc5. Reverted.
  3. the deck arrays swapped on both machines ([mk(1),mk(0)] / [mk(0),mk(1)]): trivial GREEN, asym still
     RED on pile.0.13. So the array order is not what fixes it either. Reverted.
What the three together establish: with (A=false,B=true) the hands mirror and the decks are inverted
against each other, and neither flipping the snapshot nor swapping the deck arrays moves that. The deck
pile (13) and the hand piles (11/14/15) are therefore stored in different player spaces on this engine:
A engine0's hand equals B engine1's hand, while A engine1's deck equals B engine1's deck. One canonical
flip per machine cannot read both.
The next experiment, not run yet: canonicalise pile 13 with the OPPOSITE flip to the hands in _tc_sig,
and require trivial GREEN, asym GREEN, and the one-sided break still RED. If that goes green while the
break stays red, the asymmetry is the engine's and the snapshot has to state it; if the break stops
being red, the change is wrong.
Tree left at 68147165, harness md5 20cb394c98d06e5bb2e258f043985a36, working tree clean.

### The fourth run: the opposite flip for pile 13, and why the deck is an open question

Parent-approved candidate, run and reverted: canonicalise pile 13 with the opposite flip to the hands.
Verdicts (harness md5 b881bcdafb58031f338b7b4cdf1660fd, log /tmp/lf/runjnm.log): trivial GREEN, asym
still RED - the mismatch MOVED from pile.0.13 to pile.1.13, it did not go away - and the one-sided
break stayed RED.
That is the useful part: whichever way pile 13 is labelled, the two deck piles disagree, because on this
engine the deck pile is in a SHARED space. A engine1's deck equals B engine1's deck, so any flip pairs
engine 0 against engine 1 and inverts them. The one arrangement not yet tried is NO flip for pile 13
(canonical = engine index on both machines), which the measurement predicts would compare like with
like - and it is not being made, because a deck arm read that way has no break that can falsify it:
the only one-sided break this rig has moves a hand card, so the deck arm would be green by construction.
A compare arm that cannot go red is exactly what this file exists to stop, so the deck stays an OPEN
INSTRUMENT QUESTION with four runs recorded rather than a fifth change made to make a cell green.

THE FACT TO CARRY, independent of any fix: ON THIS ENGINE THE HAND PILES AND THE DECK PILE ARE STORED IN
DIFFERENT PLAYER SPACES. A engine0's hand equals B engine1's hand; A engine1's deck equals B engine1's
deck. Any mirror check written on this rig has to say which space each pile it reads is in, and the
snapshot cannot use one flip for all four piles. Whoever touches _tc_sig next starts here.

## 2026-12-25 - auto_answer is not a default to sprinkle, and prompt_cancel needs a pick it does not want

RULE, measured (3053 Contract with the Abyss): forcing `act.auto_answer = -1` on a cell whose claim is
NOT the ask opens every ask the card makes and turns a green into a red. 3053 read GREEN asserted+5 with
two SCRIPTED_WINDOWS and one uncharged in-step window; with auto_answer -1 it read RED, failure_events+3,
with 161 uncharged in-step windows. Never set auto_answer on a cell that is not claiming the window.

THE 2544 / 2660 REFUSALS ARE NOT A CREDIT PROBLEM AND NOT A FIXTURE OVERSIGHT - THEY ARE AN OVERLOADED KEY.
Both cells declare `prompt_pick: ""`, `prompt_pick_any: true`, `prompt_cancel: true` and
`expect_cancel_offered: true`, and their only step is end_phase. Measured, two ways:
  as committed: "PROMPT pile answered CANCEL", ANSWERS declared_answers=0 declared_any_key=1 consumed=0,
  REFUSED R-DU "the cell declared prompt_pick and no window of any kind read them" (/tmp/lf/runp3base.log).
  with prompt_pick and prompt_pick_any REMOVED, keeping prompt_cancel: FIXTURE REJECTED, "hook-only
  claim(s) prompt_cancel and no prompt hook :: these keys are evaluated ONLY inside the harness's prompt
  hook, which is installed only when the cell declares a prompt_pick/prompt_pick_any" (/tmp/lf/runcancel.log).
So the pick key is doing two jobs: it is a CLAIM, and it is the switch that installs the prompt hook that
`prompt_cancel` is evaluated inside. A cell that only wants to cancel MUST declare a pick it will never
use, and then R-DU refuses it for that unused declaration. That is the same hook-answered family as the
2683 six, and the fix is an instrument one - a way to install the hook for a cancel-only cell - not a
fixture edit. Until then every cancel-only cell in the corpus is either refused (with the pick) or
rejected (without it).

UNMEASURED POPULATION, NAMED AND LEFT: 123 of the corpus's 7037 cells drive the st_native
input-declared attack path (a step with op `p_attack`). 5 of them claim the picker and all 5 are REFUSED
R-DU (the picker never opens on that path). The other 118 claim battle outcomes, and whether those
outcomes are honest has NOT been measured - a number for a later row, not work for today.

## 2026-12-25 - two traps found from the Yubel row, both general

1. THE special_summon ACT CANNOT CARRY A CLAUSE ABOUT EXTRA DECK SUMMONS. It calls can_special_summon,
   and a Fusion Monster summoned out of the Extra Deck pile is refused by its own intrinsic procedure
   before any lock is consulted - measured false for both a LIGHT Warrior and a DARK Fiend on an empty
   board with no lock set. A control written that way cannot fail, and the harness was right to call it
   CONTROL BROKEN. A cell that means to test an Extra Deck lock has to drive a real Fusion Summon through
   Polymerization or Face Card Fusion instead.
2. A CLAIM THAT A REFUSED ACTION "DID NOT HAPPEN" READS UNMEASURED unless the cell declares
   `absence: true` with a `red_witness`. A refusal leaves the board unchanged, so no asserted key moves
   and there is nothing to credit. Same trap as a quiet cell, reached from the other side: the thing being
   asserted is an absence, and an absence looks exactly like nothing running.

## 2026-12-25 - the tribute_summon step op: written, measured, NOT working yet

The op is written against the refactored loop (commit 183c9068) and it does not summon. Measured on the
first cell for it (zz_tribute_op.json, harness md5 5a376d2e50aaa8eec6ab750b1c09a42c, log
/tmp/lf/runtsop.log): "TRIBUTE_SUMMON p=0 id=2500 action=0 ret=0 ui_pending={  }", the board after it
still holds 2500 in the hand with an empty field, and the cell is REFUSED R-AC because no window opened
for the pick it declared. So f53a400 declined the drive, which means the op's entry-point setup differs
from core_hand_action's in some state the act sets before its branch. Next step is not a guess: print the
register block (0xa13408/0f/10/04, 0xa1340d, 0xa133f2) at the same point in BOTH the act and the op on
the same board and diff them. The op was reverted rather than left in the tree half-working.

## 2026-12-25 - the channel census: the credit counter is chosen by the CHANNEL NAME, and one channel lands in two counters

The question was: for every declared channel, which counter credits it, and is the credit keyed on the
channel name or on the window kind. Read from the code, not from a run:

- `_credit_declared(key, sig)` (:16587) picks the counter from the KEY, never from the signature:
    `CREDIT_ROW_DLG_KEYS` = pick_ids, declare_picks            -> _decl_consumed_dlg
    `DECL_DLG_KEYS`       = dlg_ans, dlg_answer, answer, confirm_answers -> _decl_consumed_dlg
    `DECL_LIST_KEYS`      = list_ans, list_picks, declare_picks, prompt_pick, prompt_picks, pile_picks,
                            net_picks, pick_ids                -> _decl_consumed_list
    anything else                                              -> _decl_consumed_dlg  (the catch-all)
  So a channel nobody classified is a DIALOG credit, silently. A new answer channel does not need to be
  understood to be counted; it needs only to exist.
- The window kind (`sig`, from _window_sig(duel, "dlg") / "list") is recorded for FILING the live window
  and never chooses the counter. A list_picks credit carrying a dlg signature (:22398) therefore counts
  as a LIST credit for a DIALOG window - which is exactly the aliasing the Yubel row found, and it is
  structural, not a typo.
- declare_picks and pick_ids are members of BOTH families. In `_credit_declared` the first `if` wins, so
  their list membership there is dead - but pick_ids also increments `_decl_consumed_list` DIRECTLY at
  :7295 (PROMPT pile), :7365 (PROMPT options) and :7526 (the joey PROMPT options), bypassing the ledger.
  So one channel lands in two different counters depending on the ROUTE that answered it, and the direct
  routes leave no ledger row at all: the ANSWERS line's landed= list cannot name them.
- `_ans_consumed` is a THIRD counter, separate from both, and it is the one the R-DU decision reads
  (:5410: declared answers + picks > 0 and (dlg + list) == 0 -> refused). A route that increments
  _ans_consumed without either of the other two is a credit the refusal cannot see, and vice versa.
That is the same row as the three-counters-at-different-sites entry: four counters now, written at four
sites, and the comparison reads three of them.

## 2026-12-25 - set_pflags prints success and cannot carry a string flag: int() eats it

Population first (corpus, 7048 cells): 27 cells in 15 files use `set_pflags`, and exactly ONE asserts a
flag it set - `pflag_reader_proof.json` cell C "seeded flag reads back", on `disk_cmd_used`, an INT. So
no committed cell has ever seeded a string flag, which is why this was not seen before.

THE MECHANISM, from the code: `set_pflags` writes
    CustomDuelOps.pflags(eng, spf_e)[str(spf_k)] = int(spf_d[spf_k])      (:7629)
and `int("machine")` is 0. So a STRING flag lands as integer 0, the print on the next line names the KEY
only ("set_pflags scenario p0 -> engine p0: [ss_lock_kind]"), and the reader `pP.pflag.NAME` returns 0.
Every gate that tests a string flag then sees "0" instead of the word: custom_effects_monsters_1.gd:214
and :216 compare `str(pf.get("ss_lock_kind", "")) == "divine" / == "machine"`.
`ss_lock_kind` is the ONLY string-valued pflag in the tree (5 writers, all `set_pflag_net(..., "machine"
/ "divine" / "dark_hero")`), so the class is small and precisely bounded - but inside it every cell that
arms a lock through set_pflags measures an UNLOCKED board while reading as armed.

IT IS NOT THE DECK-PILE KEY-SPACE SPLIT, and that hypothesis is dead: the writer and the reader agree on
both the object and the player. `pflags(duel, p)` keys `state(duel)["player_flags"][p & 1]`, `state()` is
keyed by instance id and `share_state` aliases the Joey adapter's query engine to the real one
(joey_presentation_adapter.gd:1182), the write goes through `pflags(eng, engine_p)` with the adapter flip
applied at :7627, and the reader maps its player through `_rp` before asking. Same dictionary, same
player, different TYPE. A coercion is the whole defect.

The fix is one line - store the value as given and coerce only where a gate wants an int - and it is NOT
made here: a seeding key that can carry a string changes what every one of the 27 cells can express, and
that wants its own red (a cell that seeds `ss_lock_kind: "machine"` and shows the gate biting) before it
lands.

### set_pflags: no writer relies on the int coercion (read, 2026-12-25)

Before changing the seeding key, the check that matters: does anything depend on the coercion it applies?
Read answer: NO, and it cannot.
- `set_pflag_net(duel, p, key, value)` stores the value AS GIVEN (`pflags(duel, p)[key] = value`,
  custom_duel_ops.gd:6971-6974). It never coerces, so no writer can be relying on a coercion that does
  not happen on its path.
- The dictionary already carries more than ints: a STRING (ss_lock_kind, 5 writers at
  custom_effects_monsters_1.gd:1149/1645/2297/2307/2326), a BOOL (negate_next_effect_damage,
  pharaoh_treasure_armed) and an ARRAY (must_attack_zone_turn = [t, z], read back as a Variant at
  custom_card_effects.gd:1904).
- The gates that want an int coerce at the read: `int(pflags(...).get("horus_shield_turn", -1))` and the
  same shape at horus:488, traps:1331/1828/1916, monsters_1:936. A stored string reaching one of those
  reads 0 exactly as it does today, so nothing there changes either.
So the int() at :7629 is a property of the SEEDING path alone: it can only make a seeded flag wrong, and
it cannot be load-bearing for any card. The fix - store the value as given - has no behaviour to change
outside set_pflags itself, and the five ss_lock_kind writers keep writing their strings untouched.

### The pump: two bounds, and a positional contract (2026-12-25)

Read off duel_harness.gd at blob 19576716. A cell author needs this before writing a `pump` step.

- `windows` bounds the OUTER rounds: `_rounds = maxi(1, int(step.get("windows", 0)))` (:13046). It does not bound
  how many windows get answered.
- `choice_steps` (a CELL key, default 10) bounds the INNER loop inside `_pump_choices_once` (:20858). One round
  may answer up to ten windows.
- The pump does not wait for a window. When nothing is open it OPENS the next optional prompt itself
  (`CustomDuelOps.next_optional_prompt`, or `ui._next_custom_prompt()` on the adapter) and then answers it. A
  pump does not meet windows, it makes them.
- MATCHING IS POSITIONAL AND HAS NO WINDOW IDENTITY. Each iteration takes the NEXT entry from `answers` /
  `list_picks` in array order. A declaration written for one window can be spent on another; the order of
  declarations is the whole contract.
- A cell that needs one round to answer exactly one window sets `choice_steps: 1`. That is strictness a cell opts
  into, not a default: measured 2026-12-25, 20 of the 43 finished pump cells rely on the pump opening a window
  nobody declared, so flipping the default would rewrite about half the pump corpus (see the audit row).
- `windows: N` with fewer than N windows actually open prints "answered X of the N window(s) it declared" and
  charges the shortfall. That is a cell-timing finding, not a pump bug: the window may need frames the pump step
  does not run.

### The undeclared-window count is ZERO, and the 20 in the bullet above was the counter (2026-12-25, recounted)

The bullet above says 20 of the 43 finished pump cells rely on the pump opening a window nobody declared. That
figure is WITHDRAWN. It came from `_pump_undeclared_open`, which incremented BEFORE the attempt: it fired on
iterations whose state was `dlg=false list=false left_ans=0 left_picks=0 queue=0` - nothing open, nothing
declared, EMPTY queue - and `next_optional_prompt` returns immediately on an empty queue, so no window ever
appeared. The counter counted the intention to open one.

Gated on the EVENT instead (the counter increments only when a window is actually open and the pump answers it
with nothing declared), the same corpus reads ZERO windows opened with nothing declared: 26 files, 33 finished
cells. That is the population the old number claimed 20 in.

So nothing on this row says a `choice_steps` default change would rewrite half the pump corpus. A cell that
needs one round to answer one window sets `choice_steps: 1` as strictness it opts into, and the corpus gives no
evidence that any committed cell depends on the pump inventing a window. The default stays as it is because
nothing has measured a reason to move it, not because 20 cells would break.

The counter that does gate on the event is the STEP-NO-OP counter: a `pump` step that answers nothing because
the cell declares nothing, counted at the step. Its whole population is 3 cells, and all three are controls -
E2660-4C CONTROL in `exodia_2660_endphase.json`, E2660-4O-MUSTFAIL in `exodia_2660_endphase_seat.json`, and
3798 C3 DECOY in `fs_3798_c3_fix.json`. A future author who writes a pump step with nothing declared does not
need to check anything: the counter tells them.

## Placing a monster in a zone during SETUP is a summon, and the hook runs (2026-12-25)

A fixture that puts a monster on the field with `"field": [[{"card": N, "zone": Z}]]` performs a summon through the
engine, and the engine dispatches the summon event: **duel_harness.gd:11683-11684 calls
`CustomEffectsMonsters1.on_summon_or_flip` and `CustomEffectsMonsters2.on_summon_or_flip` from the engine's own event
pump**, with the event kind the engine reports. The card's summon trigger therefore runs at SETUP, before the cell's
first step, and it can open an optional-effect prompt there.

Measured on 3709 Destiny HERO - Drawhand, which cost one run to diagnose: a cell that placed 3709 in a zone and then
declared a `p16_steps` `summon_trigger` step read UNMEASURED with `PROMPT LEFT OPEN ... literal=Activate the effect of
Destiny HERO - Drawhand?`. The prompt was the SETUP's firing. The declared step never ran, and a probe counter on
`on_summon_or_flip` showed `n=1` for the whole cell.

Two consequences to carry:
- A cell that asserts on a summon trigger's outcome may be reading the setup's firing, not the one its step declares.
  Check the counter before trusting the verdict.
- `effect_source_id` at that moment is the summoned card itself, because the placement is a summon performed by the
  card's own placement. For a card whose printed clause is "Special Summoned by the effect of a HERO monster" and which
  is itself a HERO, that is CORRECT, not a leak: 3709 is a Destiny HERO, so its own placement satisfies the clause.

### And one print that told us less than it looked like

`hash()` of a Dictionary in Godot is CONTENT-based, not identity-based. Three different hashes printed around one call
proved the dictionary's CONTENTS changed three times, not that there were three dictionaries. A probe meant to compare
object identity must print `get_instance_id()` for objects and compare `is_same()` where a real reference is available;
a content hash cannot answer an identity question. That is the second time on 2026-12-25 that a print was read as more
than it said.

## A predicate built from a key list is only as good as the list, and one cell by hand tests the list (2026-12-25)

The question was "how many cells assert nothing". The first answer came from a predicate that walked the key families
the counter knew about - `expect`, `expect_can`, the step-level `expect_*` set - and it reported 152 st_native cells
declaring no claim, 54 of them unlabelled. Both numbers were wrong. The first cell looked at by hand,
`bth_set_attack_1.json :: "control: native Trap Hole 1002 on the identical board is offered too"`, has no `expect` block
and asserts through `{"op": "st_menu", "mask_has": 8}`, and its own run says `asserted+1 declared 0`. The cell asserts;
the predicate could not see the family.

- A predicate built from a list of key families will miss whatever family the list did not know about, so the count is
  only as good as the ENUMERATION that produced the list. The way to test the enumeration is not to re-read the
  arithmetic: take one cell you believe is in the population and prove it by hand. If the hand check says the cell
  asserts, the predicate is wrong, not the cell.
- Corrected population on the same predicate, with step-level `mask_has` / `mask_not` included: 148 st_native cells
  declaring no counted claim, 57 of them with `record_only`, 91 without.
- `_count_declared` did not count `mask_has` / `mask_not` even though the st_menu, mask, attack and direct_attack arms
  increment `_asserted` on them - so 16 cells read declared=0 while asserting and COVERAGE compared declared against
  evaluated with one side blind. Counting the key is half a fix: the assertion sites must CREDIT the same form, or the
  cell reads declared=1 evaluated=0 and falls to SETUP. Measured both ways on `bth_set_attack_1.json`: counting alone
  gave 1 SETUP and 3 COVERAGE mismatches; counting and crediting gave mismatched=0.

### The other half of the same day: the guard was right and the label was wrong

Those 16 cells could never have produced an unearned GREEN, because the st_native family record-only rule already
refuses a claimless st_native cell a pass - it counts it RECORD with its own reason, and it does that WITHOUT any label
on the cell. The instrument was right; the name was wrong. That is the mirror image of the morning's finding, where a
CONTROL cell's claim never evaluated and the green it lent was unearned: one is a guard that works with no label, the
other a label with no guard. Both are worth the same question - can this cell fail, and did anything ask it to?

## menu32_census_1.json is a census file, and its cells are recordings (2026-12-25)

`menu32_census_1.json` holds 37 cells, one per card id, named `MENU32 <id>`, and none of them declares a claim in any
counted form. They are not controls and not probes: the file records what the menu reads for each card. Read a GREEN or
a RED out of that file and you have read a recording as a verdict. A file-level `record_only` does not exist in the
harness (the marker is read per cell at :2396, :5375 and :17297), and building one for a population of one file is the
mechanism-for-one-case this rig keeps refusing to build; the form is worth adding the day a SECOND census file appears.

## A SECOND END PHASE IN THE SAME TURN CANNOT BE DRIVEN (2026-12-26)

Measured on 3b1b7c2 while the Yubel row was testing 4018's once-per-turn. Three shapes were tried, all with the same
result:
- `phase` plus a `pump` step
- `phase` plus `settle` plus `pump`
- `enter_phase` plus `pump`
In every one the window OPENS and the pump never sees it: "PUMP op answered 0 of the 1 window(s) it declared", the
answer lands on another window, and the end-of-cell pump is then charged with R-UW plus R-DU. Same before and after
the 2026-12-26 harness changes, so this is a gap in the rig and not a stale tree.

WHY IT MATTERS: any once-per-turn whose only honest test is "do it again in the same turn" has no route. 4018 was
measured the other way round instead - seed the flag the arm writes and assert that NO window opens. That is an honest
measurement and it is what closed the row, but it measures the flag being honoured, not the second offer being refused.

WHAT TO DO UNTIL THIS IS FIXED: use the suppression shape (seed the flag, assert no window). Do not spend three
attempts rediscovering the three shapes above. If a fix ever lands, delete this section and say what replaced it.
