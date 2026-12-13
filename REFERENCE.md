# REFERENCE: lessons learned from the testing tools and bugs

Home for what went wrong in testing and how it was handled. Add new lessons here. The duel harness lives in
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/`. The `--control`, `--strict` and trailer features below
need the unified-expect harness change; until it is merged they are not in the harness.

# Duel harness lessons (read before trusting a card test)

Mistakes and traps met while improving the harness. Each entry says how it was found, what was done, and
how sure we are. Labels: **executed** = seen in a real headless run; **code-read** = read in source only;
**reported** = told to the writer by someone else and not reproduced by the writer.

## A. Found and fixed by the unified-expect work (all executed)

1. **Scenarios that passed without asserting anything.** A scenario with no `expect` (or whose handler
   `return`ed before calling `_check_expect`) printed state and counted as run, never as failed. Found by
   listing scenarios whose handler path had no check: in `redeyes.json` 6 of 16, in `core_regression.json` 5 of 31
   (`cyberjar_flip`, `axe_feralimp`, `axe_elf`, `axe_redeyes`, `axe_gsos`). Fix: end-of-scenario LATE check,
   `UNASSERTED` list in the trailer, `--strict` makes them fail. A direct-handler call with no assert is never a PASS.
2. **expect_can was not counted.** Five "should not activate" scenarios only had `expect_can`, checked inline and
   uncounted. Fix: `_check_bool` at every `expect_can` site (joey ctx, special_summon, seq, main path).
3. **Unknown query results.** A query the harness cannot answer returns null. Compare-by-string let some of those
   pass or fail by accident. Fix: null counts as a failure with the query shown. A malformed query path (too few
   dot parts) still errors in GDScript; keep keys to the forms in README.
4. **False controls.** A check that can never fail proves nothing. `--control` flips each passing expect
   (bool negated, number +1, else a marker string) and requires the same evaluator to reject it; accepting it is a
   CONTROL HOLE and fails the run. First version also flipped expects that already failed, which comes out true and
   gave a fake hole; now only passing expects are flipped. Every new capability needs a `false_control` scenario
   that must fail plus a good scenario that must pass (`unify_selftest.json`).
5. **Hand count in fixtures.** `hand [81,81]` gives `p0.hand.count` 6 because the opening draw is added. Assert
   `hand.has:<id>` instead of exact counts unless you control the draw.
6. **Trailer.** Always read the last `== TRAILER` line: executed, asserted, unasserted, late, controls, caught,
   holes, native_net_unsupported, failed. A run with `asserted=0` is not evidence.
7. **dna_net / net_mrs are not unified.** They use their own internal PASS/FAIL. They are listed as NATIVE-NET in
   the trailer, with no control and not counted as asserted. (Listing path executed in code; these scenarios were not run.)

## B. Environment traps (executed)

8. **SCRIPT ERROR / Parse Error spam on first run** (`Could not find type "Layout"`, autoloads failing, thousands of
   `_screen_host` lines, run hangs until timeout). Cause: no global class cache in a fresh checkout. Fix: run once
   `godot --headless --editor --quit --path game` and then run the harness. With the cache the run printed 0 SCRIPT ERROR lines.
9. **Slow runs.** About 5 to 7 s per scenario on one core; a 31-scenario file does not fit a 2-minute tool limit.
   Split into slices of ~6 scenarios (write subset JSON files; `--scenarios=` accepts an absolute path) and run them one
   per command. Background jobs do not survive the end of a tool call.
10. **Data.** The harness needs the extracted pack (`common/bin/*.bin`, `common/duel/yugi_image.bin`). Extract the
    `.pck` with `ProjectSettings.load_resource_pack` and copy files out; point `--data` at the `data` folder.

## C. Patches whose base blobs are missing (executed)

11. The p16 and effon patches carry `index` lines against blobs `cba1429` and `58a911f` (results `2f62d9b`,
    `67ce9b0`). None exist in the repo, all remote branches fetched. Baseline `2879fe6` has harness blob `7ecc914`.
    `git apply --check` fails at hunk context (line 606 and 1388). They came from an unpublished local tree. Rule:
    before relying on a patch, run `git cat-file -t <base blob>` and `git apply --check` on the baseline; if either
    fails, regenerate the change against the baseline instead of forcing it. Do not trust author metadata in a
    patch as proof of origin.
12. Known baseline failures seen by the slice run (code-read equal to baseline logic, not run on baseline):
    "Level Up AD3->AD5" (expected can_activate true, got false) and "Obelisk effect only 2 monsters" (expected false,
    got true). Report them; do not hide them by editing the expectation.

## D. Items reported by other agents (not reproduced by this writer)

Everything in this section was relayed from other builders' reports. Treat each as reported, not executed here.

- **CPU direct attack LP loss: fixture artifact, not a defect.** The CPU direct-attacks with the fixture's own
  monster, so the damage equals that attacker's ATK. (reported by builder 4)
- **Exodia 2660 "hang": instant win, not a bug.** The duel ended by the win condition. (reported)
- **Silent Swordsman: not a bug.** The user's own deck had no LV5 monster, so the effect had nothing to search. (reported)
- **650 Kunai with Chain: open, needs a card-side verdict.** In the attack-declaration window it resolves nothing
  (empty target at 0xa16084, no +500, stays face-up) but resolves fine on main-phase activation. Reproduced
  unpatched by builder 5. (reported)
- **Battle dialog does not reopen after a main-phase 650 resolution.** Uninvestigated. (reported)
- **950 Time Machine: open.** It never gets its trigger window after battle destruction. (reported by builder 5)
- **Name helper conflict.** Builder 3's `idname` query and builder 4's `_name_of` clash; a known consolidation
  conflict to settle when patches are merged. Code-read by this writer: `_id` resolves English names of extra cards
  (ids 2500+) from `extra_cards.json`, original cards need numeric ids, an unknown name logs `push_error` and returns -1.
  (conflict reported)
- **Online two-client rig.** Plain battle damage is 1x on both clients (Yugi, Kaiba). Standby ATK buffs sync
  (Infernalqueen Archfiend 2990, 900 to 1900 to 900 on both clients). ATK sync goes through
  `CustomDuelOps._net_send_stat` only while `owner_resolve` is set. Hand-activated buffs are not tested yet.
  (reported) Code-read by this writer: `dna_net` and `net_mrs` link two Joey engines in one process through `LoopT`,
  which is not a real network, so latency, drops and real packet ordering are not covered.

## E. Two-client online duel testing (the rig)

**What it is.** Two headless Godot 4.7.2 clients, one `--role=host` and one `--role=guest`, that connect through the
local `relay-server` (`PORT=8099`, JSON storage) using the real `Lan` autoload, and run a real duel on both machines:
either the Core packet driver (`--scenario=...`) or the real scene (`--rig=scene`, `scenes/duel/normal_duel.gd`).
Results above that say "over the relay" or "two clients" were driven this way. `net_negate`, `net_mrs` and `dna_net` are
NOT this rig: they link two engines inside one process through `LoopT`, so they prove receiver logic and nothing about
the relay, ordering or timing.

**What it can verify.** Packet flow and opcodes (`0xf041`, `0xf043`, `0xf061`, `0xf062`, `0xf064`, `0xf065`), the
response-window decision on the machine that actually makes it, the Yes/No prompt state, and the resolution result as
each machine sees it, including both clients agreeing on the final field and piles.

**Limits, so nobody over-reads a green run.**
- The data pack has no art. Animations and image-bound presentation are a floor, not the real thing, and latency
  measured here is not the phone's latency.
- Loopback only: one relay, no loss, no jitter, no real device.
- The packet driver is Core-only. Core addresses (`0x...`) do not carry to Joey; Joey needs its own driver.
- A direct handler call is not a whole-card pass. Resolution through the real chain is what counts.

**How to run it**, from the folder that holds `game/`:

    bash game/tests/duel_harness/run_online_pair.sh <godot> <data dir> <tag> <frames> [net_client args]

Logs land in `/tmp/online-<tag>-{host,guest}.log`. The script starts `../relay-server` on 127.0.0.1:8099 if it is not
already up, kills stray `net_client` processes, and passes the room code through `/tmp/online-room.txt`. Never point it
at the production relay.

Flags that matter: `--rig=scene` (real scene instead of the packet driver), `--probe=<name> --probe_at=<frame>` (apply a named card fixture to the scene, e.g. `--probe=ch` for Change of Heart in the driver's hand and one monster on the other machine's field; the `--lscen` flag this file used to document does not exist in `net_client.gd` and the harness rejects it as an unknown argument), `--card` / `--dragon` / `--trap` / `--hand_mon`,
`--mode=hand|field`, `--answer_host=1`, `--wait_turns=N`, `--data=DIR`, `--relay=ws://127.0.0.1:8099`,
`--codefile=/tmp/online-room.txt`, `--frames=N`.

**Prompt scenarios need a display.** Run them under `xvfb-run -a`. Headless never queues optional prompts
(`custom_duel_ops` takes the automatic option when `DisplayServer.get_name() == "headless"`), so a prompt scenario run
headless proves something else and can pass while testing nothing.

**Fixture traps we hit** (each one produced a wrong conclusion before it was found):
- *Applying the scenario after the deal.* `hands[]` only restacks the top of the deck in draw order, so once the
  opening hand is drawn it seeds nothing. Symptom: the driver clicks a card it does not hold and the menu mask stays
  `0000`. Apply at frame 1 and assert the hand was still empty.
- *Seeding only your own hand.* Each machine's p0 is itself and p1 is the peer, so the peer keeps the random dealt
  cards as its mirror of your hand. Symptom: the peer decides a response window from cards that were never in the
  hand (a hand full of non-monsters), the window never opens, and nothing errors on either side. Seed own hand and
  mirror.
- *`warnings=[]` means only "every named card was in the deck"*, not "the fixture landed". Verify after the deal that
  each hand really contains the card it names, and fail loudly when it does not.
- *"Deal done" is not "the deal is finished".* The opening hand reaches four cards well before the deal stops delivering:
  the fifth arrives about twenty frames later. Anything injected into a hand must wait until the hand has stopped
  changing (this rig waits 45 frames), or the injection lands mid-deal and reads as an extra card. Symptom: a hand
  with one more card than the fixture asked for.
- *`--surrender_at` defaults to 300.* A scene run ends by itself there: the guest issues a real surrender and the duel
  finishes on both machines. That looks exactly like a blocked response window, because the window that should have
  opened later in the run never gets the chance. Raise it (or pass `--via=click`) when the run needs to reach a later
  frame, and read the guest's `SURRENDER f=` line before blaming a card.
- A list window needs `list_close` then `list_gone`; `answer_dialog` alone leaves it open (`--instant` hides bugs that
  need the dialog still open).
- An act kind that forgets `_check_expect` runs its steps and checks nothing.
- `ctx_probe` ignores `expect` blocks, so a probe scenario can be green with a wrong expectation.

**Known limit of the scene rig: it cannot end a turn.** A phase press in `--rig=scene` reaches the engine with the chip
hovered (the scene's own `_probe_phase` hook, driven from the harness, reports `phase_hover=5`), but the engine state
byte `0xa16180` stays at 1 in that path instead of reaching 2..7, so `_waiting_for_player()` never becomes true and the
turn does not advance. Any `--wait_turns` scenario (a Trap that must stay set for a turn, e.g. Ring of Destruction
behind Dragon's Bead) therefore never reaches its window in the scene rig. Use the packet driver for those:
`--scenario=link --mode=field --wait_turns=1` drives the phase through `set_frame_input(..., tab 5)` and works.

**Measuring latency across two clients (all executed).**
- *The two clients' absolute milliseconds are not on the same clock.* Godot's `Time.get_ticks_msec()` counts from the
  engine's start, not from boot, so the two clients differ by however far apart they launched. Never subtract one
  client's timestamp from the other's. Estimate the offset from the packets instead: pair the sender's `TX` of an
  opcode with the receiver's `RX` of the same opcode in order, take the median difference as the offset, and read the
  residuals as latency. On loopback with `--trace=1` that gave an offset of 4058 ms and residuals of median 0 ms,
  p90 16 ms, max 23 ms for `0xf041`, and p90 2 ms for `0xf043`. Comparing raw timestamps in that same run produced a
  fake "4.1 s for the damage to reach the defender" that was exactly the launch gap.
- *Presentation and engine time follow wall delta, not frame count.* `normal_duel.gd` uses
  `vis_delta = delta * 1.65` online, feeds `NativeClock.ticks(vis_delta)` at `HZ = 30`, and takes `int(_engine_clock)`
  engine steps per frame capped at 4. Animation marks are therefore wall-true at any frame rate: `anim_begin` to
  `anim_end` measured 221-388 ms across nine actions at about 10 fps, not multiples of a 98 ms frame. Do not scale
  animation stages by fps/60.
- *What a low frame rate does distort is the frame-bound part*: one packet poll per frame and engine steps quantised
  per frame, so a packet that arrives just after a poll waits up to one frame. Report the measured fps next to any
  scene-mode seconds. Under xvfb the scene rig runs at about 8.6 fps at default size and 10.2 fps at `640x360`.
  A later executed result (reported by the rig, not reproduced by this writer) supersedes those two figures: on this 1-CPU box, with `LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe`, `--rendering-driver opengl3 --disable-vsync --print-fps` and `--resolution 400x300`, xvfb gives 46-55 fps. At 800x600 it gives 18-36 fps.
- *A gap between trace marks can be the driver, not the game.* The scripted driver presses every N frames, and a
  `cmd` mark only appears when a press becomes an engine command, so the stretch between the peer's reply and the next
  `cmd` may just be the driver waiting for its next press. Print the driver's press timestamps against the trace
  before calling a gap a stall.
- *`--attack_turn=1` stalls the engine-only attack driver at phase 2*: the tab is clicked every 10 frames and the
  phase never advances. The default `--attack_turn=2` walks phase 5 -> 0 -> 1 -> 2 -> 3 and attacks, on Abdo.71 and on
  69700cf alike. Check that argument first when Battle Phase entry looks broken.
- *`--stall=1` answers "is the engine stopped for a packet".* While a traced action is open it prints every 10 frames:
  `net_waiting()`, the last opcode sent, the command queue, the phase and the turn byte. In the slow phase actions
  measured so far `net_waiting` was false at every sample, so the engine was not stopped waiting for a packet.

**Debug switches** (both off by default, neither changes behaviour):
- `YOGIU7_NET_TRACE=1` writes `user://net_latency.log` (on PC: `~/.local/share/PoCRemake/net_latency.log`). First line
  is `# net_latency version=<build> duel_mode=<n> side=host|guest`; then one line per action with marks in ms from the
  local input: `cmd`, `anim_begin`, `anim_end`, `tx:<op>`/`rx:<op>`, `input_open`. The file is truncated per run, so it
  always holds exactly one run.
- `YOGIU7_WINDOW_LOG=1` prints one stdout line each time a response window is not offered, for example:
  `[chain] window suppressed state=11 f=0x1 chain_deny link=0x12c asked_p=1 turn_p=0 asked_is_turn=false hand_n=5 hand=[1136,1136,1136,1136,1136] st=[z5=1586(fd)] other_type=22`
  **Not in the shipped build yet.** The switch is a local diagnostic patch (a gated print in
  `game/duel/core/duel_port_f.gd`, state 11/13 branch) and is described here so whoever carries that patch forward
  knows what it does. On a build without the patch the variable does nothing and prints nothing.

**A suppressed window, read in one line.** The machine that owns the chain asked itself whether the *other* player could
respond, using its own copy of that player's hand and S/T zones. Check first `asked_p` (is it the player you expected?)
and then `hand=[...]`: if it holds no monster or hand-trap index, the question was never going to be asked, and the
first thing to suspect is the fixture, not the card.


# F. Mistakes, root causes and conclusions (standing rule: add an entry as it happens)

Shape of every entry: what looked true / what was actually true / how it was settled / what to do instead.
"Source" says who observed it. Entries marked "reported" were not reproduced by the person who wrote them down.

## F1. A YGO_TRACE debug line was left in the working tree, and a patch cut from it failed on the build tree
- Looked true: a gated trace print is harmless, so patches can be cut from the working tree.
- Was true: `git format-patch` carried the trace lines as context. `git am --3way` then built a "fake ancestor" and failed ("could not build fake ancestor") on the build tree. `git apply --check` failed at the same context.
- Settled: the fixer regenerated the patch without the trace lines and it applied clean.
- Do instead: cut every patch on a clean branch off the build base, strip instrumentation first. Source: fixer (reported), reproduced here on the Turtle patch 0002 (11:30).

## F2. Gating a destroy hook on `net_remote_owner` skipped the only run (Pyramid Turtle 2870, Apprentice Magician 2903)
- Looked true: `not net_remote_owner` leaves the summon to the owner's machine.
- Was true: a battle or effect destroy hook runs once, on the resolving machine only. The gate skipped the only run, so nothing happened. Headless runs hid it.
- Settled: the gate was dropped. The resolving machine asks the remote owner (request packet) and summons on the answer. Two real machines, non-headless, confirmed both directions with exactly one summon (reported by the rig).
- Do instead: never gate a hook on `net_remote_owner` without proving which machines run it. Treat headless output as no evidence about that gate.

## F3. A gate was called wrong because `dmg_p` was misread (Group 2 battle-damage gates)
- Looked true: `dmg_p` is the damaged player.
- Was true: `dmg_p` is the owner of the monster that dealt the damage. The gate was correct.
- Do instead: read the call site before calling a gate wrong. Source: fixer (reported).

## F4. `draw_replicated` was thought to be the Silent Magician draw path
- Looked true: draws go through `draw_replicated`, so bumping `owner_resolve` there sends the LV4 counter packet.
- Was true: Pot of Greed and the turn draw use the engine draw (`duel_port_g.gd` f54f470), which only the drawing machine runs. The first fix (52ac5b7) was on the wrong path. The replacement (ca56e9d) adds `on_draw_replicated` and uses it at the engine draw, Joey's port and `draw_replicated`.
- Settled: failing-first test `sm_net_engine_draw` (op15 for 2636, op11 for 2638, with controls).
- Do instead: prove the path with a trace before writing the failing test.

## F5. A fixture key "hands" was used where the key is "hand"
- Was true: the unknown key is ignored silently, so the scenario ran with the wrong setup.
- Do instead: read the harness before inventing keys.

## F6. Optional prompts: headless evolves, a display run does not (Silent Magician LV4, found 12:04)
- Looked true: `sm_lv4_lv8` failing on a display run (xvfb) meant the card or the fix was broken. I first reported it as a failure.
- Was true: headless never queues `ask_optional` and takes the automatic choice, so the evolve runs. With a display the prompt window stays open and the harness never answers, so the effect does not resolve. The SMTRACE lines are identical up to the standby tick.
- Settled: a copy of the scenario with `"answers": [1]` in each act, run under xvfb on Kaiba, gives 3 of 3 pass, "CHOICE dialog 1: Activate the effect of Silent Magician LV4?", and the control fails as designed. The card is fine and the harness did not answer.
- Do instead: any card with an optional prompt needs `"answers"` in its act when run on a display. A pass or fail in only one of headless/display is a harness question first. (Same family as F2: headless is not evidence for gate behaviour.)
- Joey cell (three harness traps, found 12:08-12:12): (1) `field` does nothing on Joey, use `jfield` and the card must also be in `hand` (message "jfield card N not in hand or fusion pile"). (2) Joey's player index is flipped: `jfield p:0` put the LV4 on P1's side, `p:1` lands it on P0's. (3) The `p16_steps` op `turn` writes 0xa133f0 (Yugi/Kaiba) only, so on Joey the turn stays 1 and the standby gate (`ready < turn`) is false. Joey's turn is at 0xa577f8. With a throwaway harness fix for (3) the Joey gate passes (turn=3, counter=5, atk=3500, ready=1) but LV4 stays 2636 and no CHOICE dialog is logged by `_pump_choices`. Undetermined whether Joey's engine never opens the optional prompt in this fixture or the harness does not pump Joey's prompt. The one-line harness fix for (3) is in the tree as its own harness-only commit.

## F7. "Online is already 1.65x faster than offline, so the pacing model is not the whole story" (latency agent's conclusion, via parent)
- Looked true: online and offline play the same animation speed, so quoted latencies compare directly.
- Was true: `normal_duel.gd:366` multiplies the frame delta by 1.65 on host and guest alike, so an event plays 1.65x faster online than offline on both screens. Any figure quoted as if both were equal is off by that factor. The earlier 2.07 s / 1.03 s numbers for 3000 damage were offline-equivalent. Real online figures: 1.25 s today and 0.63 s after 0004.
- Do instead: state whether a latency figure is offline-equivalent or measured online. Not reproduced by this writer.

## F8. "The engine stops while a packet is outstanding, and that is the stuck feeling" (latency agent's conclusion, via parent)
- Was true: `adapter:239 net_waiting()` is true while a 0xf0a1/0xf0a2 is pending or the remote-priority field is set, and `normal_duel` (~line 500) breaks the frame loop then, so the engine is not stepping. Request/response ops (0xf0c4 choice, 0xf0c5 real hand, 0xf0a1/f0a2 hand acts) block the acting side on a real round trip. Both answer paths only answer when the peer's engine is idle.
- So online latency = the animation chain + one round trip + however long the peer takes to go idle. Only the first term is pacing.
- Do instead: do not tune pacing alone and call latency fixed. Measure input-to-input on two real clients. Not reproduced by this writer.

## F9. anim_pace_test went stale when 0005 changed the online move formula (found 11:58)
- Looked true: `anim_pace_test` run as a script (rc=1, no RESULT line) was "just how that test runs", so the standing gate did not flag it.
- Was true: it is a scene test (`res://tests/anim_pace_test.tscn`). Run as a script it returns rc=1 and nothing useful. Run as a scene it showed one real FAIL: "online move slowed to 1/ANIM_SLOW", because 0005 made online move (1/ANIM_SLOW)/ONLINE_MOVE_DELTA (0.485 vs 0.8).
- Settled: the latency agent said the formula is intended and the test was stale. The test now expects the 0005 formula and has a check that online move scale x ONLINE_MOVE_DELTA equals the offline move scale. Scene run: rc=0, PASS, 30 OK checks (da1e04f).
- Do instead: run anim_pace_test via its scene in every gate. The new equality check fails if one constant changes without the other.

## F10. Smaller traps, all seen in this release work
- Hollow green: several `--script` unit tests (audio_mix_test, audio_volume_dub_test, boss_wording_test, card_search_engine_test, cyber_jar_limit_test, net_trace_setting_test) print no RESULT line, so the gate shows `rc=0 |` with an empty tail. rc=0 is the evidence, not the text. A scenario with a wrong or ignored key (F5) can also be green with no check made.
- Negated-trap cell: a CONTROL scenario is built to fail (for example "expected 2636 got 2637"). That failure is the pass condition. Do not count it as a red test, and do not delete it.
- Headless `net_remote_owner`: see F2.
- Gofile: the user chose a public host for release files. Public links only, one file per link, verified anonymously (web_fetch), re-upload on CRAWL_EMPTY_CONTENT. Anyone with the link can download.
- Never push to main: AutoDeploY restarts the live relay. Releases are built from the local `b68/consolidated` tree. Bundles carry the tree to other agents.
- The version needs three places per build: `project.godot` config/version, `export_presets.cfg` version/name and version/code (versionCode must strictly increase). `build_version.txt` is git-ignored and only used by the badge screenshot.
- Gate scripts that run a background process die when the sandbox pauses ("started again from its saved files"). Poll in the same run or make the script resumable.

## F11. Offline: the action ran ahead of the character voice (user report, Dec 3)
- Looked true: the .72 offline speed-up (ANIM_SLOW 1.25) shortened waits that used to cover the voice.
- Was true: no. The voice wait is `Audio.sfx_finished` in `DuelPresentation._active_finished()`, capped by `VOICE_WAIT_CAP`. The cap was 15 ticks (0.5 s) since a153681 (Abdo.44, Nov 30, before .72), so every line longer than 0.5 s was overrun by the next action. Measured in the English pack (executed, wav headers): all 26 Yugi, 20 of 21 Kaiba and 24 of 26 Joey lines are over 0.5 s, longest 2.00 s, median 1.1-1.4 s. The Arabic dub folder was not in this data pack, so Arabic line lengths are not measured.
- Settled: `tests/voice_wait_test.tscn` (a scene, because the script needs the autoloads at compile time) keeps a line "playing" via the Audio speech queue and checks `_active_finished()` for every tick of a 2.00 s line, for the plain voice and the portrait reaction, on all three games. It failed 6 of 20 checks on the old cap (released at tick 15 and 48) and passes after the fix. Fix: `VOICE_WAIT_CAP` 15 -> 150 (5 s, safety stop only). Animation speed is untouched. Online is untouched: `_begin()` clears `wait_voice` when `net_skip_voice_wait` is set (code read, not run here).
- Do instead: a hard cap on a wait must be above the longest real line. If a longer dub is added, raise `VOICE_WAIT_CAP`. Device audio and the real feel are not checked from this machine.

## F12. Partial audit: scenario files re-run under xvfb after the headless false greens (Dec 3, partial, stopped on purpose)

- Looked true: a scenario file that exits green under `--headless` passes. wk6_ss was red and dismissed as noise.
- Was true: headless skips prompt windows, so a cell that opens a prompt nothing answers passes on the auto option (or fails for an unrelated reason). `run_scenarios.sh` runs files under `xvfb-run -a`, one at a time (parallel xvfb-run gives empty output; the box has 1 CPU and 1 GB, so parallel is not possible here anyway).
- Settled: only 19 files (23 of 90 planned jobs, where a job is a file or a chunk of one) of the planned 85 priority files (the 200 files in `tests/duel_harness` are NOT all covered) were re-run under xvfb on tree 55e9f65 (b74/flags). Covered: ab2769.json archfiend.json ctx_probe_guard.json fiend_skull.json guardians.json mfd.json mr2610_reborn_chain.json mustering.json net_remote_2870_request.json redeyes.json redeyes.json(chunks) shining_dragon.json silent_swordsman.json sm_lv4_lv8.json sm_net_draw.json sm_net_engine_draw.json tribute.json vilepawn.json wk6_ss.json. All agreed with their earlier headless result except two: `sm_lv4_lv8` (3 of 3 red under xvfb, its control prints CONTROL BROKEN, headless passes 3 of 3; cause not yet separated) and `wk6_ss` (2 of 4 red, same as headless). `archfiend` (14) and `redeyes` (16) exceed the 112 s per-call limit on this box and were run in chunks of 4 and 3 scenarios, all green. NOT swept: the other 66 files of the priority list (prompt/cancel/answers/drive files such as the p20_*, st_*, poly_*, flip_*, pm_chunk*, p9_*, tr*), and the 110 files with no prompt keywords. The sweep was stopped by the parent because `needs_prompt` now makes a cell fail loudly when its prompt goes unanswered. This is a partial audit and says so: do not read it as "all scenarios verified under a display".
- Do instead: run new prompt cells under xvfb, and mark cells `needs_prompt`. A CONTROL BROKEN line (an `expect_fail` control that did not fail) is a broken cell, not a pass. A file that times out is not a pass.
- Source: task agent runs, results in /home/sandbox/sweep/results2.txt on the build box. Label: executed.

## G. External reference: Spine2D-Master-Duel (read-only check, parked)

Repo: https://github.com/zeak6464/Spine2D-Master-Duel (also listed in the README reference table, row 5).
- **What it is (read in a shallow clone, not run):** a web viewer for Spine2D card animations from Yu-Gi-Oh! Master Duel. HTML + Spine Player 4.x, with a small Python static server (`server.py`, `spine.bat`).
- **Content:** `spines/` has about 1604 folders (about 1.7 GB of a 3.3 GB repo), one looping animation per card (`P<id>JS.json`, atlas, png). Folder ids are Master Duel ids, not card passwords.
- **Not in it:** no netcode, no duel or summon/attack timing, no card effects, no Exodia win sequence (searched for network code in the HTML and server, none).
- **Licence:** none. The README says "educational purposes only"; the assets are Konami's Master Duel assets, so there is a licence risk.
- **Style:** a different art style from the Power of Chaos look this project reproduces.
- **Status: parked** until the online latency work is done. The user wants animated card art from it afterwards. Do not copy code or assets into the project before the user decides.
- Source: user request (Telegram, Dec 2 2026), repo checked by a task agent. Label: code-read.
