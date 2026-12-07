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

Flags that matter: `--rig=scene` (real scene instead of the packet driver), `--lscen=link --lscen_at=1` (apply the card
fixture to the scene at frame 1, before the deal), `--card` / `--dragon` / `--trap` / `--hand_mon`,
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
- *Boot a build tree (any lane, one command):* `GODOT=/path/to/godot DATA=/path/to/data game/tests/duel_harness/boot_build.sh <repo> <commit> <dest> --smoke`. It clones detached, runs `--import`, verifies `.godot/global_script_class_cache.cfg` carries CustomDuelOps and project.godot has `[autoload]`, prints `== BOOT commit=<sha> harness_md5=<md5> godot=<version>`, and with `--smoke` requires a `== TRAILER` (exit 2 if none: no trailer means VOID, not booted).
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

## F12. Tree discipline: three lineages, and a result from the wrong one is not a result (Dec 3)
- Looked true: any checkout of the repo is "the" tree, so a rig result or a patch cut on it applies to the build.
- Was true: there are at least three lineages. Public `origin/main` at 2384291 (5 commits ahead of the public base 6a36faf, only substantive difference is relay-side; it is not in the ship tree). The ship line `b68/consolidated` (8a4432a, now a333ea5, Abdo.73) descends from base 6a36faf and contains eb8cfdd (Abdo.71). `b72w` at 944601e (reported, not in the bundle). Checked in the bundle: 385 commits in 6a36faf..a333ea5; 2384291 is not an ancestor of a333ea5, eb8cfdd is.
- Two costly errors, same class. (1) The two-client rig "rediscovered" Silent Magician LV4 as a live divergence on origin/main, when it was already fixed and verified on two machines the day before. (2) The latency work: a patch was cut and A/B'd on the rig against `duel_presentation.gd` e3dfa86c (2,448 lines) while the ship tree had 101b4649 (2,404 lines); a whole night went on it. Reported; the 2,404 line count was checked on a333ea5 (`wc -l` = 2404), the e3dfa86c blob was not.
- Do instead: hash every file from the actual tree (`git hash-object`) before cutting anything against it, and state the commit hash in every result. A result with no commit hash is not a result.
- **Recovered Dec 4, now permanent:** the ship tree is `b74/final` = 1ad1ddf ("Version 0.1.0-Abdo.75", code 96132175), pushed to origin so it no longer exists only in a bundle. Until then it was bundle-only (`b74-delta-*.bundle`) and an agent correctly refused to build on a tree it could not obtain - that refusal is the behaviour wanted, not a delay.
- **Correction, Dec 4 02:29: `b74/final` is the base, not the build.** Patches are cut against `b74/final` (1ad1ddf), but Abdo.77 was built from `merged/b75` = 0a417fd (1ad1ddf + 24 merge commits) and that tree existed only in the build agent's box until it was pushed to `origin/build/b77`. The build base from now on is `build/b77`. Checked on plain 1ad1ddf: `autoload/lan.gd` still says `PROTOCOL_VERSION` 4, `duel_port_n.gd:695` still has the ungated `p != 0` summon-window line, there is no `custom_ojama.gd`, and 2984 is absent - so a build cut from `b74/final` silently undoes the whole of .77. The build agent caught this before building, which is the behaviour wanted.
- **`origin/reference` is not the ship tree.** `git diff --stat b74/final origin/reference -- Yu-Gi-Oh-Power-of-Chaos-Remake-main/game` = 26 files, 173 insertions, 1538 deletions (checked Dec 4 01:26). Build, port and cut patches against `b74/final`; never against `reference`, never against `main` 2384291.

- **The rig generation is newer than the ship tree, and it does not cherry-pick.** Every `net_client.gd` driver the 2384291 lineage uses (`--scenario=attack`, the hand-action driver, `--joey_set`, `--union_probe`) is absent from .75's 307-line file, and `duel_harness.gd` there has no `_post_step`. Cells and rig patches written on 2384291 conflict or script-error on `b74/final` even when the production code is fine. Porting the rig onto .75 is re-authoring, not applying - and only one agent touches `net_client.gd` at a time.

## F13. The gate itself was lying (Dec 3)
- Looked true: `--headless` scenario runs are the gate, and wk6_ss red for weeks was background noise.
- Was true: under `--headless` a cell that opens a prompt with nothing answering it PASSES, because headless takes the auto option (same family as F6). Under xvfb two cells that had been green turned out to leave prompts unanswered: 2755 (discard pick left open) and 3054 (return-to-hand Yes/No left open). wk6_ss was red for a real reason, see F14.
- Rule (reported): the gate runs under xvfb through `game/tests/duel_harness/run_scenarios.sh`, never `--headless`, and exits nonzero on any failure. Run files one at a time; parallel `xvfb-run` returns empty output. Control cells carry `expect_fail: true`, otherwise the gate is red by design and everyone learns to ignore a red gate. "Green except the known red" is never a gate result.
- Not verifiable from the tree: `run_scenarios.sh` is not in a333ea5 (only `run_online_pair.sh` is under `tests/duel_harness/`), so that script is reported, not seen. `expect_fail: true` is used in existing cells (for example poly_be3.json, p20_2818.json).

## F14. Winged Kuriboh LV6 (2683): a real defect the broken gate had been hiding
- Looked true: the wk6_ss failures were a harness limit, because the hand-cost cells passed.
- Was true: when the cost (Kuriboh LV1, 2681) sat in the graveyard, the 2683 handler did not wait for the pick. It fell through the other cost choosers and returned -1. The player paid the cost and no monster was summoned.
- Fix (reported as a0a48c06; the tip carries the Kuriboh series a85c809, 11ae6fd, b8e2e72): the summon after the cost is now a callback run when the pick returns, and the hand and field cost paths got the same guard. All four wk6_ss cells pass under xvfb with a live control that fails as it should (reported, not re-run here).
- Do instead: a cell that "passes" on one cost source says nothing about the other sources. Test each cost pile.

## F15. Position locks: the gate that was never asked (Dec 3)
- Looked true: a locked monster cannot change position.
- Was true: the human "Change position" menu entry is built in `duel_port_m.gd` (phases 2/4) and asks native f544100 in `duel_port_g.gd` whether the monster can change position. f544100 never looked at any custom lock. The lock fields were only read inside `CustomDuelOps.change_position`, so a card effect was blocked while the player could flip the monster by hand. The AI paths in `duel_port_o.gd` (~line 622) use the same check.
- Fix 631ab7f4 (tip: 012166e): new `CustomDuelOps.position_locked(duel, p, z)` covers `cannot_pos`, `cannot_pos_turn`, `lock_pos_until_turn` and the free case. `change_position` and f544100 both call it (seen at custom_duel_ops.gd:2505, :2524 and duel_port_g.gd:91). Verified 6 of 6 cells with a failing control (reported).
- Do instead: when a lock is added, find every caller that decides the same question, not only the effect that sets it.

## F16. Combination Attack (2902): root cause recorded, fix NOT shipped in .73
- Was true (reported): `special_summon_from_st` never cleared the old S/T zone state, so an equip_link keyed to that zone survived the summon and the target kept its boosted ATK. The fix calls `clear_zone_state` on the old zone (3a0884b0). That commit is not in a333ea5 (checked: neither hash nor a matching subject).
- Why it waits: the same function serves Union unequip, trap-as-monster and every spell/trap that summons from the S/T zone, and only one of those was tested. Blast radius is wider than the card.
- Do instead: test each caller of `special_summon_from_st` (custom_duel_ops.gd:2410) before shipping 3a0884b0.

## F17. Spell fixes in Abdo.73, traceable, and two that were already dead
Reported hash from the testers' tree, then the hash in a333ea5 matched by subject (the subject match is mine; the one-to-one mapping was not diffed).
- Class A, 2680 Wedju Temple and 2760 Array of Revealing Light scan Field Spell zone 10: 753d6d59 / 223a842.
- 2645 Skyscraper and 2879 Buster Rancher boost during damage calculation only: be9a2727 / 6ec874f.
- 2646 Skyscraper 2, spurious permanent +1000 removed: f9903e31 / a0b329f.
- 3082 Shooting Star Bow, -1000 ATK applied once: 819875dd / e55659f.
- 3054 Butterfly Dagger, return to hand only when it is destroyed: 4508dd45 / 52e2520.
- 3016 Gravity Axe, effect path (change_position): 9b143543 / bece0d5.
- 3076 Morale Boost, either player's equip: c5778ab9 / 23d8178.
- 2755 Smoke Grenade, discard from the opponent's hand: 24fe3dfb / bfc7651.
- 3081 Rod of Silence, negate and destroy targeting Spells: a04ed886 / 4377855.
- Already fixed before the pass, do not fix again: 2807 Banner of Courage (0ecef41, +200 in the Battle Phase only) and 3096 Fuhma Shuriken (aea622a).
- Lesson: the testers built on the public tree, so some reported "failures" were already dead. See F12.

## F18. Measurement discipline from the latency work (reported unless marked)
- Source cost is not frame cost. The presentation frees and recreates its children every tick and has at most one direct child alive, so the node pool was correct and moved nothing.
- Measure the share of a frame before optimising anything. Never compare absolute numbers across sessions on this box (it swung from 17 to 57 fps). Never mix a pre-swap control with post-swap patched runs. Only within-session interleaved comparisons count.
- Measured and innocent: the wire (31 ms attacker, ~147 ms defender through the real public relay, frames per attack unchanged); the presentation busy gate (busy 29-31% of frames, step rate identical busy and idle); the backlog gate (max 1-2 against lookahead 4); player_prompt (genuine, but the side with MORE grants was the SLOWER side); the HUD cache patch (flat); the presentation node pool (3.2-3.6% of creations, flat); the board redraw (1.4-2.0 ms of a 37-40 ms frame, a perfect pool buys under 1%); per-frame online-only work (microseconds).
- The frame on the rig is 37-40 ms. The game's own work is a small slice. The rest is llvmpipe software rasterisation with no GPU, so the rig cannot say what is slow on a phone and its absolute times do not transfer.
- Related: F7, F8.

## F19. On-device timing readout (Abdo.73, a333ea5) and a known z_index defect
- What it is (reported layout; code present in the commit): a 154x26 black strip at x 96..250, y 0..26 on the duel root. Line 1: fps and ms per frame. Line 2: board / presentation / engine / rest in ms. It times `_redraw()` in `replay_viewer.gd`, `_advance_visual(vis_delta)` in `normal_duel.gd`, and `_duel.frame()` through `_perf_engine_step()` (7 call sites reported; I counted 8 `_perf_engine_step()` lines in normal_duel.gd, one of which is the definition). Rest = frame total minus those three. One ColorRect and one Label, `mouse_filter` IGNORE, z 4095/4096, no input path touched, string built once a second. The commit touches only normal_duel.gd and replay_viewer.gd.
- Known defect, NOT fixed: `_setup_online_timer_hud` sets `panel.z_index = 4097` (normal_duel.gd:1137 in a333ea5; reported as :1133 before the readout commit shifted lines). Godot's range is -4096..4096, so the assignment errors and the panel stays at z 0. It works today only by child order.
- Do instead: keep new overlays within -4096..4096.

## F20. Verified fixed on two clients against ship tree a333ea50 (reported by the rig, not re-run here)
Do not re-open these.
- Silent Magician LV4 counters/ATK: both clients reach 5 counters / 3500 ATK with identical intermediate states.
- Online surrender hang at LP 0: game over within 3 frames, both clients agree.
- Tripled online battle damage: Cyber Jar at 900 ATK costs exactly 900 LP, not 2700, both clients agree.
- Dragon's Bead 2780 as an online hand trap: window opens at f=357, can_activate true, answered, and the attack is negated end to end.
- Rule: a two-client result names the tree hash it ran on (F12).

## F21. Audit session notes (Dec 2-3): how to read them
Source: the update logs of the audit todo tree, written by the coordinating agent. Nothing here was re-run by the person who wrote this file. Labels used below:
- **executed** = a harness or rig run with a result and, where stated, a control that fails as designed.
- **code-read** = read in source only.
- **reported** = told by a tester or fixer and not seen by the writer.
- **candidate** = a failure with a live assert but no root cause or no independent replay.
- **blocked** = the harness cannot reach the path. Blocked is not a pass and not a defect.
- Branch names and commit hashes in this section (p2601, p2704, p_spimm and so on) are the fixer's local branches. They are not in `reference` unless a section says so. Hashes are as reported.

## F22. Audit scope, coverage and what the numbers mean
- Inventory (executed by the fixer): 1790 distinct internal card ids, 1113 base plus 677 extra, no overlap, including 4 tokens. Base `cards.json` alone is incomplete.
- Overnight pass (Dec 2-3): 20 tester partitions by `engine id % 20`. The morning report was sent from the ledgers delivered. P0, P2, P3, P11, P14, P19 had not delivered a ledger by then. Many "PASS" rows are handler-level or hook-level only. Final counts must keep these apart: executed pass, handler-partial, menu-legality-only, code-inspected, blocked, candidate.
- Spell pass (10 testers, 161 cards, executed, xvfb, true plus control pairs): 109 pass, 33 fail, 19 code-read. This is the only completed class. **Traps and Monsters have not been audited as a class.** The standing goal is every card, not a sample.
- Part A (ids 0-1509, 724 texted cards) and part B (ids 1510-3176, 724 cards): mostly static. Part B: 724 checked statically, 116 deep-read, only a counted subset executed. Of the 1,791 table ids only 771 have Arabic text; 343 base cards have no Arabic text at all.
- Text census (reported): engine `.bin` text 1091 have / 699 missing of 0..1789; `arabic-cards.json` 767 have / 1023 missing; 36 placeholder passwords. Two text sources exist per card and the English and Arabic text can differ (3118, Magic-Arm Shield, 2752).
- Method lesson: the Spell testers built on public `2384291`, which predates the ship line, so 2807 Banner of Courage and 3096 Fuhma Shuriken showed as failures that were already fixed. See F12. Mark every failure "already fixed on the ship tree" before patching.

## F23. Real defects found and fixed (each with the proof it has)
Executed with a failing-first or control cell unless marked. Core engine only unless Joey is named. See F17 for the Spell fixes already shipped in Abdo.73.
- **card_name() returned "" for every card (code-read plus executed in the harness).** `CustomDuelOps.card_name()` (custom_duel_ops.gd ~876-885) calls `db.get_card_by_internal_id()`, which `autoload/card_db.gd` does not define. Harness run: the method is absent and `card_name(1010)` is "". So every branch that matches a card by name was dead; only id-list branches worked. "Dead in the shipped game" is code-read, the game itself was not observed. Narrow fix (temp edit, commit ac0e1b2 reported): call `name_of(cid,"eng")` and treat "?" as missing. With `common/db/cards.json` extracted from the data pack, `name_of(1010,"eng")` is "Pot of Greed". Before and after: 2532 Cyber Dragon (full), 2539 Limiter Removal (probe only: `name_matches` false in English and Arabic UI before, true after; its full search was not run). The 3093 double-draw worry was checked and is dead. Not shipped as far as this tree shows.
- **Missing card data, not a lookup bug:** no card named "King's Sarcophagus", "Final Geas" or anything containing "favorite" in the loaded data (1114 db plus 677 extra, all languages). So 2590 Horus the Black Flame Deity, 2583 Gandora-X and 2560 can never find their target in this build. Whether the cards are meant to be absent is unknown.
- **Winged Kuriboh LV6 2683:** see F14.
- **Position locks:** see F15. Executed on the decision function, 6 of 6. A real click through the menu and Joey were not run.
- **2601 Maiden of the Aqua (not "neither" honoured when attacking):** fixed per battle (7 scenarios pass with false control, plus the weaker-attacker case that also failed at baseline). The auditor's own scenario fails on baseline 2879fe6 and passes on the patched tree, so the auditor's "live defect" was a stale-tree result. Handler and step level, not a full ai_battle rerun (MM3-MM7 died when too many Godot processes ran in parallel). The theory that the AI path skips the fix was disproved.
- **2521 Bottomless Trap Hole:** baseline left the monster in the GY and nothing banished; the false control passed on baseline. Fixed in `_bottomless` (custom_effects_traps.gd) by checking `destroy_zone`'s return and calling the banish helper. BT1 passes, BT2 fails as designed, BT3 (800 ATK) cannot activate. Core only.
- **2704 Double Snare:** baseline activated on Skill Drain (negates monsters, not Traps) and could not target Jinzo or Royal Decree. Now `TRAP_NEGATOR_IDS` = 751, 1033, 2780, 2785, 2757, 2648, checked against the card rulings and the game's own loaded text. 10 scenarios, 1 failed (the control). Ryu Senshi 2741 left out on purpose.
- **2807 Banner of Courage:** 1000 in Main Phases, 800 correct; fixed with a Battle Phase gate (Core and Joey stat hooks), and proven in a real ai_battle. Same fix as the one in F17.
- **is_direct battle damage:** nothing passed `is_direct` to `on_battle_damage`, so every `if is_direct` branch was dead in both engines. Fix passes the bit. Executed: 2881 Reaper on the Nightmare (hand 6 to 5). Covered by the same hunk but not separately executed: 2651, 2905, 2641 lv5_direct_turn. Joey not run.
- **Spell immunity:** `spell_immune` was set in four places and read in one (`destroy_zone`). Shared `spell_immune_at` helper at five sites, plus `spell_immune_opp` for opponent-only. Executed on Core: immune monsters survive banish, bounce, to-GY and destroy while plain monsters are hit; owner split proven. Not executed: Lunatite setter (code-read), Joey, Dark Core activation, full regression. Skill Drain exact-1000-LP edge (`can_pay_lp` strict `>`, 33 call sites) is left alone, report-only.
- **2626 Reactor Slime:** `spawn_token(duel,p,0,false,500,500)` made type 0 (id 1920, an Insect token at 100/100). One-line fix to type 3 (id 0x783 = 1923). Executed. The card's other two faults and the token race/attribute are unverified.
- **2969 Giant Orc** validated and patched locally (phase and lock logic replayed via zflag plus phase ticks, lock end at t+2 read from code only; `core_regression` timed out at 115 s both before and after, identical failure lines, so not a full pass). Siblings 2671 and 2723 use the same pattern and were not validated.
- **Tokens:** 3111 Multiplication of Ants spawned 100/100 instead of 500/1200 (cause code-read: stats stored under the reserved zone while the token lands in another). This may affect every token spawn. Whether it was fixed is not in the logs read.
- **Other fixed with executed cells (Dec 3 sweeps, ids as logged):** 2984, 2722 (online control swap reverted: `swap_control` double-applied plus pending ctrl_rec, proven on two clients), 2726 (redo prompt, online proven), 2788, 2789, 2809, 2862, 2717, 2879 (proven on two clients in a real battle), 2892 (positive control passes), 2902 and 2918 (second attack proven on Core), 2930 Kaiser Colosseum (did not block real Normal Summon or Set; fixed Core and Joey with controls), 3051, 3078, 3079, 3118, 3119, 3120, 3137, 3143 and 3170 (duplicate-copy pick), 3176 (could not target base Black Skull Dragon 216, recipe missing), 3010, 3011, 2729, 2977, 3055.
- **Joey Set from hand made a face-up defense monster (patch 0027):** fixed for the AI, online and replay paths. The real-UI Joey Set was already face-down. No tribute, flip or CPU regression.
- **3057 Desrook Archfiend clause 3 (revive Terrorking) has no handler.** Blocked on a structural gap, see F25. Not fixed.
- **Archfiend die-roll negation, 7 cards:** each proven with a negating and a passing seeded roll. Engine-side skip of a negated effect unproven in the harness; Joey fails closed.
- **Evolution prompt** uses `card_name` (English) instead of `display_name`, so Arabic shows English names (monsters_1.gd:2257-2258, possibly :2917). Queued, not confirmed fixed.
- **Online (two clients, executed):** summon response window was missing for all summons. `duel_port_n.gd` f57c710 sends descriptor 0xf05a only when the local summoner is p1, and each client is p0 locally. Fixed; Normal, Tribute, Flip and God 2502 open the window and both clients agree. Special Summon (Monster Reborn) still shows no window, unexplained. Card-effect flags replicate for Ra and Array of Revealing Light, with controls that split the two machines. Snatch Steal return: face-up variants return face-up and in place after the fix 85dcd87f (it removes a flap between the two fields).
- **Native fusion never matches (reported by the rig, two clients):** f563e50 compares the remake card id with table keys that are card codes, so the option is never offered (Fusion Gate, probably Polymerization, offline too). Follow-up status is not in the logs read.

## F24. Tested and disproven, withdrawn, or not reproduced
Do not count these as defects.
- **3130 Level Up AD3->AD5:** setup artifact. The harness standby tick promotes 2510 to 2511 during setup, consuming the deck top, so Level Up correctly finds no target. The AD5->AD7 control does not fail.
- **1546 De-Fusion:** not a defect. Driven through the real Polymerization flow it prompts (msg 89); Yes returns the materials, No leaves them in the GY. The earlier candidate came from a fixture that created no fusion record.
- **3093 Spirit of the Pot of Greed:** not a defect. With a faithful resting state (effects-off bit cleared) it draws 3 (hand 9), not 2.
- **2846 Necrovalley** missing bonus: the harness bit, not the card. Still PARTIAL on unexercised clauses.
- **Withdrawn after checking:** Slifer ATK, 3008 ATK, 3062 own-hand summon, Momonga and 2726 reroll, 2743 (not a defect), Ameba 483, Needle Ball 489 (CPU auto-decline), Murasame 2729 (harness staging), Zaborg 2713 concern, 3135, 3095 Ojama Delta Hurricane (kept Green-only because Yellow and Black are not in the data, a content gap, no change approved), the 12:34 "35 of 35" class sweep (void, see F26).
- **Damage number shown twice (Magic-Arm Shield):** not reproduced. The user confirmed LP is deducted once. The number is drawn by the presentation layer, needs a rendering check the headless harness cannot do. The card's movement is native engine code, code-read only, not patchable here. The English text (redirect the attack) and the Arabic text (take control) differ; which one the engine follows was not traced.
- **Polymerization select-twice loop:** not caused by the fusion change (fb1639a only adds a 4+ material pool check). It lives in native selection code. Blocked by route, no failing replay.
- **Crash scan, ids 3129-3175:** 317 scenarios, 0 script errors, 0 parse errors, no run died. The harness drives can_activate, resolve, hooks, battle and destroy directly and does not run the engine's activation flow or the full duel loop, so a crash there could still hide. 3166 Captain Gold could not be tested on the field.
- **Stolen monster returns face-down with a detached image:** not reproduced. A face-down victim is never stolen. Every driveable face-up variant returns face-up on both clients. Working hypothesis, unproven: the user saw a frame of the old flap.
- **Fusion Gate shows no Activate button in Kaiba online:** not reproduced at engine level (mask 0x18 offers Activate) nor in the desktop scene. The mobile touch path was still being checked.
- **Pyramid Turtle / Apprentice Magician presentation:** the card object exists from frame 0, nothing drops a face-down summon. A face-down DEF summon may just look small. Open pending his answer. `special_summon_by_id` (2952 and the remote apply) has no move event, a small set, no fix proposed.
- **Latency:** the claimed 683 to 162 ms was not reproduced (driver about 75-80 ms in both modes). See F18.
- **Gods online:** the God Set online works on both clients (the earlier GY was a harness over-step). Real Set then Reborn works, the 0x200 mark holds, the Bottomless window opens.
- **Silent Magician LV4 as a live divergence:** it was already fixed (F12, F20).

## F25. Harness facts and traps
- The harness runs headless and auto-picks. It never opens list windows, so only a non-headless `scene_rig` run proves that a picker appears. Under `--headless` a cell that opens a prompt with nothing answering it passes (F6, F13).
- Joey cells need `--game=joey`. A Joey replay that defaulted to Core looked like a "Joey gap" for 2802 Raigeki Break and was not one. Joey indexes the players the other way round, so older Joey cells asserted the wrong side.
- The 2 GB box runs one Godot at a time. Parallel runs kill scenarios (the 2601 MM3-MM7 reruns) and parallel `xvfb-run` returns empty output.
- Pipe harness stdout through `| cat`. Exit code 134 after "0 failed" is a teardown crash, not a test failure.
- Untracked files need `git add -N` before `git diff` or `git format-patch` shows them.
- **Effects-off bit 0x1000 (executed, Core only):** scenario placement goes through tutorial command 0xf4 (FUN_005422b0), which always stamps 0x1000 on monster zones. Real play does not. The harness default now clears it on both players' monster zones, with an opt-out and per-zone negative controls. The Joey placement path never sets it. Not applicable on every tester's tree (zone dumps showed no bit on P7 and P9).
- **Field spells** placed in zone 10 do not apply their auras in the harness (329, 1069, 1129). These are setup limits, not defect claims.
- **Relay card_index is not the engine card id.** Rows keyed by relay index pointed at the wrong card (Dark Hole and Raigeki came out as monster masks). A map of 1114 entries, engine id to name, was built from `common/db/cards.json`, cross-checked against `common/card/list_card.txt` (Dark Hole 335, Raigeki 336, Pot of Greed 1010, Trap Hole 1002, Mirror Force 1056). Any row not keyed by a verified engine id is not validated. P16 used engine ids directly and is cleared.
- **Hollow greens.** (1) The `p16_steps` act kind sat below the generic `act["card"]` read, so scenarios without a top-level card threw and the aborted scenario counted as a pass: the 35/35 sweep was void. Corrected run: 29 scenarios, 15 green and 14 red under the guard. (2) A scenario whose subject was destroyed during setup passed (Armor Exe at standby). A guard now fails any scenario whose subject is not on the field when the step runs (patch 0065, test-only). A guard also fails any scenario with an expect that never reaches `_check_expect`. Ten level-up reds were harness gaps (the phase op did not run `on_phase_tick`, and the optional prompt had no answers). The tally for this sweep was never completed.
- The +500 from an equip is read from native zone links. The spell must sit in a real S/T zone; from the hand the link is zone -1 and the bonus silently does not apply.
- `choose_zone_then` candidate order is not zone order. Assert on which card moved, never on a zone index.
- `card_name` resolves through the `CardDB` autoload, which is absent in the harness scene, so prompt names can be blank there (a harness artifact).
- The harness battle model calls `on_destroyed` with `by_battle` false (duel_port_e.gd:118); only the real battle routine (duel_port_m.gd:1399/1403, joey_port_t.gd:687/691) passes true. Cards such as 3064 Keldo are proven against the dispatch contract, not the engine battle loop.
- **No post-destroy resolution point in non-Joey duels:** `on_sent_to_gy` fires before the card reaches the GY, and the port queues the move as a command processed per step after the function returns. An after-destroy queue was built twice and reverted twice because `find_pile_index_by_id` still returned -1. This blocks every "when destroyed and sent to the GY" card, including 3057.
- Hand activation has a working harness step (menu f570450 plus handler f53a400 action 3, with scripted prompt answers): 306 Elf's Light and 326 Follow Wind PASS, 966 Flute of Summoning Dragon PASS (single-Dragon path), 1046 Germ Infection PARTIAL (the -300 ATK equip effect unverified). Cards that exist only as native scripts (652, 1032, 672, 1072, 312) cannot be driven: blocked, neither defect nor pass. Set traps (686, 1026, 1306) have no activation path and are blocked.
- A response-card patch (resp-b2c6f4a8) infers the chain target offset and injects assumed bytes. It stays experimental. Natural-chain checks are blocked.
- A repeat of a transient "object not found" on an agent message is not an expiry.

## F26. Open items, undecided questions and known gaps
Defects confirmed or candidate, not fixed, as of Dec 3 23:50 (reported):
- 2541 D.D. Warrior Lady: only DDWL is banished, the monster it kills goes to the GY (cause code-read: `ddl_run` skips `banish_zone` when battle destruction is already flagged). Reproduced and executed, not patched.
- 2641 and 2601 other clauses; 2592 Horus LV6 (Baou equip gives 2800): confirmed by replay, covered by the spell-immunity patch above only to the extent executed there.
- 2667 Toon Cannon Soldier destroyed whenever Toon World is absent (the official script only destroys it when Toon World leaves). Narrow, low priority.
- 3054 Butterfly Dagger and 3096 Fuhma Shuriken: see F17. 3039 Kelbek (destroyed defender id lost in `on_battle_end`, log-read) and 1516 Spirit of Flames (banish cost unpaid, 4 FIRE samples, cause not pinned) are validated at log level only.
- 2685 Sabatiel (search scope hard-coded to 1003 and 2615 at custom_effects_monsters_1.gd:3132, Extra Deck lock not applied), 2865 Moisture Creature (3-Tribute zflag read at custom_effects_monsters_2.gd:911, set nowhere), 2769 Abacus (send and tribute path, no 500 damage on send), 2832 Ordeal of a Traveler (resolve stub), 2572 Exiled Force, 650 Kunai with Chain (empty target in the attack-declaration window), 950 Time Machine (trigger window never offered after battle destruction), 3053 Contract with the Abyss (never asks which monsters to Tribute), 2622 Obliterate!!! Blaze, 2930 and 2948 Senri Eye, 2753 Convulsion of Nature (no code; upside-down meaning asked of the user), 2786 (Obelisk and Holactie are race 15, which the engine reads as Warrior: data wrong or race check wrong, undecided), 3004 Non-Spellcasting Area (decision: follow the printed text strictly), 3005 Fairy of the Spring, 2549 Divine Evolution (`divine_evolved` is written and never read), 2654 The Claw of Hermos (Hermos does not exist in the card pool), 3010 Cost Down (reduction lost after Summon), Obelisk "effect only 2 monsters" (reproduced by two agents on two trees, cause unknown), 3057 clause 3, 3060 clause 3, 2620, 2777, 2642, 2618, 3176 name-becomes-Red-Eyes clause. Whether each is fixed since is not in the logs read.
- 2902 Combination Attack: root cause in F16. A later Dec 3 log entry says it was fixed on a sweep branch (patch 0012, second attack proven on Core and in a Joey real battle). That branch is not the ship tree. The Joey first-attacker case is unproven.
- Joey is largely unexecuted for the fixes above. No fix on this list has run on a phone.
- Built or shipped status: the tap-slop 16 px fix (card list drag must not count as a tap, code-read, predicate executed only), the Emergency Call pick fix (offline only, list click ignored and auto pick used, 64 cards share the path), the Cancel and Auto-select picker split (patch 0005, bench only), and the voice wait (F11) were all written and tested on the rig but **not built** into an APK at the time of the log. Device behaviour, Arabic dub lengths and real mobile touch are not checked.
- **Cancel on optional effects.** The real cause of "Cancel auto-selects" is the one-candidate gate: `choose_zone_then` (custom_duel_ops.gd:3134, `cands.size() >= 2`), `ask_pick` (:4427) and `pick_pile_then` (:4684) auto-pick below two. Executed offline: Cannonholder 2891 with exactly one other Gravekeeper opens no prompt and pays. Ten migrated call sites only change behaviour with 2 or more candidates. Required shape: an optional effect still shows the pick with one candidate and a decline; a mandatory pick keeps auto-resolving; the decline reuses the existing Cancel path. Joey one-Spell "Cancel but still paid" is fixed (873d581e, 898e9762). Online half: a local relay run with 2 candidates, No answered, no stall, peer board unchanged. Unproven: a prompt owned by the client that does not own the card, resolution-time picks (Mobius group), cost-first picks (Uria), and Joey generally.
- **Online hand slot index (executed on two clients, code-traced):** a monster summoned from hand travels as a hand slot index, not a card id. `duel_cmds.gd:538-562` (op 0xc4, f405750) computes the local slot and `expect_card` only records a mismatch, so the peer places whatever sits in its own slot (the cell: wire 2909, peer placed 2870). This is every summon from hand, not one card. Fix direction, not designed: carry the card id and make the check a guard. The next read is 0xc5 (Spell/Trap from hand), which may have the same shape. If it does, some Spell failures in F23 may be the peer playing a different card, not broken card logic. Unproven until 0xc5 is read.
- Same-root card state not replicated (2638, 2706, 2564): three gate drops written failing-first (2588, 2504, 2534), 2619 and 2621 need a `resolve_chain_link` helper for a remote owner, 2583 and 3026 need fixtures. `mark_hopt` writes the once-per-turn state locally, so the owner can reuse it the same turn. Resolver-only firing of `on_destroyed` and `on_sent_to_gy` was shown by the rig on two machines. Held for a build at the time.
- Questions for the project owner, not answered: Ojama Yellow and Black (3095); 2753 intended meaning; 2786 and 2752 which text wins; Magic-Arm Shield which text the build shows; whether to implement the missing "Exodia online versus offline" pacing check and an APK reference line in the README; scope and licence of animated card art (see G).
- Audit still owed: Traps and Monsters as classes, run on the ship tree through the xvfb runner; the tally for the evolution sweep; Joey paths; two-client runs for most fixes; real-device checks.

## F27. Harness defects (own block; read this before trusting any harness or rig result)
Source: the harness work of Dec 3 00:00 to Dec 4 00:30 and the coordinating agent's update logs, written up from that
record and not re-run by the person who wrote this file. The project owner asked for these as their own block because a
harness defect turns into a false game defect every time, and several already did this session. F25 carries a few of them
as harness traps; this block is the complete labelled list and supersedes it where the two overlap.
Labels: **proven** = settled inside this session by a run, or by the code that ran, with the cell or file named.
**assumption** = a working belief, not proven; do not cut a fix from it.
Standing rule: any earlier conclusion of the form "a real UI click did nothing" is void unless it was re-run after H1.
Re-run after the fix and therefore still valid: 2917 Set, flip and pick in the Joey real scene; 2917 and 2830 in the
Yugi/Kaiba real scenes; 2902's Union chain; 2679's single-tap activation; 3181's three pick dialogs; the Ojama GY
activations in F32. Everything else in that class is void until it is re-run.

H1. The harness click sent no press (proven).
- ui_driver's mouse "click" mutated the same InputEvent from pressed to released before dispatch, so the engine only ever
  saw a release. Every click path looked dead, so no negative click result from before the fix means anything.
- Fix: a fresh event per press and per release, dispatched separately.
- Do instead: after any change to the driver, re-run one known-good click cell (a hand card that must activate) before
  believing any negative click result.

H2. `_k_fusion_pick` re-showed dialog 92 on hover (proven, observed in a rig run).
- duel_port_k's `_k_fusion_pick` re-showed dialog 92 on every frame the pointer hovered a hand card without a click, so
  the dialog kept re-opening and ate the input meant for the card.
- Do instead: a picker that re-opens on hover is a harness defect, not a game prompt. Fix the port before calling the
  card broken.

H3. Headless auto-picks and never opens list windows (proven, executed).
- Under `--headless` the harness takes the automatic choice and never opens a list window, so a headless pass says
  nothing about whether a picker appears. Only a non-headless `scene_rig` run proves a picker. Same fact as F25.

H4. Picker screens are not dialog windows (proven, code-read plus executed).
- A picker is `scenes/duel/card_name_picker.gd` with mode "list" and real Button nodes. `scene._dialog_box` is null and
  its `_items` is empty, so a loop that looks for dialog items can never answer a picker.
- Executed: the 2902 Union chain stopped at "Choose the Union monster's position" because the rig's first dialog loop
  searched the normal dialog window. The second loop finds the picker Buttons by text (`_find_btn` / `_push`).
- Do instead: answer pickers by Button text, never by dialog index.

H5. `--st_marks=1` writes a mark the scenario then overwrites (proven, executed).
- `--st_marks=1` writes the 0x200 mark at f=0, before the scenario's Set commands run, and the Set rewrites +0x8e and
  drops it. The cell then reports "chain entry received, can_activate true, no PROMPT", which reads as a game bug.
- Executed: 2971 Dramatic Rescue. Same class as the 2917 Book artifact (F30).
- Do instead: when a cell shows a response window that never opens, suspect the fixture's mark write order before the
  game.

H6. `--hand_ids` moves the card, `--deck_extra` only adds to the deck (proven, executed).
- `--hand_ids` moves a card into the hand, so a deck-dependent cell sees an empty deck and fails for the wrong reason.
  `--deck_extra` adds to the deck only and does not move anything.
- Executed: 2870 Pyramid Turtle, which then looked broken and is not (F30).
- Assumption: that the same care is needed for every other card whose effect reads the deck. The mechanism is proven;
  the per-card consequences are not.

H7. `--hand_mon=1068` is required for the hand-thief mirror (proven for 1068).
- Without `--hand_mon=1068` the peer's mirror of the thief's hand diverges and the rig reports flaps that are not there.
- Assumption: that other control-change cards need their own equivalent fixture option. Only 1068 was established.

H8. A driver that keeps clicking after a kill reads as a re-steal (proven, executed).
- Brain Control 2522: the driver kept clicking after the kill and the rig read the extra input as a second steal.
- Do instead: stop the driver on the kill frame, then read state.

H9. Acts without a "card" key crashed before running their branch (proven, executed, fixed).
- `standby_tick` and `prot` acts without a top-level "card" key threw before reaching their branch, so their expects
  were silently unchecked. One cell passed falsely because of it.
- Fixed in patch 0023; patch 0026 also applies `hand_to_deck` / `hand_keep` before `standby_tick` acts (2838 cells had
  been silently wrong). After the fix cells_WMC and the 2679 accrual cell really pass 6/6.
- Same family as the hollow greens in F25: a scenario that dies before its assert is never a pass.

H10. A fresh harness duel fires one real Standby tick for p0 during setup (proven, executed).
- So a face-up continuous card starts with 1 counter, and a card that counts "one Standby since activation" can look
  broken or look fixed depending on the fixture. Executed on 2679 Wave-Motion Cannon, where the "STATE 14" worry was
  this and not the card.

H11. A batch `git am` stops silently (proven, executed).
- One `git am` of 20 patches stopped after 0009 with no error. Apply them one by one and verify the commit count
  (`git rev-list --count` against the base) before reporting the run.

H12. Exit codes, stdout and parallel runs (proven, executed).
- rc=134 after "0 failed" is a teardown crash, not a test failure.
- Pipe harness stdout through `| cat`; without it the output is lost or interleaved.
- The box runs one Godot at a time. Parallel runs kill scenarios and parallel `xvfb-run` returns empty output.
- Patch 0030 needs `git apply`, not `git am` (its base blob does not survive `am`).

H13. Fixture artifacts that read as game bugs (proven, executed; each re-run with a valid fixture passes).
- 2917 Book: needs 2+ Spells in its owner's GY and turn_player==p. `--nogy=1` reproduces the old failure exactly.
- 2680 Wedju Temple: the fixture had no monster in hand, and the printed text needs one.
- 2971 Dramatic Rescue: mark write order (H5).
- 2870 Pyramid Turtle: the deck was emptied by `--hand_ids` (H6).
- Do instead: read the printed text's condition against the fixture before writing a defect down.

H14. A harness over-step made God Set look like it went to the GY online (proven, executed on two clients).
- With the over-step removed, God Set works on both clients, the 0x200 mark holds and the Bottomless window opens.
  The earlier "GY" reading was the harness stepping past the Set.

H15. `scene_rig` is not a separate file (proven, code-read).
- It is `net_client.gd --rig=scene`. A search for a scene_rig script finds nothing, and a patch against a scene_rig file
  cannot exist.

H16. Mobile touch does not go through `Input.parse_input_event` (proven, code-read; the working alternative executed).
- Mobile touch reaches `mobile_pointer._input` directly, so a synthetic InputEvent click does not reach the mobile path.
- Executed: calling `_input` directly drives the Fusion Gate menu and tap in the simulated mobile scene.
- Assumption: that no other synthetic path reaches it. Only this one route was tried.

H17. Test-only prints never ship (rule; same family as F1).
- Prints added for a test in `duel_port_*` and `duel_base` must be removed before a patch is cut, and all of
  `net_client.gd` (the rig) must never ship. F1 is what a leftover trace line cost.

H18. A sweep "mismatch" is a fixture question first (rule, derived from proven cases).
- Of the four mismatches this session produced (2680, 2917, 2971, 2870) all four were fixtures or mark order. Sweep
  mismatches are leads, not defects, until a hand-built cell with the printed condition reproduces them.

H19. The answers hook was installed after field setup, so setup-time optional prompts were never answerable (found Dec 4, Level Up AD3->AD5).
- Looked true: a cell that fields a card with a Standby-time optional trigger was testing that trigger.
- Was true: the harness installed the `answers` hook *after* field setup. A prompt that fires during setup had no hook, headless
  returned "not asked", and `_evolve_optional` auto-evolves on "not asked" - so the cell silently took the automatic answer and
  then tested the aftermath. 2510 evolved to 2511 during setup and Level Up correctly refused, which read as a game defect and
  was a stale cell (same verdict as Obelisk, F29). Fixed by installing `net_test_hook` before `start_normal` (commit 0040 on the
  2384291 line; a standalone patch against `b74/final` is owed).
- Do instead: install the answers hook before field setup in every cell, and when a card's own trigger fires during setup, answer
  it explicitly rather than letting the default stand. Any cell that fields a card with a setup-time optional trigger needs
  re-reading before its green counts.

H21. A cell that does not declare answers still takes the automatic option for any optional prompt that fires during setup (rule, proven Dec 4).
- Only a cell that declares answers - `setup_answers` on `b74/final` - proves its prompts. Nine cells fielded a card with a setup-time optional Standby
  trigger (2510/2636/2640/2641 family); one was a false red, one was a confirmed vacuous green that asserted nothing, two had a Joey loader that ignored
  `field`, and five were green but ran over the auto path.
- Do instead: when a cell fields a card whose own trigger can fire during setup, declare the setup answer explicitly and put the before-state in the
  cell. A before-state that already shows the effect resolved is the signature of this trap.

H27. A pile-pick cell needs `list_picks`, or the effect stops with everything looking fine (executed Dec 4).
- Symptom: the cell prints `can_activate true` and `resolved true`, the pile is untouched, and the list window is still open. `_pump_choices` returns early and nothing after the first window ever runs.
- Do instead: declare `list_picks` once per list window the effect opens (5 for Fifth Hope, 2 for Dark Factory, 3 for Spell Reproduction in these cells). Without it the run is not a failed effect, it is an unanswered window.

H28. Harness action codes: action 10 is the Special-Summon-DEF branch, not "resolve this Spell" (executed Dec 4).
- `sr3013.json` in the tree activates with `kind: core_hand_action, action: 10`. Action 10 is the Special-Summon-DEF branch of f53a400, so the effect never runs: hand keeps 3013, GY keeps its card, and all three expects fail. Action 3 only places the card in the Spell/Trap zone without resolving it.
- The path that actually resolves a custom Spell is `kind: "activate"` (resolve_chain_link). A cell built on the wrong action is red for a reason that has nothing to do with the card, and it will never go green.

H29. The test called `winner()` before LP init and latched a draw on a disconnect
Label: parent relay; not re-verified by this writer.
- Looked true: a draw, so the disconnect looked like a draw path.
- Was true: calling `winner()` from f=0 forces `f53d730` and latches 0x60 while LP are 0/0, before LP init; only the guest latches (bit0 of a133f2 is 0). The shipped game gives the forfeit win.
- Do instead: log a133f2 bits, never `winner()`, before LP init.

H30. A headless online pair proves nothing about an optional or pick effect
Label: executed Dec 4 (Pyramid Turtle 2870 two-client cell).
- Looked true: "the effect does nothing online" reproduced on the engine: the trigger fired and no prompt appeared.
- Was true: under `--headless` a client reports `net_role` "none" unless `net_test_hook` is set, and `ask_optional` / `ask_pile_card` then skip the effect entirely. The test never asked, so it could not see a defect or a pass.
- Do instead: set the hook on both clients (`--hook=1` in `net_client.gd`) and make the log print `net_role` per player; only then do the real role split (solo on the owner, remote on the other) and the real 0xf0c4/0xf0c0 wire run.

H31. Morale Boost 3076: the exit-half expectation was the error, not the engine
Label: executed Dec 4.
- Looked true: the exit half was wrong because the opponent's LP did not drop.
- Was true: the printed text deals the 1000 to the equip's controller, the same player who gained it. The engine was right and the expectation was mine.
- Do instead: read the printed text for the exit or cost half as well, not only for the entry half.

H32. Harness hover is a record, not a pixel test
Label: parent relay; not re-verified by this writer.
- Looked true: cursor 0 read as "the click missed".
- Was true: the harness records the hover object it was handed; cursor 0 says nothing about what the real UI would do with the pointer.
- Do instead: never read cursor 0 as a missed click, and never use a hover cell as evidence about the real UI.

H33. A battle-response "defect" that was a bad fixture
Label: parent relay; not re-verified by this writer.
- Looked true: the response window never opened.
- Was true: the fixture did not put the responding card where the window reads it. The fixture was wrong, not the card.
- Do instead: when a response window is missing, suspect the fixture first and rebuild it from a cell that already works.

H34. Host and guest frame counters are not the same clock
Label: parent relay; not re-verified by this writer.
- Looked true: a desync, from comparing the two clients at the same `f=`.
- Was true: the counters differ by 50-80 frames, so the same f is not the same moment.
- Do instead: compare end states and state changes across the two logs, never same-f snapshots.

H35. ui_kitab dialog clicks only register at 800x600
Label: parent relay; not re-verified by this writer.
- Looked true: clicks on the dialog were ignored.
- Was true: the hit boxes only line up under xvfb at 800x600 with `--resolution 800x600`.
- Do instead: drive ui_kitab cells at `--resolution 800x600` and treat an ignored click as a resolution problem first.

H36. `p16_steps` without `card` and `loc` asserts nothing (continuation of the hollow-green entry above)
Label: executed Dec 4 (Silent Magician cells).
- Looked true: `sm_lv4_lv8.json` was 3 of 3 red under xvfb with its control printing CONTROL BROKEN, which read as a card problem.
- Was true: a `p16_steps` act without `card` and `loc` runs `late=4` and asserts nothing: counters read 0 and even the control cannot fail. Adding the two keys took the same shape from `late=4` to `late=0`, 4 of 4 and 8 of 8 green.
- Do instead: give every `p16_steps` act its `card` and `loc`, and treat `late>0` in the trailer as "this cell proved nothing".

H37. `git apply` from inside `game/` skips silently and exits 0
Label: executed (this writer's export runs).
- Looked true: a patch reported as applied.
- Was true: from inside `game/` git prints "Skipped" and exits 0, leaving the tree unchanged.
- Do instead: run `git apply --check --directory=<prefix>` from the repo root on a clean worktree of the stated base, then grep the target file for an identifier the patch adds.

H38. A fresh worktree without an import cache breaks `class_name` and autoloads
Label: executed (this writer's worktrees).
- Looked true: every `class_name` and autoload failed to parse.
- Was true: a new worktree has no `.godot` import cache, so class registration and autoloads are missing.
- Do instead: run one `godot --import` in a fresh worktree before any scenario run.

H39. `choice_run --game=kaiba` printed an identical PASS without switching engines (continuation of the kaiba-image entry above)
Label: parent relay; not re-verified by this writer.
- Looked true: a Kaiba pass identical to the Yugi pass.
- Was true: the flag was accepted but the engine was not switched, so the same run passed twice.
- Do instead: make the cell prove which engine it ran (a card or a value only that engine has); an identical second pass is the same pass.

H40. Joey: `field` does nothing, and a Core-shaped cell run under `--game=joey` is not a Joey verdict (continuation of the recorded Joey harness trap)
Label: executed Dec 4 (Silent Magician LV8 arm).
- Looked true: the LV8 evolve cell on `--game=joey` failed every scenario with `p0.field.0 == 0`, which reads as "the evolve does not work on Joey".
- Was true: on Joey `field` does nothing; a Joey cell uses `jfield` and the card must also be in `hand`. The zone was empty because the fixture never landed, and the Core-shaped assertions also use p0 where the Joey layout differs.
- Do instead: build a Joey-shaped cell (`jfield`, card in hand, own cards asserted on the side Joey uses) and never run a Core cell under `--game=joey` and call the result a Joey verdict.

H41. A card's ATK copied into its DEF assertion
Label: executed Dec 4 (Pyramid Turtle 2678).
- Looked true: `expected p0.def.0 == 2000, got 1500` read as a wrong summoned monster.
- Was true: 2678's ATK is 2000 and its DEF is 1500; the assertion had the other stat.
- Do instead: take each stat from the card itself, never from another stat on the same line.


H26. A scenario's field cards can land after the effect fires, so the cell reads the fixture instead of the effect (found Dec 4, Kaiba online 2585).
- Looked true: 2585 in Kaiba online paid its cost, took two real taps, and never summoned - the first suspected production defect in that mode.
- Was true: the summon happened and returned zone 0, and about two seconds later the fixture's own field cards (2528, 2544) were applied and replaced it. The effect fires at `resolve_at`, default 60; a Duel applies a scenario's field cards later than the frame-40 hand forcing. State lines from one run: 14.6 s field=["0:2585@0"], 16.9 s field=["0:2528@2300","1:2544@2800"]. The Joey scene passed only because its loader ignores the scenario field.
- Do instead: fire the effect after the board is set (`--resolve_at=300` here) and check the fixture is in place first. The rig now prints `FIXTURE_FIELD_PENDING mine=[...] field=[]` when the field has not landed at the moment the effect fires.
- Result: 2585 is the first card in this project with an asserted cell in all six cells - Yugi, Joey and Kaiba, offline and online - including two real taps on the Kaiba online run and a negative control at the frame-60 trigger.

H25. `--game=kaiba` is a real engine image, not a label (settled Dec 4, and it was argued both ways first).
- `duel_harness.gd:129` builds the duel with `Duel.create(data, game)`; `duel.gd:31` picks `data_dir/common/duel/kaiba_image.bin` when the game id is kaiba and `yugi_image.bin` otherwise. md5: yugi e7c4a51257d1382cf6342e4c1aae3e8d, kaiba 16d254231f52472e1a1f747810873a42. Proven by one print inside `Duel.create`, run both ways and reverted.
- `rules_game` branches as well: duel_port_f.gd:868/888/1548, duel_port_g.gd:679, duel_port_d.gd:112, duel_port_a.gd:649. The online scene reaches the same create at normal_duel.gd:85.
- So a kaiba-labelled run is a Kaiba run. What is still missing is not the label but the coverage: 2585 in Kaiba online pays the cost, takes two real taps, and never summons, while the same fixture offline completes. Undiagnosed as of 02:50 - it is either the first production defect found in Kaiba online or a rig gap, and the two are not yet told apart.

H24. An equip activated from the hand in the harness links zone -1 and looks like it stops (found Dec 4).
- Looked true: activating an equip Spell from the hand does not complete - the cost is paid (a card reaches the GY), the card stays in the hand, nothing is linked, the host's ATK is unchanged. Read as a production defect.
- Was true: with the card activated from the hand the harness passes `z = -1`, the resolve writes the equip link to zone -1, which is nothing, and nothing moves the card out of the hand. The game completes the activation correctly: the same card placed in S/T zone 5 and activated with `loc: "st", z: 5` pays the cost, links, and drops the host 2300 -> 1800. No prompt was pending at the stop point (ui_pending 0, optional_queue 0), which is what ruled out the unanswered-prompt family.
- Do instead: activate an equip from its S/T zone in the scenario, never from the hand. With that, 3008 (host 2300 -> 1800, max_attacks 2) and 3082 (2300 -> 1300, direct_atk true) are proven with the new `p0.flag.<zone>.<key>` query.

H23. The data-pack extraction recipe in the docs is enough for the offline harness and not enough for the scene rig (found Dec 4).
- Looked true: the documented extraction (everything except audio, ~17 MB) is the setup for any Godot run.
- Was true: without the images the scene rig boots and runs but the field and the native list window draw with no art - and the se picker is a plain Control, so it still works and the run looks normal in the logs. Both runs had identical startup lines. With images extracted (259 MB) the same scenario draws the real field and the real list window.
- Do instead: extract the whole data pack minus audio for anything that drives the scene rig; the trimmed recipe is for the offline harness only. A scene-rig result taken on a trimmed pack is not a scene-rig result.

H22. The harness had a silent engine default: a `*_joey.json` cell run without `--game=joey` executes on the Core engine and produces garbage (out-of-bounds DuelMem writes, missing engine functions), which reads as a broken fixture and cost a full sweep's worth of false negatives. Fixed in harness 0041: a Joey cell is now refused unless the engine resolves to joey via the flag, a file-level `game` key or a per-scenario `game` key, and every `*_joey.json` / `jy_*` / `jam.json` / `ss_joey_native_destroy.json` now names its engine. Same patch adds `pN.field.has:<id>` so assertions do not depend on which zone a legal pick landed in.

H20. A run can exit 134 after printing a clean summary (harness trap, seen repeatedly Dec 4).
- Looked true: exit code 134 from glibc "fastbins" heap corruption means the run failed.
- Was true: the abort often happens after the summary has printed. `== N scenarios, M failed` is the verdict; the exit code is
  not. Reading the exit code alone turns green runs red and wastes a re-run.
- Do instead: take the verdict from the summary line, and note the abort separately. Never report "failed" from an exit code
  without reading the summary.


## F28. Session notes Dec 3-4: scope, method and what the numbers mean
- Four workstreams ran at once: the Spell class sweep (two continuation streams), the card-id sweep over the Book cards,
  the Ojama card set, and the online two-client rig. All of them ran from a clone of public base `2384291` or of ship
  base `35c2cca`. The sweep branches and patches are local; this file is the only thing from the session that is pushed.
- Spell class sweep (started Dec 3 00:27): 10 testers, 161 Spell cards in chunks of 16 to 17, xvfb, TRUE+CONTROL pairs.
  Result: 109 executed pass, 33 executed fail, 19 code-read. It is still the only completed class (F22).
- The 33 fails went to two continuation streams (sweep2 and sweep4) that turned each one into a fix or a withdrawal.
  At close: 20+ patches applied one by one over `2384291`, 28 commits verified, nothing pushed. Patch numbers restart
  per stream, so a patch number without its stream name is ambiguous.
- Card-id sweep (book-of stream, ids 2576 to 3176): ids 2576-2753 gave 58 ok, 17 condition-unmet, 1 mismatch (2680,
  later a fixture); ids 2755-2977 (100 scenarios) gave 160 verdicts ok, 40 condition-unmet, 0 BAD, 0 mismatch; ids
  2979-3176 (92 ids) were not run. "condition-unmet" means the fixture did not satisfy the printed Arabic condition,
  which is correct behaviour and not a defect.
- Method lesson: 4 of 4 "mismatches" this session were fixtures or mark order (H18). The fixture is the first suspect.

## F29. Real defects found and fixed this session (each with the proof it has)
Executed with a failing-first cell or a control unless marked. Branch and patch numbers are local (F21).
- **2807 Banner of Courage:** +200 ATK applied for the controller's whole turn; the Arabic says Battle Phase only. Gated
  on PHASE_BP in Core and Joey. Patch 0024, 4/4 cells with controls, and later confirmed in a real ai_battle. The
  earlier "already gated" pass had been read on a tree that differs from the public line (01:16).
- **2760 Array of Revealing Light:** it is a Field Spell, so it sits in zone 10, and the can_attack loop read zones 5-9
  only, so it never blocked anything. Patch 0027, 3/3 with the old range failing.
- **2717 Super Rejuvenation:** the Arabic counts Dragons discarded OR sacrificed from hand or field, and `tribute_zone`
  did not count sacrificed Dragons, so the counter stayed 1 and the End Phase drew nothing. Now 2 and it draws 2. Patch
  0028, 4/4 with a non-Dragon and a before-activation control. Caveat: Tributes made by the engine's own
  tribute-summon path (not `tribute_zone`) are still not counted.
- **2930 Kaiser Colosseum:** did not block a real Normal Summon or Set, because `colosseum_blocks` was only called from
  `special_locked`, `special_summon_from_pile` and `spawn_token`. Patch 0025, Core and Joey, with controls.
- **3176 Red-Eyes Fusion:** could not target base-game Black Skull Dragon 216, the recipe was missing. Patch 0020. The
  name-becomes-Red-Eyes clause is still not implemented anywhere (F26).
- **2879 Buster Rancher:** +2500 applied permanently; moved to `on_damage_calc` with a battle-end reversal that checks
  the same card and zone. Patch 0001, proven on two clients in a real battle. DEF case and Joey not run.
- **2645 Skyscraper and 2646 Skyscraper 2:** same class as 2879, moved to `on_damage_calc`. 2646 also carried a spurious
  permanent +1000 with no basis in its text, removed.
- **2902 Combination Attack:** the Union returned to the monster zone but the equip bonus and the equip link stayed
  (2200 should drop to 1800) and there was no has-attacked check. Patch 0012, 5 cells; the second attack was then
  proven on Core and in a Joey real battle.
- **2918 Double Spell:** patch 0013.
- **2892 Tribute Doll:** accepted a Special-Summon-only Lv7; now rejects it. Positive control passes.
- **3051:** tribute_count 5 (Exodia path), 7 cells. **3137:** replace ran twice. **3078 (Joey):** destroyed level
  recorded. **2984:** fixed offline, 4/4 and failing before the fix; online not run.
- **2722:** `swap_control` double-applied plus a pending ctrl_rec; proven on two clients.
- **Joey Set from hand made a face-up defense monster (patch 0027):** fixed for the AI, online and replay paths. The
  real-UI Joey Set was already face-down. No tribute, flip or CPU regression after the patch.
- Owed and not confirmed in the tree: the 2680 face-down flip-up gate and the 2658 gate against its own resolve (F31).

## F30. Disproven, withdrawn and fixture artifacts this session
Do not count these as defects.
- **2917 Book online "activates only if Yes at the Draw-phase prompt":** fixture. The card needs 2+ Spells in its
  owner's GY and turn_player==p. With a valid GY it passes 3/3 on two clients and `--nogy=1` reproduces the old failure
  exactly. Joey real scene: Set, turn cycle, real click on the picker row, resolves.
- **2971 Dramatic Rescue "response window never opens after a hand-activated Spell":** fixture, mark write order (H5).
  The real path re-offers the response window correctly.
- **2780 Dragon's Bead "negation leaves both cards on the field":** intended, per `bead_persist.json`. The doc is wrong:
  `docs/online-duel-testing.md` example 2 should say the Bead stays face-up.
- **1068 "detached image stuck on the opponent's field":** engine state is correct on both clients; the detached image
  is presentation only (`duel_presentation.gd` zone_move reads `d["hidden"]` from source flags `&2==0`, and f548730 in
  `duel_port_c.gd`). Not verified at scene level.
- **2870 Pyramid Turtle:** works both directions on two clients. The earlier failure was the fixture's deck emptied by
  `--hand_ids` (H6).
- **2680 Wedju Temple as a sweep mismatch:** fixture, the hand had no monster and the printed text needs one. A narrower
  real defect remains (F31).
- **2902 Joey "kind 0 / mask 0x0":** test mistake, not a game defect. 2690 can only equip to a face-up X-Head Cannon
  2686 and the probe used Feral Imp; the summon also left the "Activate the effect of a card?" dialog open, which
  swallowed the later clicks. The working real-input chain is recorded in the 00:21 update (summon 2686, End phase, CPU
  turn, summon 2690, answer No, hover 2690, click, `equip_links {"1:5": target 1:0, card 2690}`, X-Head 1800 to 2200).
- **2679 Wave-Motion Cannon "STATE 14":** harness artifact, the setup Standby tick is H10. In a real non-headless scene
  one tap on 2679 in hand activates it face-up into the first free S/T zone.
- **2753 Convulsion of Nature "stale drawn top" in Joey:** rig bug. The Joey scene works.
- **2809 2nd-Standby destroy:** not observable. Banish, store and the 1st-Standby control pass and `destroy_zone`
  returns true, but the engine command queue stays busy after a harness S/T activation, so the destroy is not visible in
  field or GY (a plain destroy works in the probe cell). Blocked: not a pass and not a defect.
- **2853 level-match branch:** the opponent's Level declaration prompt is not hookable, so the default-guess path passes
  and the level-match branch (all excavated cards to the GY) is unproven.
- **3118:** the English data text disagrees with the Arabic and the code follows the Arabic. A text gap, not a defect.

## F31. Book-of (كتاب) cards: one sweep, two gates owed
- Only 2984 was actually broken, and another agent had already fixed it. 2520, 2793, 2830 and 2917 resolve in headless
  Core and in Core real prompts. 2917 Set, turn, Activate passes in the real scene on Yugi and Kaiba; 2830 passes in the
  Kaiba real scene. The 2830 Kaiba headless result was fixture-limited.
- Owed, fix ordered but not confirmed in the tree:
  (1) 2680 Wedju Temple: a face-down set copy cannot be flipped up with no monster in hand, although the printed text
  puts no condition on activating the card itself. Return true for a face-down copy in the Field Zone and keep the gate
  only when it is already face-up.
  (2) 2658: the gate is stricter than its own resolve. The resolve already handles no-Slifer by drawing both players to
  6 (`custom_effects_traps.gd:520-526`) but can_activate refuses unless Slifer 2502 is in the GY. Keep the resolve, fix
  the gate.
- Not proven: 2830 set-then-activate online (the card activated straight from the hand and no SETACT lines appeared in
  900 frames, so only hand-activation is shown); online 2793, 2520 and 2984; real-scene UI for 2520, 2793, 2984; ids
  2979-3176.
- Arabic dialog templates: `translations/arabic_dialogs.gd` has 9 rules, the 4 Draw-phase ones plus "Chain another
  card?", "Designate the monster that you wish to equip", "Your opponent is about to end his turn", "It is your
  opponent's turn", "Discard from your hand." The wording is ours and 5 of them still wait for the owner's review.
- Arabic texts for the deferred ids are not in `widen_texts.txt`; read them from the `ara` descriptions in
  `extra_cards.json`.

## F32. Ojama card set: added, one online defect fixed, what is not proven
- Added: Ojama Yellow 3177, Ojama Black 3178, Ojama King 3179, Ojama Knight 3180, Ojama Match 3181. 3095 Delta
  Hurricane needs Green plus Yellow plus Black and stays Green-only in the data (content gap, F24).
- Real defect fixed (online): the Trio tokens lost the "ojama_token" flag on the token owner's machine (host saw
  tokens=[], guest true), so the 300 LP penalty could be skipped there. Cause: the flag packet arrived while the zone was
  still empty and the stale-zone sweep cleared it. Fix: the op 13 receive path registers `pending_token_zones`
  (`custom_duel_ops.gd`). Two clients after the fix: both flag the tokens, and destroying one Token takes 300 LP from its
  owner on both machines (7700 each side).
- Proven: Joey suites `ojama_joey` 2/2, `ojama_match_joey` 1/1, `ojama_joey2` 4/4 after correcting a fixture (Joey
  starts with 5 cards, so the Match draw is 6, not 7). Core real scene, real clicks on the GY pile: GY activation works
  for 2507, 2625, 2650, 2658, 3138 (pick list), 3139 and 3181 (3 pick dialogs, 3 Ojamas back to the Deck, draw 1).
  Online: Knight 3180 shows exactly 2 zone prompts and the locks agree on both clients; Match GY with 3 banished Ojamas
  agrees on both clients (deck 37, hand 7, same cards). Joey summon of Ojama Yellow by UI.
- Not proven: 2653 GY (needs a Tribute logged that turn), in scene and online; online 3138, 3139 and 2625 (the gyact
  setup is flaky, the GY card often does not land, `--deckadd`/`--gyadd` were added but 3138/3139 still did not set up);
  Joey Yellow and Black real battle (the Joey scene ignores `field` in opts and turn 1 cannot attack); CPU summoning into
  a locked zone.
- Open decision for the owner, still unanswered: change the Beast type tag to حيوان game-wide (the scans print حيوان,
  the engine says وحش).

## F33. Online two-client session (rig cont9 to cont11): what was closed, what was carried
- The first finding of the session, Silent Magician LV4 as a live divergence, was made against `origin/main` 2384291
  and was already fixed and verified on the ship tree (F12). The standing rule was restated in writing: every
  reproduction names the exact commit the build is cut from.
- Proven on two clients: card and zone flags travel by name (int, string, array), and an old .73 client ignores op 23
  under load (90 packets, no errors, no stalls, match to FINAL), so no version gate is needed; the LV8 standby evolve
  replicates (the host computed it, the guest followed 2636 to 0 to 2637 within 2 frames); God Set online works and the
  0x200 mark holds (the earlier GY reading was a harness over-step, H14); Pyramid Turtle 2870 both directions; 2948 and
  2753 agree on both clients (Core, headless; UI and notice not tested); the 2722 revert; 2879 in a real battle; the
  mobile Fusion Gate menu and tap in the simulated scene.
- No mid-duel reconnect exists, so there is no flag-resync hole: on a peer leave `normal_duel.gd:1532` ends the match at
  once with a forfeit win. Side finding for the owner, not a bug: the same code ends the match as a loss on a transient
  `local_timeout`, which is a fairness question on mobile data.
- Native fusion never matches: f563e50 compares the remake card id against table keys that are card codes, so the option
  is never offered (Fusion Gate, and by the same call sites probably Polymerization, offline too). A whole mechanic,
  reported to the owner.
- Coordination gap to close: the fixer's commits 85dcd87f and 6a7df28d exist only on the fixer's local branch and are not
  in the repo, so no rig result can cover them until the consolidated build picks them up.
- Carried to rig cont12: God Set then flip or trap response, the latency cells, the Joey side.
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

## H. Build distribution point

- **Where builds go: gofile, one folder per build.** Each build gets its own public gofile folder holding that build's
  artifacts: the APK and the PC build (exe + pck) together in the same folder. The folder link for each build is recorded
  below, and that link is what testers are given.
- **His choice of host.** Do not mirror, re-host or substitute another host for this one unless the owner says so.
- **Uploads are anonymous.** No gofile account and no credential is used, so a folder cannot be added to after the fact:
  every build gets a new folder, and the link for that build is the one to keep.
- **Do not upload into https://gofile.io/d/IqWyqSJj.** That is the owner's own folder holding Abdo.74; it is not a
  destination for new builds.
- Builds published so far:
  - **Abdo.77**: https://gofile.io/d/WQRsLfSE (PowerOfChaos-Android.apk, PowerOfChaos.exe, PowerOfChaos.pck)

## I. Build coverage: what is in Abdo.77 and what is only in an agent's series

- **Provenance of .77, from the build agent, verbatim:** "Abdo.77 = 1ad1ddf (.75) + tribute 0001-0023 + kitab run12 + Ojama code run16 and art run15 + lat-window-1 + summon-window fix with PROTOCOL_VERSION 5; commit 0a417fd, version 0.1.0-Abdo.77 code 96132177." Merge order, also from that report: ef47923 tribute 0001-0023, 43eaaf5 kitab run11 (superseded by 3cc71e3), 16d00ba Ojama code run16 + art run15 with lat-window-1, 3cc71e3 kitab run12 (2984 implemented), 0a417fd the summon-window fix with `PROTOCOL_VERSION` 5. That commit is now `origin/build/b77`, so .77 is reproducible from the repo instead of from one agent's box.
- **Abdo.78 SHIPPED** (folder https://gofile.io/d/QVBf0oGt, built Dec 4 06:25 from `build/b77` 0c11df5 + the version stamp, tip 5591b43, version 0.1.0-Abdo.78 code 96132178, `PROTOCOL_VERSION` 5). Nine commits over 0a417fd: the 2902 pair (production, custom_duel_ops.gd and custom_effects_spells.gd), 3013 (production, custom_effects_spells.gd), and six harness/cell commits. PC exe sha256 44f42bfbdee7cb555e78489072af4698ec0743d75919fbf6341e00330c229480 (unchanged from .75-.77), PC pck sha256 dcc3a1e9d41543b4277ed137bab0d966c5ab485997470db6b68f7fd4d1319f1f, APK sha256 5921cca0a3e096473dbb2e0633d5e740333e186e2c8b08e039d456a754466b5c, versionCode 96132178, cert 5e1946af...b992ee60. Boot check: the pck exports and runs 40 frames headless with the data pack deliberately absent, banner plus blank line, exit 0, no script errors - NOT a device run and not a run with the real data pack.
- **Abdo.78 is** `build/b77` plus what landed after 0a417fd: the 2902 pair (the Union drops its equip link when it becomes a monster; 2902 needs a monster that attacked this turn with a Union, picks Attack/Defense, and may attack again) and 3013 (the activating card is no longer one of the two Spells it sends). Version 0.1.0-Abdo.78 code 96132178, `PROTOCOL_VERSION` left at 5 - none of it touches the wire. Every one of those fixes is Core offline proven; Joey is after-only or unrun, and online is unproven for all three, so .78 does not fix them online by any evidence we have.

- **Abdo.77** (folder https://gofile.io/d/WQRsLfSE) is `b74/final` plus: the tribute/fusion series 0001-0023, Book-of kitab run12 (includes 2984), Ojama code run16 + art run15, lat-window-1, the summon response window, and `PROTOCOL_VERSION` 5.
- **Not in it**, and this matters more than any list of what is: the whole spell-targets series (0001-0038), the sweep-2 series, sweep-4, and every other card series still living only in an agent's branch. A fix existing somewhere is not a fix shipped.
- **Concrete example, checked in the tree:** on `b74/final`, `custom_effects_monsters_1.gd` lines 378-385 give 2515/2527/2528 **no player pick at all** - the engine banishes the first LIGHT and the first DARK from the GY on its own. The player-pick version exists only in spell-targets 0032, so the shipped .77 auto-picks that cost. Verified in the ported tree: `case 2515, 2527, 2528` calling the async `_pay_gy_attr_banish(duel, p, [1,2], on_paid)`, and `grep` for that function on clean 1ad1ddf returns 0.


### Joey online latency: measured numbers (Dec 4, base 1ad1ddf, 46 result files)

Metric: click -> card visible in the driver's field zone / in the peer's field zone, medians in ms, two Godot clients plus local relay, `RELAY_DELAY_MS` one-way, Normal Summon of 2907, n=3-4 per cell.

| one-way delay | W1 driver/peer | W4 driver/peer (patched) | Yugi online driver/peer (control) |
| --- | --- | --- | --- |
| 0 ms | 209 / 224 | 152 / 156 | 117 / 160 |
| 75 ms | 832 / 926 | 254 / 344 | 120 / 242 |
| 150 ms | 1481 / 1645 | 388 / 561 | 120 / 313 |

- The delay was a serial per-command confirm: Joey sends each engine command as f041 and blocks on the peer's f042 before the next (bit `0x100` in `0xa58260`, joey_port_j.gd ~884-885), and f042 is sent when the peer *starts* applying the command, so each wait is a full round trip (330 ms at 150 one-way). No retries: every f041 got exactly one f042. W4 pipelines up to 4 commands, 12 confirms either way, next-confirm gap 330 -> 83 ms.
- Patch delta at 150 ms: driver 1481 -> 388 (-74%, 3.8x), peer 1645 -> 561 (-66%). At 75 ms: 824 -> 254 and 911 -> 344. At 0 ms: 192 -> 152 and 208 -> 156.
- Still slower than Yugi online in every cell: at 150 ms W4 is 388 against Yugi's 120 (+268 ms). Joey still pays a per-command confirm, only 4 deep; Core pays none. The patch narrows the gap, it does not close it.
- The patch does NOT fix the trap-response drop; the drop is present in .77 and survives the patch. On the rig's numbers it moves the threshold outward to at least 150 ms each way.
- The patch is APPLIED in the .77 tree (joey_port_j.gd has `_jj_window` / `_jj_inflight` and the gate at 904/907; joey_port_zs.gd has `_net_conf_rx` at 121 and 186/187) but INERT: line 761 reads `_jj_win = maxi(1, int(raw)) if raw != "" else 1`, so the shipped default is 1 and Joey online runs the old stop-and-wait path. The 3.8x needs `YOGIU7_JOEY_WINDOW=4` at runtime. Do not report the speedup as shipped.
- Correctness, after the full comparison: Joey online only, summon cell, W1 vs W4 at 0/75/150 ms, 4 reps each, both clients - deduped logical state sequences identical 12/12 pairs and END byte-identical across all 24 runs; the attack cell has one pair at 75 ms, also identical. NOT covered: the trap-response cell (no both-boards cell exists), any delay above 150, Kaiba online, all three offline modes, the attack cell at 0 and 150, any duel longer than one action, and any loss, reorder or jitter.
- Recommendation from the measurement work: do NOT default W>1. Pipelining is the design whose behaviour changes under loss, reorder and jitter, and there is zero data on any of them; the one cell known to break (the trap response) breaks in the patched build too and is unexplained. What would change it: a loss/reorder/jitter cell at W4, the trap-response cell, and a multi-turn duel compared by the same deduped projection.

### Six-cell evidence: 2585 Gigarays (the first card complete in all six)

Re-run Dec 4 on the tree carrying rig patch 0046 (local 47a1cde); Kaiba online on f331a96, one commit before 0046, which only adds a log line. `rc=134` at teardown is the known heap abort after the verdict prints.

| cell | command | verdict |
| --- | --- | --- |
| Yugi offline sync | `bash run.sh gg` (gg.json, cell c2585) | `== 1 scenarios, 0 failed` |
| Yugi offline async | `bash run.sh gg --async_picks=1` | `== 1 scenarios, 0 failed` |
| Yugi online | `scene.sh giw 700 gig 1,1 --game=yugi --ss=2585 --ss_loc=11 --hand_ids=2585,2510,2511,2528,2544 --resolve_at=300 --cell_at=650 --expect_field=2585` | `CELL gig ss=2585 engine_field=[2528, 2585] engine_gy=[2544, 2510] -> PASS`; two real taps (DMoC on field, LV3 in hand) |
| Joey offline sync | `bash run.sh jy_j` | `== 3 scenarios, 0 failed` |
| Joey offline async | `bash run.sh jy_j --async_picks=1` | `== 3 scenarios, 0 failed` |
| Joey online | `scene.sh gix 700 gig 1 --game=joey --ss=2585 --ss_engine=1 --expect_field=2585 --expect_gy=2511,2510 --cell_at=650` | `CELL ... engine_field=[2585] engine_gy=[2511, 2510] -> PASS`; one real tap, second pick automatic. Caveat: `SCENARIO_HAND_ONLY` - proves the hand cost and the summon, nothing about field cards |
| Kaiba offline sync | `bash run.sh gg --game=kaiba` | `== 1 scenarios, 0 failed` (kaiba_image.bin) |
| Kaiba offline async | `bash run.sh gg --game=kaiba --async_picks=1` | `== 1 scenarios, 0 failed` |
| Kaiba online | `scene.sh giv 700 gig 1,1 --game=kaiba --resolve_at=300 --cell_at=650 --expect_field=2585` | `CELL ... engine_field=[2528, 2585] engine_gy=[2544, 2510] -> PASS`; two real taps. `--resolve_at=300` is required: at the default 60 the fixture field lands on the summon and the same expectations FAIL |

Controls: the Joey and Kaiba online cells FAIL the same expectations with `--ss_engine=0` (adapter path) and at the frame-60 trigger (fixture not in place), so neither PASS is a check that cannot fail.

- **Rule for reports:** every claim about a fix says which build it is in, not which branch. "Fixed" without a build number means "fixed on somebody's branch", and that is how a night of work ends up not in the game.


## Measurements recorded Dec 4 by this writer (Pyramid Turtle 2870, Snatch Steal 1068, Morale Boost 3076, Silent Magician LV4/LV8)

All executed on `build/b77` 97959c2e plus the two-client rig series (d09a42c2, d24623d5, 06a50fe3, 77500dff, db0098d4); cells and logs in the agent's export folder, patches local only.

- **Pyramid Turtle 2870, Core:** 5 scenarios 0 failed. Clicking row 1 of the Deck list summons that row's Zombie (2678), row 0 summons a different one (2870 itself, from the Deck), the decline summons nothing, and both false controls fired. Row indices are not card ids.
- **Pyramid Turtle 2870, online pair:** the trigger reaches the owner's machine. The host receives `0xf0c4` "Activate the effect of Pyramid Turtle?" (answered yes) and then "Choose a card" with `declare_options ["Pyramid Turtle", "Vampire Lord"]` (answered row 0). End state identical on both clients: host `p0z0=2870@1200` with `p0gy=[2870]`, guest `p1z0=2870@1200` with `p1gy=[2870]`. With one Zombie in the Deck no pick request is sent at all and the summon still lands on both. Decline: nothing summoned on either client, no pick request, the Turtle still goes to the GY.
- **Snatch Steal 1068 with 85dcd87f:** 7 scenarios 0 failed. Activation takes the monster and records the link (`equip_link.5=1068`, `tgt.5=0`); destroy or send to the GY returns it face-up in ATK to p1 zone 0 with the link cleared. Without the fix 3 of 7 fail and no link is recorded, so the link is the whole fix.
- **Morale Boost 3076 with 1068:** entry p0 8000 -> 9000, exit p0 9000 -> 8000, p1 flat at 8000, 3076 stays on the field. Without the 1068 fix the LP never moves (5 of 5 fail).
- **Silent Magician LV4 2636 counters:** the opponent drawing 1 gives 1 Spell Counter and ATK 1000 -> 1500; 6 draws stop at 5 counters and ATK 3500; the owner's own draws give 0 counters and ATK 1000; the control expecting a 6th counter fails.
- **Silent Magician LV8 2637 summon:** 8 scenarios 0 failed. The LV4 with 5 counters evolves on its NEXT Standby from the Deck; No keeps the LV4; a non-LV4 zone (2635) never evolves; with the 5th counter landing on the current turn the same-turn Standby does not evolve. A proof scenario shows the same-turn Standby scan does run and does evolve when the ready flag is not set, so the gate result is not vacuous. Joey not executed as a real arm and the online pair was not run: this window is a Standby phase on the owner's machine and `net_client.gd` has no standby-evolve scenario.
- **Printed text used for these (arabic-cards.json):** 2636 is the opponent's draw, max 5 counters, +500 ATK each, and the window is the next Standby after the 5th, from hand or Deck, optional. 2637 cannot be Normal Summoned or Set, must be Special Summoned by LV4 and by no other way, and is unaffected by the opponent's Spell effects. The tree matches all of it, and LV8 is also refused by `can_normal_summon`.

## Findings recorded Dec 4 (13:50): harness audit, Joey st-menu, branch-only fixes, test hygiene, latency, disconnect window
Each item says MEASURED (run and seen) or UNTESTED / UNPROVEN. Items 1 to 6 below are reported by the agents that ran them; this block was written by the build agent from those reports and from its own runs on t80.

### J1. Harness audit (reported by the audit agent)
- MEASURED: scenarios that are hollow (no real assertion) pass green by default.
- MEASURED: `ui_driver` cannot go red.
- MEASURED: `winner()` latches a win, so a later state does not clear it.
- MEASURED: `choice_run` ignores `--game` and hardcodes yugi.
- MEASURED: strict-default patches exist. They are NOT shipped.
- Rule: a green cell with a vacuous check is not a pass. Say what the cell asserted and whether its control fired.

### J2. Joey st-menu and engine-native resolution
- MEASURED: the Joey st-menu runs the custom layer, but engine-native resolution (Snatch Steal, Change of Heart, Axe of Despair) does nothing through it, even with the adapter pump and `f5bd2d0` run every frame.
- UNPROVEN: the cause. No verdict on Joey 1068 either way.

### J3. Fixes that lived only on local branches
- MEASURED (git): the Dec 2 gate drops (2746, 2588, 2504, 2534), HOPT op 23 replication and `resolve_for_remote` existed only on local branches until t80 8994f78.
- On t80 they are commits 9b307c2, 0c1b83e, e4c2f89, a2a3b0f (prod) and four test commits (106d67b net_remote_gy_hooks, 5cdfb88 net_remote_2746, 7bc86d5 net_hopt, 8994f78 ctx_gate).
- MEASURED on t80 8994f78 (real datapack, xvfb, one cell per process): net_remote_gy_hooks 6/0 failed, 3 controls fired; ctx_gate 2/0 failed, 1 control; net_hopt 2/0, 1 control; net_remote_2746 2/0, 1 control. All rc=0, 0 SCRIPT ERROR.
- UNTESTED: any two-client online run of these four. Cells are Core with a recording transport only.

### J4. Test hygiene
- MEASURED: leaving `CustomDuelOps.net_test_hook` set at process exit aborts the process (rc=134, "corrupted size vs. prev_size in fastbins") after the trailer, with 0 failed. Seen on ctx_gate (as first delivered), fd_2532_gate and cancel_pile_gates. Adding one line that clears the hook after the TRAILER print made fd_2532_gate and cancel_pile_gates exit rc=0 (edit reverted, not shipped).
- MEASURED caveat: pick_2585_gigarays also sets the hook and exited 0, so a left-set hook is not always fatal.
- MEASURED: a recording transport sink needs `active()`, `terminated` and `take_custom(seq)`. With `send()` only, product code calls `active()` (duel_port_f.gd:296) and `bool(t.get("terminated"))` (custom_duel_ops.gd:4452, bool(null) is invalid), the link counts as dead, and the request is never answered. With those three added the same cell went from 2 failed to 0 failed.

### J5. Latency (reported by the latency agent)
- MEASURED: pending-cap 2 versus 6 shows no difference.
- MEASURED: about 1.1 steps per frame.
- MEASURED but INCONCLUSIVE: A/B b74 versus b77 overlapping ranges, no separation.

### J6. Disconnect window (reported)
- MEASURED: 30 s from the last packet.
- MEASURED: a silent drop is detected in 25 to 30 s.

## K. Harness review and decisions recorded Dec 4 (15:30)
Sources: the review agents' reports relayed by the coordinator (todo updates 13:50 to 14:12 Dec 4) and the build agent's own runs on t80. Each item is tagged MEASURED (run and seen), CODE-READ (read in the source, not run) or UNPROVEN. The build agent measured only K3 (its own gate-test run); everything else here is as reported.

### K1. Seven-slice harness review: ways a cell can go green without testing
- Zero scenarios executed still exits green. MEASURED (spell/target slice).
- Typo keys in `expect` are ignored (`_norm_expect` drops unknown items; typo flags default to false), so the check never runs. MEASURED (spell/target slice, sweep slice); CODE-READ (PC/input slice).
- `_same` compares with `int()` truncation; the sweep cells also compare floats. CODE-READ (PC/input slice); sweep float compare reported measured.
- A SCRIPT ERROR does not turn a cell red. MEASURED.
- Unasserted act kinds: 187 of 263 spell/target scenarios assert nothing. 68 sweep cells assert nothing. Overall earlier count: 159 of 1854 scenarios hollow, 47 files fully hollow. MEASURED by mutation (hollow cells exit 0 without `--strict`).
- Joey vacuous negatives: a "not X" check on Joey that passes because the thing was never reachable. MEASURED (spell/target slice).
- Headless pump skips (list windows skipped, a queued list left open, row clamps, unused picks); `expect_fail` passes on any failure; characterization cells never go red. REPORTED by the search/list-window slice (patch harness-pump-gaps); not re-run by the build agent.
- `net_client` always exits 0; fixture warnings are only logged; typo args are ignored; a driver with 0 clicks is green. MEASURED (patch net_client-fail-loud, test-only, not shipped). A positive control (link 2971/2907/1027) ran green, fail=0. `net_client` still calls `winner()` (:778, :925), which latches. CODE-READ.
- `ui_driver`: an unknown step, a `waitfor` timeout and an eval parse error all exit 0. MEASURED. `phase` step has no handler; the game defaults to yugi; no touch or drag step. CODE-READ. The `tap_intent` cell: 6 mutations all go red. MEASURED.
- `choice_run.gd:35` hardcodes yugi and ignores `--game`; no Kaiba or Joey claim from `choice_run` was ever a Kaiba or Joey run. MEASURED.
- Scene rig: no assertion in `sumab`; hand slot is seeded; `accepted = cursor_action != 0`; tap bypasses hit-testing; latches; silent write to /tmp/g. CODE-READ only (no b77 tree was available to run it).
- Seeded versus real placement: a seeded trap shows `+8f = 03`, a really placed one shows `+8f = 01`. MEASURED that they differ; UNPROVEN which is right, so field-mode fixtures may not equal what a real Set produces.
- Sink: a global recording sink is shared across cells. CODE-READ. No host-versus-guest comparator exists. CODE-READ. `net_negate` has typo holes. CODE-READ.
- Trailer: control cells pass when the prompt never appears; `late > 0` never fails even under `--strict`; 9 cells are invisible in the trailer. MEASURED.
- `trap_six_joey_chain` (flip mutation): one boolean (`can_activate`) per scenario, nothing on resolution. MEASURED.

### K2. The strict series (11 test-only patches, described, not attached here)
- Content, as reported: strict by default (unasserted, late and zero-scenario cells fail), `choice_run` honours `--game`, `ui_driver` exits non-zero on unknown step, `waitfor` timeout and eval parse error, `net_client` fails loud, sweep cells guarded with NOTHING RAN / NOTHING ASSERTED and typo-key detection, spell/target patch with a `run_checked.sh` wrapper, pump-gap fixes.
- Not included: scene-rig hunks, `net_negate`/`who`, the host-versus-guest comparator (all code-read only).
- Status: all 11 received, apply clean on b77 97959c2 (reported). NOT applied to t80 and NOT in any build or gate. MEASURED on the b77 baseline: 25 files / 83 scenarios, strict default flips 30 green cells red. The full 285-combination census on the final tree was still running at 14:12; the red-cell diff is the input for deciding whether it goes into a gate. One new real red was found while writing it: the 2704 Double Snare case fails on b77 (assigned to the card-fixes agent).
- Rule that stands: a green cell with a vacuous check is not a pass.

### K3. Online room password gate test (MEASURED)
- Hardening patch pins the password and the four refuse/cancel messages as literals, adds a typed-text check and a minimum check count. Reported by the reviewer: 39/39 host, 36/36 guest; 6 mutations go red on both sides; 3 mutations that were green before now go red.
- Build agent's run on t80 4c79bc1 (real UI, xvfb, local relay): host rc=0, 39 checks, 0 fails; guest rc=0, 36 checks, 0 fails. Mutations were not re-run on t80.

### K4. Arabic FLIP texts versus English (reported; rule from the owner)
- Rule: the English text decides. Arabic card text must follow the English text.
- Census: 61 cards by printed word. A first series corrects 14 Arabic FLIP texts (with a shown-text test); 377 Swordstalker follows; 651 is awaited. Jigen 731 probe was INCONCLUSIVE (the pick was not fed). Owner reads the old/new file before anything ships; not shipped as of this note.

### K5. Disconnect decisions
- DECIDED: the disconnect window is 30 s from the last packet.
- DECIDED: a clean close starts the grace at the disconnect time (`grace_start_msec` in `lan.gd`, 5 lines).
- Series reconnect-h1 e16c789 (5 commits on b77 97959c2). MEASURED by its author: Kaiba online red to green, Yugi and Joey clean close. NOT YET RUN: Joey guard with an open dialog, the mid-pick hook cell. Held out of Abdo.80 until those run, unless shipped with them listed untested.

## Test tool errors found 2026-12-04

Nine ways the test tools themselves produced wrong answers this session. Each line is the error, its cause, and what guards it now.

1. Game id "ln" does not exist. `open_card_effect_test` silently coerces an unknown id to Yugi, so every run labelled "ln" was a Yugi duel and its Kaiba claims were void. Proof of mode is the loaded image md5: kaiba 16d254231f52472e1a1f747810873a42, yugi e7c4a51257d1382cf6342e4c1aae3e8d, joey 45816925... The old "== GAME" line printed the argument, not the loaded mode; the harness now prints the engine image and its md5.
2. The native_flip dialog answer key is `jdlg` (default 1). Twenty-one cells in ten files used `dlg_ans`, which is never read, so those cells ran the default answer and never tested what they claimed. Guard: 0015.
3. `scene_rig`'s mode guard compared `Game.current_game` with the very request it had just been set from, so it could never fail. Fixed in 0017, which reads the engine's own `loaded_image_path`.
4. The card-effect-test path (`card_effect_test.gd:1014`, `scene_rig.gd:42`, `ui_kitab.gd:161`, `ui_driver.gd`) always renders the normal Yugi duel, even for a Joey request, and the harness `_check_game_image` returned green for joey without reading anything. Joey results from those drivers are not Joey. 0018 pending. (CORRECTED below, 2026-12-04 17:00: the Joey engine is native on those paths; only the view image is yugi_image.bin. This item overstated it.)
5. A scenario error (SCRIPT ERROR, or an act with a missing `card`) still printed "0 failed". Guard: the `run_checked.sh` wrapper, plus failing on a missing card.
6. The online `setact` fixture was not mirrored: each machine applied the same board, so the two sims described different duels and the run compared two games that never existed. Guard: `--mirror=1`.
7. Click coordinates cut against one layout hit the transparent bottom of the card art and miss. On .79 the hand slot 0 rect is (269.0, 479.5) 100x145, and the cell's click at (320, 570) lands inside it but on transparent pixels, so the hit test rejects it and `hover_card` stays 0. Guard: aim at the scene's own hit rects and require `hover_card` non-zero before trusting a click.
8. REFERENCE carried a `--hook=1` note. No such flag exists; the implemented one is `--pickhook=<index>` (with `--pilepick` for pile prompts), and it answers prompts rather than dropping the connection.
9. A cell that cannot discriminate proves nothing: with the guard removed it produced the same result, so it never tested the guard. The Joey disconnect guard is the current example.

10. One cell, two environments, two answers (PARKED 2026-12-04, unexplained). The Kaiba fusion cell (kfusion_real, hand 1003+21+81, fusion_p 2694) stalls at list_open in the build agent's environment on ef47923 (1ad1ddf + 0001-0023 + the 699 gate, i.e. the tree the PASS log came from), on 43eaaf5, on 2617591 (.79) and on t80 with the gate both on and reverted. In the Tribute environment (xvfb 800x600, real clicks, ~51 fps, data /tmp/data/data/data) the same cell shows the "Select 2 monsters ... Fusion material" box open and completes. Same cell, same inputs, same duel image md5 16d254231f52472e1a1f747810873a42 on both sides, and forcing --fixed-fps 51 here does not change the stall. Cause not established. Do NOT read a product fact from either side: neither "the game is broken" nor "the cell is stale" is supported. Fusion in Kaiba will be settled on the user's device with the next build.

## Corrections and additions 2026-12-04 (17:00 to 17:40)

Source tags: "measured" means run by the release builder on t80-prep (a local branch, not pushed to GitHub). "auditor, measured" means the auditor ran it and the builder did not reproduce it. "code-read" means read, not run.

### Joey identity (corrects item 4 above)
1. The Joey engine is native on every path: `joey_presentation_adapter.gd` (rules_game joey, native_version 1300). Only the view image is `yugi_image.bin`, set by the adapter at lines 110-113 when that file exists. `Duel.create` sends joey to the adapter (`duel.gd:30-31`). Auditor, measured: Joey through scene_rig, with and without card_test, loads the adapter. Joey screenshots are Joey rules on the legacy Yugi card-art image. No Joey result needs redoing on engine grounds.
2. `joey_image.bin` (md5 45816925...) is NOT what the Joey path loads. A Joey check must key on engine identity (adapter script, rules_game, native_version 1300), never on an image md5. A Joey cell must not assert 45816925.
3. scene_rig (ed1ae98) derived the engine id from `loaded_image_path`, which for Joey is `yugi_image.bin`, so a correct Joey run exited 5. Fixed in 69b9965 on t80-prep. Measured: Joey exits 0, with the mutation `--break_identity=1` Joey exits 5, Yugi still exits 0. Cell: `tests/duel_harness/run_rig_identity.sh`. Kaiba on the rig: not run.
4. The harness joey branch now proves identity positively (auditor 0018, 4201ee8). Measured line: "GAME_LOADED joey engine=joey_presentation_adapter.gd rules=joey native_version=1300 view_image=yugi_image.bin". Auditor, measured: mutating native_version 1300 to 1301 fires MODE MISMATCH (that fixture hangs, rc=124, so no trailer; a clean rc for that mutation is untested). Builder: the harness line "== ENGINE IMAGE ... joey_image.bin md5=45816925" was a stale label; it now prints "joey_data_image=... (NOT the image the Joey engine loads)" (fac62ae).
5. ui_driver is not Joey-blind: it passes `game` into opts and Joey runs Joey (auditor, measured, rc=0). Its real defect was that it accepted any game id and `open_card_effect_test` coerced unknown ids to Yugi. 096ce8d refuses unknown ids (auditor, measured: rc=6, Joey rc=0).
6. Census queue: 234 yugi, 49 joey, 2 kaiba of 285 (auditor).

### auto_dlg cells that never opened a dialog (auditor finding, builder confirmed on one cell)
7. 38 cells declare `auto_dlg` (31 native_flip, 6 joey_flip, 1 native_flip_summon). Every run showed 0 AUTO_DLG lines and "AUTO_TIMEOUT after 200 frames": they were green and empty. 0020 moved three joey_flip fixtures from `dlg_ans` to `jdlg` (values kept, 09abac2). 0021 makes such a cell fail with NO DIALOG. 0022 counts every answer route at one `_answer()` point and prints "NO AUTO DIALOG" (af7a167, three hunks placed by hand; a third Joey answer site at ~line 1350 was also routed). The 38 cells turn red, which is correct. The count goes in the separate debt number, not as a ship blocker. Joey flip never prompts (flip_joey_489, builder, measured).
8. Control for 0022 (0023, ctl_0022_answer_now.json, fac62ae). GAME=yugi: green. With the driver-only counter put back: "NO AUTO DIALOG", rc=1 (builder, measured). GAME=joey is not a valid run of that control, because Joey never opens the flip dialog.
9. 0024 (6f1a6b1, partial merge, strict-series hunks skipped): an `expect_fail` control passes only on failures of its own checks. Guard failures are kept and fail the run, and the trailer prints guards=N. Measured: ctl_0024_guard_in_control rc=1, ctl_0024_ok rc=0, flip_joey_489 rc=1 (failed=2 guards=2). The patch added `guard_failures += 1` twice in a row at three sites; the duplicates were removed. 21 expect_fail scenarios declare auto_dlg. The full count of flipping controls is not measured.
10. The `p0.lp == 8000, got 6000` line in flip_joey_489 is the control scenario's deliberate false expectation. It is not a defect.

### Pre-existing reds on a clean 97959c2 (auditor, measured 16:55)
11. core_regression: p1.field.0 expected 0 got 47, p1.field.1 expected 0 got 34, p0.hand.count expected 5 got 6, p0.field.0 expected 2511 got 2510; it times out. kitab_cells10: can_activate expected false; UNASSERTED 2679 cell C. p20_1048: p0.up.0 expected false got true; p0.events.flip.0 expected 2.0 got 1.
12. kitab_cells12 has no expects on its 4 cells. The image-fallback red is code-read only for the reverse direction.

### Online drop and surrender cells (builder, measured on t80-prep)
13. Yugi's clean-close drop was red: `_incoming` stuck at 3 so `_lose()` never ran. The drain cap (8861d63, 1.5 s) fixes it. Clean-close drop on the drain cap: Kaiba, Joey, Yugi pass (grace from about 20 s, forfeit at about 49 to 50 s). Reds (the two grace guards removed) are red in all three: forfeit within one frame of the countdown.
14. Surrender: Yugi and Kaiba pass on the default `--via=engine`. Joey passes on `--via=flag` and on the real menu (`--via=click`: deck click, prompt, Yes). `--via=engine` on Joey issues the LP-0 command the product deliberately stopped sending (ca5941a) and hangs both sides. That is a harness driver mismatch, not a product defect. 6531b9a prints a warning for it.
15. Silent drop (`run_silent.sh`, host frozen with SIGSTOP, relay reason "timeout"): all three modes forfeit correctly. The silent window is 30 s total from the rival's last game packet (`lan.gd` `grace_start_msec`), so when the relay heartbeat reports late little or none of the countdown is visible: Kaiba logged 4,3,2,1; Yugi and Joey logged none. A one-frame "Duel ended: draw" text appears just before the forfeit in Yugi and Joey (not in Kaiba); not investigated. The full 30 s silent countdown is not exercised by any cell yet.
16. No GAME_LOADED line appears in net_client drop logs, so those runs do not prove their mode by their own output.


## L. Engineering record, 2026-12-05 (product defects, test-tool defects, standing rules)

Written at the owner's request (voice note): one place for every problem the test work found, its cause, its fix and its state, so work can continue from here.
Source tags: REPO = checked against this branch's files when this section was written. REPORTED = told to the writer by a working agent from its own tree; the work is in local trees and patch files (`/downloads/yubel_patches` 0005 to 0009 and the harness patches), NOT pushed, so it cannot be checked from this repo. No fix commit hashes are recorded for REPORTED items because none exist on any pushed branch. Add the hash when the work is pushed.

### L-A. Product defects and their state

A1. Ritual summons stall (OPEN, fix not landed). REPORTED.
- Measured: a material leaves the field inside the chain state machine before the ritual state machine selects it, so the level check sees half the materials and the summon never happens.
- Cause, narrowed: chain state 4's body, or the packet it issues in that frame. Exact file and line not yet fixed. Ritual code lives in `game/duel/core/` (`duel_port_b.gd`, `duel_port_l.gd`, `custom_effects_monsters_1.gd`, `custom_effects_monsters_2.gd`, `custom_effects_spells.gd`). Existing cells: `tests/duel_harness/ss_ritual_menu.json`, `ss_ritual_menu_joey.json`.
- State: open. Needs a red cell that fails on the stall, then the fix, then the same cell green.

WHERE THE CODE LIVES: A2 and A3 code is NOT on the reference branch. It exists as patches on top of main 2384291 in the card-fix lane (Yubel: patches 0005 to 0009). Until pushed, nothing in this repo reproduces those results.

A2. Yubel 3230 had no effect code (FIXED in the working tree, 5 of 5 clauses, each measured red then green). REPORTED. REPO: the only "Yubel" in this branch is text in `assets/cards/extra_cards.json`; no 3230 handler exists here. The code is in patches 0006 to 0009 on top of 0005 (harness expect fix).
- Clauses, all in `game/duel/core/custom_effects_monsters_2.gd` and `custom_duel_ops.gd` (`on_damage_calc`, `battle_damage_final`, `on_destroyed` match cid 3230, `on_end_phase`):
  1. Cannot be destroyed by battle.
  2. No battle damage to its controller.
  3. Burn: inflicts damage equal to the attacker's ATK.
  4. Once per turn in its controller's End Phase: tribute 1 other monster (the player picks) or destroy itself.
  5. If destroyed other than by its own effect: may Special Summon Yubel - Terror Incarnate (3231) from hand, Deck or GY.
- Control: clause 4's self-destruction must not trigger clause 5. A marker `yubel_self_destroy` is set by clause 4 and erased by clause 5. Cell: Yubel alone, 3231 in hand, End Phase: Yubel in GY and 3231 still in hand.
- Other controls: opponent's End Phase does nothing; once per turn (`yubel_ep_turn`).
- Not a bug, do not file: Terror Incarnate lands in zone 1, not the freed zone 0, because `on_destroyed` runs while the destroyed card still occupies its zone. Legal.
- Not proven: the harness resolves optional prompts without a UI, so these cells prove the prompt path runs and which branch it takes, not that a human sees the yes/no box. A real-display duel is still owed.
- 3231 (Terror Incarnate): battle half done (burn at two attacker values, 1300 and 2500, red then green). End Phase wipe and the "leaves the field" evolution to 3234 are in progress, not done.

A3. Contact fusion for the Neo-Spacian cards does not exist (OPEN). REPORTED.
- Materials come from the field only, there is no generic contact-fusion path, no End Phase return to the Deck, and the Neo-Spacian material rows were missing from the database.
- State: not implemented. Needs the material rows first, then a generic path, then the return.

A4. Card art. REPORTED (script results); the rules below are REPO.
- Eight rows resolved to a face not in the pack and drew a closed back. Six were truly missing and are fixed. Two were false positives (see B4).
- Sixteen Elemental HERO rows drew English TCG faces instead of Arabic ones; they now draw Arabic.

A5. Card data merge rules (REPO, `autoload/card_db.gd`, `duel/core/card_tables.gd`, `autoload/save_data.gd`).
- MEASURED (by the builder, 2026-12-05; source: builder via coordinator): `cards.json` is the base. `extra_cards.json` (`_load_extra_pack`, `_merge_extra_cards`) only appends rows whose `internal_id` is not already in the base, so an extra row cannot override a base row. The writer read the loader code but did not trace the duplicate skip; the measurement is the builder's.
- MEASURED (builder): `original_art` is keyed by the base row's `internal_id` and applies only to base rows. REPO: it is one map read from `extra_cards.json` (`_orig_art_map`). It is keyed by the base row's `internal_id` and applies to base rows. Extra rows resolve faces from their own `image` / `arab_image` field.
- `SaveData.unlock_all()` gives 3 copies only when `CardDB.has_card_art(card)` is true AND `pack != 0`. A card with a pack but no real art, or art but pack 0, is not unlocked. `has_card_art` is false when both `image` and `arab_image` are card backs.

### L-B. Test-tool defects (false greens)

B1. Act-kind branches that return before `_check_expect`. REPORTED, class confirmed on this branch.
- What: an `expect` block on a cell using such a branch was ignored. The `ai_battle` and `joey_battle` branches produced a false "0 failed" with a monster visibly in the graveyard. The audit found 27 of 57 act-kind branches affected (ds_seq, fgate, fusion_list, bom, soul_crossing, lock_check, standby_tick, set_activate_probe, ss_prims, ss_st_events, zone_probe, joey_menu, joey_sweep, joey_evolve, dna_ui, joey_resolve, attr_list, scan_u32, joey_endphase_link and others; full list with line numbers is with the harness owner).
- Found: by a visible monster in the graveyard under a green cell, then by reading every branch for a return without a check.
- Fix: two-line fix for `ai_battle` and `joey_battle`; a patch of all 27 is assigned, to ship as its own test-only patch. A fixed checker must itself be checked: pick four of the 27, write a cell that fails on the unfixed harness and passes on the fixed one, record both lines. Not done yet.
- REPO today: the `joey_battle` branch (`duel_harness.gd` around line 1375) has no `_check_expect` before its return. The `ai_battle` branch has `_check_expect` at its exits (around lines 1528 to 1556). So this branch still has the joey half of the bug.
- Rule until the patch lands: a cell using one of the 27 is debt, not a green.
- Past greens: the 17 greens of the harness agent used native_flip, st_native, native_flip_summon and p16_steps only, none affected. The spell-cards agent's committed greens (2577 series, 2988, 2984, 2793, older joey and god cells) use none of the affected kinds. REPORTED.

B2. `st_native` steps default `auto_answer` to 0. REPO: `duel_harness.gd:2015` reads `stp.get("auto_answer", act.get("auto_answer", 0))`.
- What: 0 auto-answers every native dialog, so a prompt cell goes green without any prompt opening.
- Fix: a prompt cell sets `auto_answer` to -1 at act level. Related earlier guards: 0021 and 0022 (NO DIALOG / NO AUTO DIALOG), see section K, items 7 to 9.
- Cell shape that discriminates: one scenario answering Yes, one answering No. Silent-yes fails the No cell, silent-no or no prompt fails the Yes cell, a real dialog passes both (p18_nuzzler320.json, reported).

B3. `--headless` can never open a prompt. REPO: `custom_duel_ops.gd` and `duel_harness.gd` check `DisplayServer.get_name() == "headless"` (e.g. `duel_harness.gd:3141, 3213, 3262`) and take the automatic option; the picker takes the first card.
- Consequence: a headless cell proves the fallback, not that the player chooses. Earlier entries F6, F13, F25, H3, H30 say the same.
- Fix: prompt cells run under `xvfb-run -a`, one file at a time.

B4. Stale zip listing as art truth. REPORTED.
- A cached zip listing produced two false "missing art" findings. The zip's own namelist, read at the time, is the only authority.

B5. Timeouts read as hangs. REPORTED, matches F27 history.
- A cell killed by a helper cap is unmeasured, not failed and not a hang. Re-run with headroom before classifying.

B6. CPU answers optional effects with a pre-set Yes (note, not a fix). REPORTED.
- The CPU side pre-sets the answer register to Yes in `f556210`, so the CPU never declines an optional cost on the 8 resolves sharing it (0x12f, 0x136, 0x138, 0x139, 0x140, 0x1de, 0x412, 0x4da). The human side opens a dialog on all 8. This is an AI weakness, not a prompt defect. Not opened.

### L-C. Standing rules for test work

1. Every green needs a mutation that turns it red. Record the mutation and the red line next to the green. A fix to a checker needs its own failing cell.
2. A cell states its mode (yugi, kaiba or joey; prove it from the engine identity line, not the argument) and whether it ran online or offline.
3. A prompt cell sets `auto_answer` to -1 and has a Yes scenario and a No scenario.
4. Headless runs never prove a prompt. Prompt cells run on a display (xvfb).
5. Unmeasured is not green. A timeout, a SCRIPT ERROR, zero scenarios executed, or `asserted=0` in the trailer means no result.
6. A cell using an act kind that returns before `_check_expect` is debt until the kind is fixed.
7. Read the last TRAILER line every time: executed, asserted, unasserted, late, controls, holes, failed.
8. Tag every record MEASURED, CODE-READ or REPORTED, and give a commit hash only for work that is pushed.

### L-D. Hero merge and build .91, release builder's numbers (MEASURED unless tagged)

Source: release builder, branch build/b91 (tip dae72dca, on line90 091e0449), 2026-12-05.

1. extra_cards.json: 690 -> 722 rows (683 on line90, +7 Ojama slice rows 1798-1804 / internal 3182-3188, +32 hero rows). 722 unique index, 722 unique internal_id, index range 1115..1836.
2. Hero rows: index 1805-1836 (3200-3206 = 1805-1811, 3210-3217 = 1812-1819, 3220-3228 = 1820-1828, 3230-3237 = 1829-1836), internal_id 3200-3237 kept from the bundle. custom_effect false on all 32 (no handler id 3200-3237 exists in the custom_effects files; 3220-3228 were true in the bundle and set false, 3210-3217 had no key and got false).
3. arabic_cards.zip: 54 entries added (32 row faces, 16 Arabic replacements for HERO rows 3145-3175, 6 faces for closed-back rows 3176-3181), 1463 members, testzip OK. 2891 (ad_99877698) and 3129 (ad_5405694) were already in the zip with valid faces and were not changed; closed backs fixed: six, not eight.
4. Board proof (ui_kitab, real normal_duel scene, offline card-test duel, clean save, unlock_all): Yugi mode 3200, 3210, 3220, 3230, 3177, 2891, 3129, 3176 show real faces; Kaiba and Joey modes 3200 only. Per-row script, Yugi data, all 32 rows: art true, collection count 3, deck-editor rule true, texture 200x290, BAD=0. Not run: online, visual deck-editor screen, Android device.
5. Six base rows with native bitmaps only (MRD139 Ring of Magnetism 1058, MRL093 Sonic Bird 1122, SDK043 Mysterious Puppeteer 165, LON042 Hysteric Fairy 1442, PSV021 Mystic Probe 1138, MRD028 Mystic Lamp 386) are in neither the .pck, arabic_cards.zip nor card_art_b64.json, so they resolve only from the owner's own extracted data directory (not seen by the builder, unverified on his device). LON081 Riryoku Field 1531 resolves from the zip (lon081.jpg).
6. tools/tests/test_ygojson_and_extra_effects.py: 5 failures before and 5 after, same five (stale card-count and id-range asserts, hook and visual-sync asserts); not caused by the merge.
7. Fusion: no generic contact-fusion path (CODE-READ: duel_port_e.gd:236 and :244, duel_port_k.gd:543 decide native fusion; contact fusion exists only as per-card hooks for 2513 and 2687-2691), so the Neos contact fusions are present and unsummonable.
8. Build .91: version 0.1.0-Abdo.91 / 96132191 / PV 6. APK 105,130,969 B md5 8d28019e7d120626c38c36c289206c0b, PCK 66,714,808 B md5 a43c6100c1c33afb735e22c7e564d2b9, gofile folder https://gofile.io/d/gwEK8baX (gofile response size and md5 equal local). Cert 5e1946af...ee60, same as .90.

## M. Engineering record, 2026-12-05, night session (instrument traps, product defects, rules)

Written by the release builder at the owner's request, after the night's landing on `build-line-94`. Source tags: MEASURED = run tonight by the writer on the named tree; REPO = read in this branch's files or the pushed build line when this section was written; REPORTED = told to the writer by another lane or the coordinator and not reproduced here. Commit hashes are pushed unless the item says otherwise.

### M-A. Instrument traps (things that make a run measure something other than the card)

A1. `--game kaiba` with a space is silently dropped. REPO: `duel_harness.gd:47-52`, `_arg()` builds the prefix `--name=` and returns the fallback when no argument begins with it, so the space form leaves the run on its default, yugi. Use `--game=<id>` and quote the evidence lines rather than the command: `== GAME_LOADED <game> image=<file> md5=<hash>` (`duel_harness.gd:3547`, joey variant at `:3537`) and `== ENGINE MODE requested=<x> got=<y>`. MEASURED (writer, tonight): `--game=kaiba` gave `requested=kaiba got=kaiba`, image `kaiba_image.bin` md5 `16d254231f52472e1a1f747810873a42`. REPORTED: one lane's entire "kaiba" column was yugi twice.

A2. `--headless --editor --quit` (the import pass) returning rc=0 does not prove the tree parses. MEASURED: a `custom_card_effects.gd` with an `if` and no body imported clean, rc=0; every run then died with `Could not resolve class "CustomCardEffects", because of a parser error` and 156 script errors. The import pass does not parse engine scripts deeply.

A3. `--headless --check-only --script` does catch that class of bug, but its rc is not the signal. MEASURED: against the broken file it printed `Parse Error: Expected indented block after "if" block` at line 1276, rc=1; against the fixed file it also returned rc=1, for an unrelated reason - `Identifier not found: Paths` at line 1613, because check-only does not load autoloads. So grep the output for `Parse Error` and treat any nonzero count as a stop; do not read rc=1 as either a pass or a failure.

A4. Face-up flag. REPO: `duel/core/duel.gd:100-105` (scenario `field` placement) - zones 0-4 are monsters with position `c % 10` and face-down at `c >= 10`; zones 5-9 are Spell/Trap and face-down when `c != 0`, so `c:0` is face-up and `c:1` is face-down. REPORTED: two lanes lost runs to reading it backwards, and one set of must-fail controls passed for the wrong reason.

A5. A rig that fires its first command on a hardcoded delay taps an empty hand and reports `TFIND NOT FOUND`, which reads as a data problem. REPORTED: it was timing - 13 s on a heavier tree, resolved at 22 s.

A6. `jplace` does not run the summon effect, so an assertion about a lock after a `jplace` measures nothing. REPORTED.

A7. The board-load guard now asks whether the scenario loaded anything at all (zones 0-10 for both players, hand, GY, banish, top of deck) rather than whether a monster sits in a monster zone. REPORTED: a red from CUT 9 or earlier saying `BOARD NOT LOADED` may have been the guard, not the card.

A8. `UNKNOWN CARD` and `BOARD NOT LOADED` appear together and the `UNKNOWN CARD` line is the cause. REPORTED: two lanes and the coordinator all went to the guard first.

A9. An unused `answers` declaration is a PUMP GAP by design: a cell that declares an answer for a dialog that never opens is not clean. The mirror also holds - a dialog that opens with no declared answer is a gap, the pump answers 0 by default, and the cell is not a measurement. MEASURED (writer, tonight): two cells in `horus_batch.json` failed exactly this way on the landed driver (see M-B4).

A10. A cell that cannot fail is worse than a missing cell. REPORTED.

A11. Pack sensitivity is real: REPORTED, one cell is green on the shipping pack and red on a 313 MB export, identically on two drivers.

A12. The Joey engine ignores a scenario's field setup, so any Joey offline cell that needs a card on the field measures an empty board unless it seeds with `jfield`/`jplace`/`jgy`. REPORTED, and the driver prints its own warning about it.

A13. Frame budget: a Kaiba two-client run at 800+ frames returns rc=124, which reads as a hang; 600 frames exits clean and the mask table completes by frame ~500. REPORTED.

A14. CUT 7's `card_action` has no zone-selection click after a dialog answer, so a card that resolves to a dialog and then needs a zone does nothing. REPORTED: seven cards are blocked on it and none of them is defective.

### M-B. Product and data defects found tonight

B1. `build-line-94`, the line that ships, was missing card work that existed elsewhere. MEASURED by landing it: absent were Hand of Nephthys 3247 and Ojama Blue/Red/Country/Ojamagic 3252-3255; six HERO Spells sat in the table with no handler (Oversoul 3298, Righteous Justice 3309, Wrath of Neos 3314, Hero Mask 3237, Bubble Shuffle 3277, Double Hero Attack 3186); Bubble Illusion 3276 had no handler; HERO 14 batch 1 was absent; and so were the 1256 fix, the two Flute 966 fixes, the chain-window fix, the LV6 immunity fixes, the graveyard pick and the Horus/Core naming fix. All landed between 577e536 and 0931860.

B2. The four Ojama rows landed on occupied indices. MEASURED: they took 1844-1847, already held by Elemental HERO Great Tornado 3250, Clay Guardian 3251, Absolute Zero 3260 and Air Neos 3261; `card_tables.gd` `_merge_extra_cards()` writes `ids[idx] = iid`, so the later row won the slot and `extra_id_to_index` sent 3250 to an index that reported 3252 - four HERO cards unreachable by their own mapping, live from 577e536. Fixed in f2239f9 by moving the Ojama four to 1893-1896, proven by simulating the merge and reading `extra_id_to_index` back (each of the four HERO ids and each of the four Ojama ids resolves to itself).

B3. Ojama Country was dead between 577e536 and 328b58d. MEASURED: the card commit did not carry `duel/core/custom_duel_ops.gd`, so `country_swap_active` (`custom_ojama.gd:238`) had no callers and the swap hooks (`eff_atk`/`eff_def`, `orig_stat`, the `ignore_conditions` parameter on `special_summon_from_pile`) were missing - in the table, with a handler, doing nothing. Fixed by the ops patch (7 hunks, `custom_duel_ops.gd`), and the call sites now exist at `custom_duel_ops.gd:838` and `:852`, with `orig_stat` (`:832`) called from `eff_atk` (`:839`) and `eff_def` (`:853`).

B4. The first Horus bundle's merge resolution dropped a statement. MEASURED: `custom_card_effects.gd` had `if tg_id == 2503 and CustomDuelOps.is_face_up(duel, def_p, def_z):` with no body - the Sphere Mode 2503 clause kept its header and lost its `return false` when the 2503 and Qebehsenuef 3404 clauses were kept side by side. The tree imported rc=0; every run died with `Could not resolve class "CustomCardEffects"`, 156 script errors, rc=124. Rebuilt from f2239f9 with the corrected bundle plus the fix as its own commit (cd02471); after the rebuild the class instantiates and `horus_batch.json` runs: 16 scenarios, executed=16, asserted=31, 0 `Parse Error`, 0 `Could not resolve class`.
- Two of those 16 were red at the push of 328b58d and are recorded here rather than dropped: `H3400 KS face-up, 1 card in hand, Horus in Deck -> second effect on` - "list window #1 opened with no declared list_picks entry; row 0 was picked by default"; and `H3401 Imsety in hand: send 2, add King's Sarcophagus` - "dialog #2 opened with no declared answer; answered 0 by default". Both are cell-versus-driver shape (the cells were written against the newer driver, this branch runs the CUT 7-era one at 4316 lines), both are to be re-run against the landed driver in the measurement pass, and no build is to be produced from this line until they are green there.

B5. Dark Sanctuary's passcode 04341489 is not a card. REPORTED: both API paths return "Card not found" and the media 404s; the card is 16625614. Load-bearing because `card_translations.gd` rejects a row whose password disagrees with the catalog and `ydc.gd` uses the password for import and export. Its Arabic title is ملاذ الظلام, not الملاذ المظلم, and the print's wording wins over our translation in six places.

B6. Destiny Board 1528's Arabic name in the catalog is لوحة القدر where the print and the API say لوح المصير. REPORTED; the owner said change it.

B7. Hero Mask's `name_as`/`name_as_turn` and Bubble Illusion's `trap_hand_turn` DO cross the wire. REPORTED: `set_zflag_net`/`set_pflag_net` send both a legacy op 13/14 form gated by `NET_FLAG_KEYS` and a name form op 23 with no whitelist, and the receiver applies op 23. What is unmeasured is whether the peer reads the flag - a reader gap, not a wire gap.

B8. Silent Magician LV4 online: the owner's client is correct, the opponent's is one increment behind and permanently one short at the cap. REPORTED: a replication gap, not a card defect.

B9. Fusion Gate: there is no phase defect. REPORTED: the offer appears in Main Phase 1 only when the Gate is active and nowhere when it is not, measured on the shipping tree and pack in yugi online, kaiba online, yugi offline and kaiba offline with controls. The player's complaint does not reproduce on the shipping tree.

### M-C. Rules being applied from tonight

1. A card is fixed only when its handler, its implementation AND a call site from the engine path all exist. Handler plus implementation is what Ojama Country had, and it was dead.
2. Landed is not fixed. A card with no cell against the five required combinations (yugi offline, kaiba offline, joey offline, yugi online, kaiba online; Joey online is parked by the owner) is code the owner cannot trust.
3. Every "fixed" needs a red-before on the same tree, and the red and the green must differ only in the fix.
4. Never stub a Core-only function to get a Joey green. The shipped Joey engine does not inherit the Core port classes, so a red there can mean the cell does not measure the Joey engine - report it that way, not as a card failure.
5. Harness changes go through the harness lane, never into a lane's private copy that only that lane can reproduce.
6. A hash in a commit message is a claim; a hash computed from the tree is a fact.
7. A rule that protects a mistake is being obeyed, not applied.

## N. Engineering record, 2026-12-06 (duel harness trap register, key sweeps, fixes routed)

Written by the harness-audit lane. Scope: branch `record-only-harness` at `48eab53`, driver md5 `086eba6e00fb76f4702ea1aa92b6037a`, 11,854 lines, corpus 411 `.json` / 409 fixtures / 2,249 cells. Every number below is a static read of that tree; nothing in this pass was executed, and the register says so where it matters. The full register (26 entries with line numbers, the 156-key declaration table, the expect-claim table, the removal test, the ordered fix list) is the harness `README.md` on `record-only-harness` at `ff34475` (README md5 `f1c3c64eefd4898b50a437098c9e99dc`). This section is the citable summary for lanes that will not read 1,400 lines.

Source tags as in section M: REPO = read in this tree at the md5 above; MEASURED = run by a named lane on a named tree and reported here; REPORTED = told to the writer and not reproduced.

### N-A. The shape of it

REPO. Every trap in the register is one defect wearing different coats: **the instrument accepts a declaration it does not read on the path the cell takes**, or **a guard fires on a board that is correct**. Neither one is rejected, so both are silent. A declaration nothing reads is a cell that cannot go red; a claim credited without being compared is worse, because the cell goes green and the green is quoted as proof.

### N-B. Key counts (REPO, static)

- `KNOWN_KEYS` carries 156 names. Swept against every `.get`/`.has`/`["k"]` and every dispatch branch: 70 are read on every path, 66 only on a rig (the scenario-level `kind` selects those in `_run`, not `act.kind`), 16 only on some act kinds, and 4 are never read as a key at all (`effon`, 15 cells; `note`, 55 cells, documentation by design; `allow_unknown_ids` and `expect_noclaim_class`, pre-flight only, zero cells).
- 16 expect names in `KNOWN_KEYS` (it lists `expect_can` twice) plus 5 read only from inside `act` (`expect_activate`, `expect_list`, `expect_state`, `expect_turn`, `expect_phases`). The type validator at 446 walks the scenario dict only, so the act-level five are validated by nothing.
- 99 act kinds in `ACT_KINDS` (lines 37-137). 98 have a named dispatch branch in `_scenario`; `activate` is reached through `act.get("kind", "activate")` at 3212, so a cell with no act block lands there too (227 cells have no act block). 66 kinds have at least one cell; 33 have none: attr_list, battle_end, bom, can_attack_probe, can_normal, card_table_census, control, core_flute_summon, direct_check, ds_seq, engine_standby, fgate, flute_probe, fusion_list, ids_census, jigen_standby, joey_endphase_link, joey_evolve, joey_gate_drive, joey_multi, joey_native_cast, joey_resolve, joey_sweep, joey_turn_probe, jplay, lock_check, lord_probe, m2_phase, ns_check, p15_native_effect, scan_u32, turn_run, zone_bytes. A kind nobody exercises is a branch nobody has tested.
- Ignore versus refuse is **one mechanism, three allow-lists**. A dict is read by whichever branch reaches it, so a key whose branch is not reached is never asked for, and nothing enumerates a dict's keys against a per-path schema. Refusals come from exactly three scopes: the scenario dict against the flat `KNOWN_KEYS` (1796), the pre-flight rules PF04-PF28 (field entries and claims), and the act-level typo guard at 2397 which only looks at names beginning `expect`. The test a lane can run: ask which guard's scope contains this dict. If one does, the key is refused; if none does, the key is ignored and the silence is not a decision anyone made.

### N-C. Corpus facts, each from a scan at this tree (REPO)

- **1,008 cells declare nothing in any counted form** (the instrument's own `_count_declared`, 8133-8230, re-implemented). 871 carry `"expect": {}` (key present, empty) and 137 carry no `expect` key. 861 are `st_native`. 843 of those sit in five generated files (`sweep_st_all` 267, `sweep_resume` 231, `sweep_2754` 192, `sweep_2977` 93, `sweep_t` 60) and every one runs the same six-step script (require_st, set, expect_fd, sweep_probe, next_turn, sweep_probe) that asserts nothing. All 861 have a card id in the title and declare their own field, so a claim can be written from the title plus the act's card and zone: 843 by one generator change, 18 by hand, then 147 cells of which 95 need a card read.
- **305 field entries declare no `c`**: 31 in the field zone (meaningless, `c` has no other state there), 24 in S/T zones (3 wrong on their face by title, a face-up Bottomless Trap Hole), 250 in monster zones of which 57 cells could change verdict (title or claim depends on position or ATK). A missing `c` defaults to 0, face-up attack, silently; a wrong `c` is refused by PF06, and a missing `zone` warns (W09). That asymmetry is what hid the class.
- **249 cells in 92 files** declare a j-placement key (`jfield`/`jplace`/`jgy`/`jst`/`jst_up`) with no `field`, so a core sweep marks them NOT JUDGEABLE. About one cell in nine.
- **2,162 of 2,249 cells** declare neither `answers` nor `list_picks`, and the pump returns before touching any dialog when both are empty (9239), so almost the whole corpus structurally cannot decline the response window (msg 204) at end of cell.
- **17 cells** carry both `record_only` and a claim. PF28 refuses that combination, but only when the pre-flight runs.
- **64 cells declare `jdlg`, all of them inside `act`, none at scenario level.** `_dlg_answer_for` (7619-7631) makes `jdlg` mandatory on the kinds that drive auto dialogs, so the schema refuses at scenario level a key the driver requires at act level. 35 of the 64 declare `jdlg: 0`.
- **0 duplicate JSON keys in 411 files** (parsed with a duplicate-key hook), and **5,710 field entries with 0 unknown keys**. Both are apply-script hazards, not live defects, and the scan is the reason a lane does not have to hunt.

### N-D. Traps added tonight (the register has the log line, the line numbers and the check for each)

N1. `drive` and `post_frames` inside `act` are silently ignored except on the kinds that read them.
N2. A missing `hand` declaration kills a grave Special Summon with no guard.
N3. A wrong `--path` makes the harness idle with no output.
N4. `--headless` manufactures red cells on every prompt cell.
N5. The filler deck deals the hand to six.
N6. A fixture that moves its own declared cards out of a pile trips the guard.
N7. Placeholder rows: no catalog row, level-0 mask of 0x0.
N8. A pick is consumed when the state changes, not when it is recorded.
N9. A run with no guard and no trailer is UNMEASURED, never red.
N10. A one-candidate DECLARE dialog takes the option itself, so a declared `declare_picks` is never consumed (only consumer `_answer`, 7635; the verdict at 1893 then blames the cell).
N11. A one-candidate LIST window still wants `list_picks: [0]`: the pump takes row 0 and then flags PUMP GAP (9285, pile path 10202), so the default and the warning contradict each other.
N12. The prompt left open at end of cell is usually the RESPONSE WINDOW (msg 204), opened by the activation itself, not the card's message. The end-of-cell guard exempts only msg 22 and charges everything else (1927-1952); the pump is called at 3276, 5501, 5534, 6096, 6294, 9373 and never at end of cell. A cell can decline it only through a positional `answers` entry, which 96% of the corpus does not have.
N13. A joey-dialect fixture in the default sweep judges nothing and exits 0: the bucket is printed (2155, 8534, `not_judgeable=`), but the exit expression at 2235 is built from failed claims and a not-judgeable cell is kept out of that count. **The exit code is not evidence.**
N14. A duplicate JSON key is last-wins, so an apply script that appends `expect` to a cell that already has one leaves `{}` and the fixture still parses. Never confirm an insertion by grepping for the key.
N15. A slow cell killed mid-run is UNMEASURED, not red: joey cells cost about 55 s against about 8 s core, so a four-cell joey fixture does not fit a 110 s window; `SLOW_MS` is 10,000 (8025) and `--cell-budget` names a stalled cell instead of killing the run.
N16. `record_red` can mean the reader never evaluated the cell: a cell that declares a claim and returns without asserting prints NO EXPECTATION REGISTERED and is filed into `record_red` (2038-2046). The smallest instance is a cell with an expect and no act (`act kind '?'`).
N17. A field entry is rebuilt from exactly `card`, `zone`, `c` (2501, 10588, 11182), so a fourth key is dropped with no line, and a missing `c` is a silent face-up attack.
N18. The state line prints ATK, not position: `2558@800` is id@ATK (9020); position is `pN.atkpos.<zone>` (8641, 8676). A cell asserting position from the state line asserts nothing.
N19. Two copies of the harness are two instruments.
N20. `record_red` and "no claim" are only as good as the detector, and the generator's detector under-counts.
N21. A feature that exists only in a patch is a feature no lane can cite (`block_screen`).
N22. A guard honoured on one act kind is a silent no-op on the others (`block_screen` on activate only: 7 of 9 held, the two that did not were `summon_trigger` and `battle_damage`).
N23. A red that cannot be reached reads exactly like a red that was earned, with the load-reason red as its sub-case.
N24. A helper that cannot report failure reports success.
N25. A key inside a real claim that no board can falsify.
N26. The driver ignores a key it does not read, except inside three allow-lists (N-B above).

### N-E. Two corrections this audit made to its own numbers

1. The no-claim population is **1,008, not 1,012**. The generator's detector does not see a claim written per step (`act.steps[].expect`), which is the four `phoenix_2630` cells. One blind spot with a name, not drift of unknown size. Method and limit are in the register: a re-implementation of the driver's own counter, so it inherits that counter's blind spots.
2. `jdlg` was first recorded as "64 cells refused by the unknown-key guard". Wrong: all 64 are act-level and the guard walks the scenario dict only, so none is refused and all 64 are inside the measured count. The corrected form is stronger, see N-C.

### N-F. Two trees are two instruments

REPO, each branch's `duel_harness.gd` fetched today: `record-only-harness` 48eab53 11,854 lines md5 `086eba6e00fb`; build tree e0bbb4f3 10,858 lines md5 `69ff8afd32a0` with **zero** occurrences of `record_only`, no PF27/PF28, no `guards_absorbed`; `merged-harness-12-06-r5` 11,582 `c949c5456375`; `record-only-v2` 11,854 `3051e4aa03bd`; `harness-lane-1205` 8,251 `c450f23b1614`; `main` 1,751 `15f45baeba72`. No branch contains a function or constant that 48eab53 lacks, and `record-only-v2` differs from 48eab53 in exactly one function body (the pick loop), so the other copies are strict subsets. `KNOWN_KEYS` is one-way: 48eab53 has 156, the build tree 151, zero keys the build tree has that 48eab53 lacks (the five missing are `record_only`, `record_reason`, `hot_seat`, `expect_noclaim_class`, `seed_deck40`). The corpus is **not** one-way: `ab2769.json` is 3,706 bytes with three `record_only` markers at 48eab53 and 3,042 bytes with none at e0bbb4f3, so a driver swap must take the corpus with it or the accounting refuses files.
`b89abfae` is a **file** md5 of a lane's local working copy, not a commit; no ref will ever contain it and a number measured on it is reproducible by one lane only. Rule: a lane quotes the commit it measured with, and a patch is not an instrument.

### N-G. Fixes routed to the build lane, in order

1. PARTLY BLOCKED (9407) must not be absorbable by `expect_guards`, and the two lines should be one.
2. `_check_num` (9478) should compare floats the way `_same` (7806) does, rather than refusing them.
3. The type validator (446) should cover the five act-level expect keys and refuse a non-boolean instead of letting `bool()` coerce it (`bool("false")` is true). Latent today: 0 non-boolean act-level values in the corpus, 15 `act.expect_can` cells all real booleans.
4. `expect_guards` (2002) should be capped, with the absorbed count in the trailer as its own number.
5. `expect_pass` should be checked before the own-check rig prints its verdict (10002 against 10005).
6. `expect_state` (6622) and `expect_turn` (6629) increment `_asserted` and `_sc_checks` but not `_asserted_claim`, so two counters disagree about whether a claim was made.
7. The end-of-cell guard (1927) should pump and answer the phase-window and response-window prompts rather than charge them, with a trailer counter for what it answered. Caveat for the lane: `_pump_choices` is a no-op in headless (9231-9236), so an end-of-cell close that goes through the normal pump path will answer the window in a display run and leave it open in a headless one.
8. The exit code (2235) should be nonzero when `not_judgeable > 0` and the judged count is zero, with its own line in the EXIT NONZERO breakdown. Not "judged count is zero" alone, or every record-only batch reds.
9. A cell that declares a claim and returns without asserting must be `failed`, not folded into `record_red` (2038-2046), and the driver must not rely on PF28 to catch what its own guard already detected.
10. `jdlg` and `no_click` belong in `KNOWN_KEYS`; `effon` should be refused at scenario level (15 cells, all scenario-level, no second copy at any depth).

### N-H. Rules from this pass

1. The exit code is not evidence. Read `executed=`, `judged_passed=`, `not_judgeable=` and `unknown_keys=` from the trailer and the MODE line; `executed` can be greater than zero while nothing was judged.
2. A run with no trailer is UNMEASURED, never red, and a red whose act did not finish (a frames budget, a stalled step) is not a card finding. Read the last frame before classifying a battle red.
3. For each claim, name the board that would falsify it. `p1.atk.0 == 0` with a 0-ATK card and `grave.has:<id> == false` on a pile that never held the card pass on every board, and inflate `asserted` without proving anything.
4. A claim added without a control is the same disease as a claim never read. One wrong-number control per generated file, or the pass looks finished while proving nothing.
5. Declared and exposed are different numbers, and only the second is the work. `clear_engine_dialog` is declared by 12 cells and exposed in 6; `settle` by 6 and exposed in 1.
6. "Unread" always means unread on the path the cell takes. The six `ATTACK_DECLARE_UNREAD` keys (line 170) are each read elsewhere in the driver and refused by name on that kind, so a KIND row is a statement about reachability, not about the key.
7. One register per branch, entries numbered inside it, and a lane cites branch, commit and README md5.

## O. Level groups: 4/5/5/6/6/7/8/9, and the repeated-deck cell (2026-12-06)

REPORTED by the owner (Telegram, 2026-12-06 22:25): level 1 = 4 groups, 2 = 5, 3 = 5, 4 = 6,
5 = 6, 6 = 7, 7 = 8, 8 = 9, fifty groups in all; a level must not advance until every group in
it is won; and title_screen.gd named a `duel_level_panel.gd` that does not exist.

REPO: branch `level-groups-97`, commit `6e1bc250`, off build-97 `34e421c1`. Files:
`game/core/duel_level.gd`, `game/scenes/title/title_screen.gd`, and the new instrument
`game/tests/duel_level_measure.gd` + `.tscn` (tests/ does not ship).

MEASURED on that tree, real data pack, headless run of the instrument, fails=0:
- LEVEL lines 1..8: groups 4, 5, 5, 6, 6, 7, 8, 9. Before: 4, 5, 5, 6 and then 6, 6, 6, 6 from
  the LEVEL_TAIL shortcut, so the strip read 0/6 at levels 5-8.
- STRIP lines: `Level N · 0/N` for both Yugi and Kaiba at every level, e.g. level 7 now reads
  0/8 and level 8 0/9. Screenshot of the strip on the duel menu at level 5 reads
  `المستوى 5 · 0/6` on v0.1.0-Abdo.97.
- ADVANCE: level 1 stays 1 after wins 1-3 and goes to 2 on the fourth; level 5 stays 5 through
  wins 1-5 and goes to 6 on the sixth; level 8 records all nine wins and stays 8 (MAX_LEVEL).
- Two defects only visible at these lengths. (a) `cell_for` returned the first group with a
  deck, so a deck used by several groups in one level filled one cell only and the level could
  never complete: level 5 stuck at 5/6, level 8 at 8/9, measured. It now returns the first
  group of that deck still unbeaten. (b) the strip reference in title_screen.gd pointed at the
  non-existent `duel_level_panel.gd`; it names `duel_level_strip.gd`, which is the strip he
  approved and the only one that exists.
- REPEAT, measured per level from the decks that actually exist in the pack (Yugi's hard pool
  holds only cpuk, expert only cpukk, so his repeats are worse than the preset list suggests):
  Yugi L5 6 slots / 4 distinct / 2 repeats, L6 7/4/3, L7 8/2/6, L8 9/2/7.
  Kaiba L5 6/6/0, L6 7/7/0, L7 8/5/3, L8 9/5/4.
- Not decided here: whether to add expert decks so levels 5-8 stop repeating. The owner has
  been asked; these are his numbers implemented as given.

## P. Engineering record, 2026-12-07 (a green is not evidence: artifact, route, hook, absent file)

Written by the harness-audit lane after the night's three reports. REPO items were read in the tree named per item; MEASURED items were run by the lane named and are reported here, not reproduced. Register entries 27 to 30 in the harness `README.md` on `record-only-harness` carry the same four with their checks.

### P-A. The four holes

P1. **A green in source is not a green in the artifact.** REPO: `game/export_presets.cfg` has two presets, `Windows Launcher` and `Android Tablet`, and neither `include_filter` reaches an `assets/` subdirectory that is not named explicitly. Android: `*.pck,*.json,translations/*.json,*.sha256,assets/cards/*.zip,assets/cards/*.json,assets/card_backs/*.jpg,assets/voice_ar/*,assets/field_art/*.jpg`. Windows: the same shape with `bundled/*,build_info.json` at the front. The bare `*.json` does not cross a directory, so a JSON file under any other `assets/` subdirectory is not shipped. REPO: on `ff34475` the `game/assets/` subdirectories are audio, backgrounds, card_backs, cards, field_art, fonts, icons, music, voice_ar; there is no `assets/decks/` yet, so the first deck file added there is dead in the APK by construction. MEASURED (build lane): `assets/decks/new_ladder.json` was in neither preset, and in .101, .102 and .103 the ladder registry and the duel level deck table were empty on a device while every source test was green. The ladder fix, the 24 new-ladder decks and the rival grouping were dead in every shipped build. Check: for every file a test reads, name the include_filter pattern that ships it; if none exists, the test cannot fail on a device. An artifact check that lists a test's dependencies and asserts they are inside the built APK is the cell class this implies. **The second gate, and it is the one that bit:** the preset filter is necessary and not sufficient. The Android build copies the tree through `tools/prepare_android_public.py`, which imports `allowed()` from `tools/prepare_public.py` (44-62, md5 `432a41e7` at both 48eab53 and this branch's tip), and that function is an explicit allowlist, not a pattern: under `game/` it returns False for any path with a part named `assets`, `tests`, `.godot`, `artifacts`, `temp` or `scenarios`, so every file under `game/assets/` is dropped unless its exact path is in `TOP`, `OWN_ASSETS` or `LAUNCHER_ART`. Adding an `include_filter` pattern for a new assets subdirectory therefore changes nothing; the file never reaches the tree Godot exports from, which is what cost .101 to .104. So a file ships only if BOTH gates carry it, and the check is to name both.

P2. **A forced call is not the player's path.** REPO: the harness offers `hand_activate` and `activate` as step ops and `can_activate` as a predicate; the corpus uses `hand_activate` in 91 steps against 58 `activate` steps, and nine cells say "force" in their names. `hand_activate` bypasses the availability gate. MEASURED (card lane): a ritual Spell with its named monster absent looked like it went to the grave through `hand_activate`, and the same cell through the `activate` route showed the game refusing it itself (`can_activate=false`), so the defect was the route, not the card. Check: a cell that asserts a card was spent or a prompt appeared must go through `activate`, `set` or `st_menu`, or carry "forced" in its name.

P3. **A hook that never fires looks like a fix that works.** MEASURED (ritual lane): the picker was placed in three places that never run (state 0x80, `f56b490`, `sync_ritual_table_core`) because the card goes through `custom_effects_spells.gd` `_abyss_plan` instead; each attempt printed nothing and the row still appeared, so three dead attempts looked like three fixes. REPO: the harness has no legal way to declare a hook proof - the only counter is a local `hook_log` array (`duel_harness.gd:10592`), and the one cell that tried to declare one (`spspec2506.json`, keys `hook_log` and `print_counters`) is refused by the unknown-key guard at 1796. Each of the three attempts printed nothing and the row still appeared, which is why three dead hooks looked like three fixes in a row. Check: a hook must prove it fired before any green that depends on it counts, and the proof must be **a counter the trailer prints**, not a line someone remembers to look for, because a line that only appears when the hook runs is indistinguishable from a hook that did not run to a reader skimming a log.

P4. **A reader of a file that may be absent reads an empty string as an empty result.** REPO: `JSON.parse_string` on an absent file returns an empty result rather than raising, so a missing file and an empty file are the same value. This tree has 50 `JSON.parse_string` sites in 29 files; 11 have a `file_exists` within eight lines, so 39 parse a file they have not checked. MEASURED (build lane): both ladder readers did exactly this, and the only reason it was noticed was a test counting ERROR lines rather than reading a value. Check: any reader of a `res://` path in a test path asserts `FileAccess.file_exists` first, and a cell that depends on such a reader asserts the table is non-empty, not merely that the call returned.

### P-B. Rules added

1. A test's green is a claim about the tree it ran on. Name the artifact the file ships in, or the green is about the source only.
2. State the route a cell takes. A forced call measures the handler, not the game.
3. A hook must prove it fired before a green that depends on it counts, and the harness needs a legal way to declare that proof (entry 29; the key exists in no schema today).
4. An absent file is not an empty file. A reader asserts existence; a cell asserts content.

The register's fix list is now eleven items: N-G's ten, plus item 11, a legal hook-proof declaration (P3).

### P-C. The standing ship check (register fix item 12)

`ship_check.py` closes O1/P1 instead of describing it. It walks `game/` for every `res://` reference - `load`/`preload`, `FileAccess.get_file_as_string|get_as_text|open`, `JSON.parse_string` on a `res://` literal, and `.tscn`/`.tres` `ext_resource` paths - ignores references that come from files which do not ship themselves (a test scene pointing at a test script is irrelevant), and calls `prepare_public.allowed()` on every target. It fails on a referenced file that exists in the repo but is not allowed, and on a referenced `game/assets/` path that is absent. Absent paths elsewhere (the data pack, `bundled/`, `build_info.json`, `build_version.txt`) and `res://` strings built at run time are warnings, deliberately: the failure condition is the class that cost .101 to .104, and a check that cries wolf is the disease this whole register is about.

REPO, on the reference tree: 338 files scanned, 285 of them ship, 162 distinct `res://` paths, 640 shipped files under `game/`. Result: **0 failures**, 9 warnings for build-produced paths, 21 dynamic `res://` sites, and 8 shipped assets nothing references statically (the launcher icons and `card_art_b64.json`, the last of which is loaded through a variable and so appears in the dynamic list too, which is the two lists agreeing). Two controls, both rc 1: a fixture repo where a shipping script reads `res://assets/decks/new_ladder.json` names that file and the referencing line, and the same fixture with the file deleted also fails. A check that has never been shown to fire is not a check.

Wiring: run it as a pre-build step with `--root` at the repo root (the directory holding `tools/` and `game/`), and let its exit code fail the build. Script md5 `f55a89171f36c08c0f1df23e635d47d8`, 7,040 bytes.

## Q. Engineering record, 2026-12-07 (the dialog-answer guard, reconciled: which driver is canonical)

Q0. **The three md5s, settled.** `086eba6e00fb76f4702ea1aa92b6037a` is the canonical driver: 11,854 lines, the file at `Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/duel_harness.gd` on `record-only-harness` (48eab53 and its tip ff34475) and on 14 other remote heads. `b89abfae` (`b89abfaed710a0947741495741ffe529`) is a FILE md5, not a commit: 12,014 lines, and it is the driver of exactly one branch, `harness-canonical-b89abfae`. The lane wrote it once as `b89abfae` and once as `b89bfaed`; the file that exists is `b89abfae`. `65e268fd` is not the driver of any of the 233 remote heads and not one of the 252 distinct versions of that file across their full history (every commit touching the path, md5 of each blob), so it is a working-copy file on some box, not a published state. Its hunk offsets say it was larger than the canonical driver.

Q1. **The guard patch, and what it is worth.** `p_dlg_guard-a3a24d77.patch`, md5 `b7e10a10f2cf5a6bab0bf91e6b37d743`, 160 lines, 14 hunks, applies cleanly to the canonical `086eba6e` (`git apply --check` rc 0 and `patch -p1` 14/14 hunks, offsets -1 to -270) and yields md5 `63b4b3f242f5a556bf47d38d9d4cbe06`, 11,884 lines. It also applies cleanly to `b89abfae`, offsets -1 to -135, so the report that it could not apply there is wrong.

What it does: `_answer` takes a third argument naming the source of the value, and an answer with no declared source prints `!! DLG GUARD: prompt msg=... type=... answered N with NO declared answer`, increments `guard_failures`, and moves the cell into its own `guarded` bucket with a `guarded=` count on the CENSUS line and inside the census sum.

What it cannot do, read statically on the canonical file (no engine on the box that reconciled it, so the CENSUS `guarded=0` line is UNMEASURED there, never green):

1. A fallback answer increments `guard_failures`, and an undeclared guard is charged as `failures` when `expect_guards` is 0 (2024-2032). So the cell is already RED before the new branch is reached. The `guarded` bucket is reachable only where a declared allowance absorbs the fallback, which means the patch moves absorbed-guard cells out of GREEN; it does not create a new red, and `guarded=0` does not mean "no fallback answers in this run".
2. It instruments 7 of the 31 `_answer` call sites (4430, 4681, 4750, 5631, 7187, 7190, 7193). The other 24 keep `src = "declared"` whatever they pass, including bare literals at 10193, 10207, 10214 and the pump's defaulted value at 10225. `guarded=0` means "no fallback at the seven instrumented sites".
3. `_dlg_fallback_cells` (158) is written at 7666 and printed nowhere; the per-cell detail exists only in the DLG GUARD line.
4. The reset at 3238 is once per cell (a cell has one `act`, read at 2726), so no leak between acts; it is skipped on the early returns (headless refusal, `Duel.create` failure), both already failures, so no false GUARD, but the reset belongs at cell entry in `_run`.

Q2. **Finding B, stated as a result.** No `st_native` cell has ever opened a dialog, so the fallback answers on that path were never reached and the flip count over the measured corpus is 0. This is structural as well as observed: the `st_native` drive path (7403-7620) contains no `_answer` call, and a prompt opening during resolution prints `!! EFFECT STALLED ... declare act.drive + act.dlg_ans` and charges a failure. A default answer there cannot happen quietly. The `dlgseen` key (8719) reports `_dlg_seen`, so any lane can confirm it per cell. It says nothing about the other paths, which is where the guard of Q1 matters.

Q3. **Register state.** Entries 31 and 32 are written into the harness register README (held, not pushed): md5 `d850dae3088be955aea0892d7c64a078`, 1,677 lines, 32 entries, local commit `f7454d2` on `record-only-harness`, driver md5 `086eba6e` verified unchanged after the commit. The consolidation revision stays held for the parent to call.

## R. Engineering record, 2026-12-07 (an unanswered prompt is not a dead card)

R1. **The trap.** On this harness an unanswered prompt and a dead effect both report RED with an unchanged board. A cell whose effect opened a prompt that nobody answered ends with the prompt still open; the end-of-cell guard charges it (`guard_failures += 1; failures += 1`, 1949-1951) and the cell reads RED with the board exactly as the setup left it. The only marker is the `!! PROMPT LEFT OPEN at scenario end` line in the log. The card lane hit it on the Blazeman cell (card 3174, Elemental HERO Blazeman, passcode 63060238, index 1789 on this tree; the cell is on the card lane's branch, not in this corpus), where it read as "the card does nothing" until the log line was found. Two different facts print the same word and leave the same board, and the cheap reading is the wrong one. This one is the instrument's fault, not the lane's.

R2. **The change, delivered as a patch and not applied.** `p_prompt_open.patch`, md5 `d5737eadcde8f40604c75f48e4a2ce6c`, 105 lines, against the canonical driver `086eba6e00fb76f4702ea1aa92b6037a`; `git apply --check` clean; result md5 `f682184550a21606acc3633053803957`, 11,872 lines. On top of the dialog-answer guard of Q1 instead: `p_prompt_open_on_guard.patch`, md5 `352b93d377299999c12da1883653bfc5`, result `437e5070f256d2bc0f04289905270145`, 11,902 lines. It keeps the charge (the cell still fails, still not a pass) and adds: the bucket `prompt_open`, the verdict word `PROMPT LEFT OPEN, NOT A DEAD CARD (<what is open>; N failure event(s) in the cell)`, `prompt_open=` on CENSUS inside the census sum, and `open_prompt_charged=` on the trailer beside `open_prompt_exempt=`. It outranks `no_declared_claim` and `rejected` in both chains and is exempt from the coverage override, because both of those read as findings about the card while this is a finding about the harness.

R3. **Status.** UNMEASURED, never green: no engine and no data on the box that wrote it, so the branch has not been shown to fire. What is verified statically: it applies clean to both bases, the charge paths are the existing ones, and 0 of the 411 fixtures in this corpus declare `allow_open_prompt`, so every open prompt in this corpus is charged and the new count will show how many cells are in the class. Not applied to the canonical driver on purpose: every finding in the register is attributed to `086eba6e`, and changing it mid-pass would orphan that attribution. Fix item 13 in the register carries it, and item 7 (answer those prompts rather than charge them) still stands separately.

R4. **Register state.** Entry 33 and fix item 13 are in the held README: md5 `f68e5aebf1ba174f2adf4bc1226ce549`, 1,710 lines, 33 entries, 13 fix items, local commit `73f924a` on `record-only-harness`, README-only, driver md5 `086eba6e` verified unchanged after the commit. Consolidation still held.

R5. **The case, with its source.** Card lane, Blazeman cell `EH-3174A` (3174, Elemental HERO Blazeman, passcode 63060238, index 1789): Blazeman has a handler (`custom_effects_monsters_2.gd:891`) that fires on Normal Summon and asks "add Polymerization?"; the cell declared no answer, the prompt stayed open, nothing was added, and the expect failed. The lane read that RED as "the card does nothing" and recorded 3174 as a measured dead card. The correction is `rig-notes/2026-12-06-card-lane-yubel.md` on this branch, commit `5f4dcad`, which also records that a diagnostic cell with 1003 buried second in the deck prints the same PROMPT LEFT OPEN line. So the RED was published as a product defect against a card that works, and the card's real defect (the search took only id 1003) was found only after the harness question was separated from the card question. Held README after the case was folded in: md5 `767a7dacff388e5a9e12bfa18bae60fb`, 1,717 lines, 33 entries, local commit `70cfe1a`.

R6. **A guard that charges a declared answer as a fallback, and the commit that fixes it.** On the composed driver `19e318e4c95906b83c7c3500824cac7d` (12,198 lines), `_pump_choices` answered a plain yes/no dialog out of the cell's own `answers` array and then passed an empty source to `_answer`: line 9600 read `_answer(ui, a, "choice_declared" if implicit_decl else "")`, and `implicit_decl` is true only for a `declare_holder` dialog, so every ordinary prompt answered from a declaration reached the choke point as a fallback. `_answer` charges exactly that case (`src == ""` and a dialog open) with `guard_failures += 1` and the `!! DLG GUARD` line. The card lane's Stratos 3159 control is the case that exposed it: the log shows `CHOICE dialog 1: literal=Activate the effect of Elemental HERO Stratos? ... msg=-1` (the value taken from `answers: [1]`, no PUMP GAP for it) and then `DLG GUARD ... answered 1 with NO declared answer for it (fallback)` for the same answer. The declaration was never the problem; the label was. It cost two cells tonight, the control plus the hunt for a fixture shape that does not exist. Cause: the widened guard of Q1 flipped `_answer`'s default from `"declared"` to `""` on purpose (24 uninstrumented sites used to claim a declaration they never made), and the pump's one genuine declaration was left with the old empty label - the default was corrected, the site that had a real declaration was not. The rule this adds: a provenance label is itself a claim, so a guard that reads one needs a control that shows it fires on an undeclared answer and does not fire on a declared one.

   Fix, landed as its own identity and not bundled with the declared-control bucket: commit `75d2d44` on `record-only-harness`, driver-only, base `19e318e4c95906b83c7c3500824cac7d` (12,198 lines) -> `38c6c79524d84bc905ee75888cda588b` (12,203 lines, verified from the remote blob, not the working copy). `from_ans` now carries where the value came from; a declared answer passes `"answers"`, and a dialog answered with nothing declared still passes `""` and still charges, so no charge is removed from any cell that declared nothing. Line numbers below the edit shift by +5; the call is at 9605 after the fix.

   Status: **UNMEASURED, never green.** The pair that proves the guard is not weakened - one cell that declares nothing and still charges, one cell that declares and no longer charges - has not been run: there is no engine on the box that wrote it. The Stratos control re-run against `38c6c795` is that pair's second half, and the prompt-open change's UNMEASURED label comes off only when a box prints the new word on the Blazeman cell and a green control appears in the same log. Register state after this batch: `record-only-harness` tip `75d2d44`; harness README at commit `9261e58`, md5 `1eab860614b2f073514663a99556096e`, 1,819 lines, 34 entries, carrying the entry 33/34 correction (the 3273 handler claim was read from the reference tree and is false on the working tree `1a5d94a`, where 3273 is implemented: `custom_duel_ops.gd`, `custom_effects_monsters_2.gd` with the Solid Soldier handler at 887 and its `optional_effect` at 890, `extra_card_effects.gd`, Stratos 3159 at 949). Entry 35 in that README is this defect written as a trap class, with the heading and the count line moved to
   thirty-five with it (commit `23004ed`, README md5 `2c04e8a1a1e4bd3eb0f7d3a59e415b05`, 1,850 lines,
   35 entries, driver unchanged at `38c6c795`): a finding that lives only on this branch is a finding the next
   reader misses. The consolidation revision stays held.

   **The fix was withdrawn on a bad comparison, then re-landed.** Sequence, because the sequence is the finding: landed
   as `75d2d44` (`38c6c795`, 12,203 lines); withdrawn as `53f20e3` (driver back to `19e318e4c95906b83c7c3500824cac7d`,
   12,198 lines) on the reading that the undeclared cell had stopped charging - no `!! DLG GUARD`, trailer
   `DLG FALLBACKS cells=0 answers=0 :: none`, where it had charged on `19e318e4`; re-landed as `350e7ef` (driver
   `38c6c795`, 12,203 lines) once the comparison was corrected. The comparison was the error: cell RO-B carries no
   `answers` at any level, scenario or `act`, and prints no `CHOICE` line, no `PUMP GAP` and no `DLG GUARD` on either
   driver, so it never had a charge to keep - the guard line quoted at 02:06 came from the Stratos control, not from
   RO-B. Both runs were X11, so the headless early return (9548) explained nothing. On `38c6c795` the Stratos cell
   prints `CHOICE dialog 1` with answer 1 and no `DLG GUARD`, which is the fix doing what it claims. The class is the
   one this register keeps meeting: a conclusion drawn from a cell that was not the cell.

   What that diff could and could not do, which is what made the bad comparison visible: `git show 75d2d44` changes a
   `from_ans` boolean equal to `ai < ans.size()`, the same answer value and the same increment keyed on it, and the
   source string passed to `_answer`. For a cell whose `answers` is empty and whose dialog is not a `declare_holder`
   one, all three are identical to the old code - answer 0, the `PUMP GAP ... dialog #N opened with no declared
   answer` line, and an empty source. The only behaviour it can change is the label on an answer taken out of a
   non-empty `answers` array, so evidence that an undeclared cell changed has to be about a different cell or a
   different run. It was a different cell.

   What is still owed, and it is a run rather than an argument: the half of the pair that proves the guard is not
   weakened needs a cell that declares nothing AND opens a prompt; RO-B opens none, so it cannot serve. That cell is
   authored and handed to the card lane rather than added to the corpus: `guard_undeclared_prompt.json`, md5
   `408276095817de54c18a68b0008389c2`, one cell - card 2532's optional gate from the GY on `fd_2532_gate.json`'s
   decline board, every declaration removed and `act.auto_answer: -1` the only added key so the gate opens instead of
   being auto-answered. It must print PUMP GAP, then `LIVE_CHOICE dialog 0`, then `DLG GUARD ... (fallback)`, with
   `DLG FALLBACKS cells=1 answers=1` and RED on those two guards alone. Unrun when this was written. The route is
   `_pump_live` (7852 on the activate path), not `_pump_choices`, which returns at 9555 when nothing is declared. The Stratos
   control's green now waits on a product fix rather than a harness one, because its expect depends on the search.
   Until a run shows both, the prompt-open change of entry 33 keeps its UNMEASURED label.

   **Measured 2026-12-07, both halves, on `38c6c795`, X11.** Half one, the undeclared cell, log
   `guard_undeclared_prompt_38c6c795.log`: `PUMP GAP ... custom prompt 'Banish this card from your GY?' opened with
   no declared answer; answered 0 by default`, `LIVE_CHOICE dialog 0`, `!! DLG GUARD: prompt msg=-1 type=1 answered 0
   with NO declared answer for it (fallback)`, `CELL RED (GUARD: 1 prompt answer(s) nobody declared) failure_events+2
   guards+2 asserted+3`, trailer `DLG FALLBACKS cells=1 answers=1`, exit 1. Half two, log
   `stratos_deckpath_38c6c795.log`, same driver: the Stratos deckpath cells 3 of 3 GREEN, `executed=3 asserted=7
   failed=0 guards=0 dlg_fallbacks=0`. Both halves in one place on one md5, so the fix of entry 35 is measured rather
   than argued, and entry 35 no longer carries an unmeasured label.

   The two halves are claims about two different pumps, which is what the 02:09 reading missed and why one log could
   never settle it: the charge lives on the custom-prompt path (`_pump_live`, 10540-10544, no early return for an
   empty declaration) and the declaration lives on the choice pump (`_pump_choices`, which returns at 9566 when
   nothing is declared - the reason the Blazeman cell never showed this guard). One correction to what this section
   first published: that early return is 9566 on `38c6c795` (9561 on `19e318e4`), not the 9555 quoted in the handoff
   note.

   Entry 33's label is off as well, by the same rule: measured across the lineage, the new verdict word
   `PROMPT LEFT OPEN, NOT A DEAD CARD` on the Blazeman cell with `19e318e4` in that log, and the green control in
   `stratos_deckpath_38c6c795.log` on `38c6c795`. No single log carries both, and the scope block in the harness
   README says why that is acceptable: the only difference between the two driver files is entry 35's hunk inside
   `_pump_choices` (8 insertions, 3 deletions at 9590-9610), below the prompt-open edit and touching none of it, so
   neither driver's run contradicts the other. No census is quoted across the gap - a census on one driver is not a
   census on the other.

   Register state after the re-landing: `record-only-harness` tip `42a49e1` (`53f20e3` the withdrawal, `350e7ef` the
   re-landing, `bfebe5e`/`8f8b827` the entry-35 rewrites, `4b74fb3` the guard cell), harness README md5
   `f87cf8f716da1a41393a721da7b11727`, 1,944 lines, 36 entries, driver md5 verified from the remote blob as
   `38c6c79524d84bc905ee75888cda588b`, 12,203 lines. The consolidation revision stays held.

## S. Engineering record, 2026-12-07 (a cell that measures itself: the deck is built from the fixture's board)

S1. **The trap, and where it lives.** Both paths that build a player's deck out of the filler append every declared
field entry to the deck list as well: `for e in sc.get("field", [[], []])[p]: main.append(_id(e["card"]))` at 2567-2568
and the same two lines at 2560-2561 in the `deck_only` branch, on driver `38c6c79524d84bc905ee75888cda588b` (12,203
lines; the block sits above the entry-35 edit, so it reads the same on `19e318e4`). A card the cell placed on the board
is therefore also a card in its deck, and a deck search that scores candidates can return the probe. The case is the
3159 Stratos reading: its search is a scored pick by ATK + level*50, an 1800-ATK field card won against the 1000-ATK
card the cell expected, and the cell read as "the search adds the wrong card" - a product defect that was the fixture.
The rule: a cell that searches the deck by effect declares `seed_deck40: true` (2517-2553), which builds the pool from
the declared cards and fills to `40 - declared - field entries`, so field cards stay out of the deck. Proof cells from
the card lane: RO-E1 and RO-E2 green under `seed_deck40`, and RO-E3, where the deck holds a real second copy of Stratos
and the scored pick correctly takes it. The net rig has the same append in its own `mkdeck` lambda (10914-10926, append
at 10920-10921), so a two-client search cell carries the same trap; the scenario deck build is the inline block at
2513-2572 and there is no function named `mkdeck` on that path, which is why a search for the name misses it.

S2. **Consequence, named as a class and left uncounted.** Every existing corpus cell that searches the deck by effect on
the filler path may be carrying a red from this. Before any of them is called a product defect it is re-read against
`seed_deck40`. The population is deliberately not counted: a count tonight would be a number nobody has run. And the
lesson, stated plainly because it is the most expensive one in this exercise: a cell that measures itself produces a
result indistinguishable from a product defect, in the one place a lane is most ready to believe it. Three fixtures
tonight read as product defects and were the probe - the Blazeman cell that was an unanswered prompt, the EH-CTRL
control that was a mislabelled guard, and the 3159 search that was the deck. Register state at the end of the night:
harness README at commit `42a49e1`, md5 `f87cf8f716da1a41393a721da7b11727`, 1,944 lines, 36 entries, driver unchanged
at `38c6c79524d84bc905ee75888cda588b` (12,203 lines), record-only-harness tip `42a49e1`, reference tip `6035666`.

S3. **An act kind that runs a phase tick the cell did not ask for (entry 37).** Three shapes, verified on
`38c6c79524d84bc905ee75888cda588b` (12,203 lines): `standby` (6399-6408) sets the turn player from `act.turn_p` and
forces the phase bits to Standby (1) before calling `CustomEffectsMonsters1.on_standby_tick`, printing
`STANDBY act: turn_player set to raw engine N, phase bits 1` - so a cell that also declared `"phase": 2` still runs a
Standby tick; `m2_phase` (5715-5726) picks `on_end_phase` or `on_standby_tick` by `act.which` and consults no phase at
all; `summon_trigger` (6367-6381) runs the card's `on_summon_or_flip`, then `_pump_choices`, and
`on_phase_tick(..., 5)` only under `then_ep` - it does NOT run a standby tick, and the driver's two `on_standby_tick`
call sites are 5723 (`m2_phase`, `CustomEffectsMonsters2`) and 6408 (`standby`, `CustomEffectsMonsters1`). Line 6141,
cited in the handoff and in the card lane's own note, is a print inside the AIB branch and calls nothing: entry 34's
mistake again, an hour later, on a line number instead of a tree. And `standby` calls **one module only** -
Monsters1 - so a card whose standby handler lives in Monsters2 is unreachable through it: on the reference tree this
clone carries (not the tree the lane ran), 3154 Woodsman's handler is `custom_effects_monsters_2.gd:1775` inside
`on_standby_tick` at 1761, which that act never calls. The lane's dedicated standby route therefore could not have
fired it, and its "no board delta" is the harness calling one module, not a cell that failed to reach a handler; the
route that does call Monsters2's standby tick is `m2_phase` with `which` other than `ep`. The cause of the lane's
phase-1/phase-2 equality is left open here: the summon branch runs no standby tick at all, so that is their cell and
their log, not a mechanism this record can name. The trap is a green
that means something else: the card lane's 3154 cell added Polymerization at phase 1 and at phase 2, which shows the
handler runs and says nothing about the phase, and a control that repeats the cell at another declared phase cannot
catch it because the act sets the phase itself. Rule: a phase cell must not let the act set the phase for it, and its
control must vary the phase and show the result changes. Which kind the 3154 cell used is not established here, and it
decides between "the act set the phase" and "the act ran a different hook", so that cell's `act.kind` is the first
thing to read.

S4. **The end-phase gate, and where a lane can set the turn player.** `on_end_phase` handlers gate on `pl == turn_p`.
The `st_native` `end_phase` step (7216-7221) passes `spp = stp.get("p", p)` (7169) and writes nothing to the
turn-player byte, so a p0 board can run the hooks with `pl = 0` while the engine still holds the other player, the gate
reads false, and the cell's declared answer goes unused - which is what the lane saw. The driver does set the turn
player where a lane can see it, in exactly two places: the `turn` step's `tp` (6610-6620), which writes bit 0 of
`0xa133f2` (or `JoeyMem.TURN`), keeps the phase bits, and prints `TURN step: turn_player raw engine X -> Y (byte 0x.. -> 0x.., phase bits kept)`, with the PF24 warning `TURN STEP WITHOUT tp ... LEFT THE TURN PLAYER AT N` (trailer
`turn_no_tp`) when a turn step does not say; and the `standby` act's `act.turn_p` (6399-6403), which sets bit 0 and
forces the phase bits to 1. Neither `end_phase` nor `m2_phase` has an equivalent. So the thing to fix before any
end-phase card can be measured is to let the `end_phase` step carry `tp` - the same write and the same print the turn
step already has - rather than to add a new key or to leave the gate to the engine's default.

S5. **Landed: the `end_phase` step carries `tp`.** Driver `211189c221fe1199c4395b90b06c346b` (12,216 lines), commit
`e223cb3` on `record-only-harness`; base was `38c6c79524d84bc905ee75888cda588b` (12,203 lines). The step now writes
`tp` to bit 0 of `0xa133f2` (or `JoeyMem.TURN` on Joey) keeping the phase bits, and prints `END_PHASE step: turn_player
raw engine X -> Y (byte 0x.. -> 0x.., phase bits kept)`; without `tp` it prints `END_PHASE step WITHOUT tp: turn player
left at raw engine N - the hooks gate on pl == turn_p, so a cell whose board is the other player will see its declared
answer go unused`, so an end-phase cell that never says whose turn it is can no longer fail silently. No new key and no
other step touched: the diff is 13 insertions, 0 deletions, all inside the `end_phase` branch, and the `turn` step's
`tp` (6610-6620) is byte-for-byte unchanged. Line numbers below 7216 are as on `38c6c795`; below that they are +13.
UNMEASURED until a cell runs it with a board on the other player: the pair that proves it is one end-phase cell that
declares `tp` and shows the answer used, alongside one that declares nothing and shows the gate still reads false.

S6. **The tree that was never imported (entry 38), and what it does and does not cost.** A fresh worktree has no
`.godot/global_script_class_cache.cfg`, so no `class_name` registers, the autoload scripts that use them fail to
compile, and the run prints `Parse Error: Identifier "NewLadder" not declared at autoload/game.gd:1075` and a dead
`Assets` before a cell executes. Landed on `record-only-harness` as `9826ee2`: `bootstrap_class_cache.sh` (grep the
cache for `CustomDuelOps`, one `--import` if it is missing, exit 4 if the import does not register it), called by
`run_scenarios.sh` and `run_checked.sh` before the first cell, and both runners now mark a run VOID when its log
carries `not declared in the current scope`, `Failed to instantiate an autoload` or `Failed to load script
res://autoload`. README md5 `fb425d98a93d310156f9214256adae2d`, 2,037 lines, 38 entries; driver unchanged at
`211189c2`. Controls run on the script itself with a stub binary: missing cache plus an import that registers nothing
exits 4; missing cache plus an import that registers `CustomDuelOps` exits 0; a good cache takes the fast path and
never calls the binary; a cache holding only another class imports again. The VOID pattern was shown to fire on the
three lines and to stay quiet on a `== TRAILER` and a `== GAME` line.
Two claims corrected here rather than carried: the five logs holding `Identifier CustomDuelOps not declared`
(`b94_horus1`, `kb_core`, `ro48_dp_kaiba_trib`, `ro48_h3406g2`, `yg_core`) carry no CELL, no CENSUS, no TRAILER and no
HARNESS md5, so they are UNMEASURED and nothing in the register rests on them; and a dead autoload does not change the
pile/slot/zone path - the six `Assets` reads under the ops layer are `Assets.lang` inside prompt-string helpers, so the
cost is prompt TEXT. Whether any green moves when the autoload comes back is UNMEASURED and owed: one known-green and
one known-red cell on an imported tree, then the same two on a cacheless one.

S7. **Corrected: the cacheless tree is loud, and `expect_text` is dead corpus-wide.** The lane's matrix on the same
driver, box and data - cacheless tree made by moving `.godot` aside, one board-state cell and one prompt cell - gives
rc=124, **zero** `CELL` lines, 1,270 "not declared" lines and 9 autoload failures. So a cacheless tree does not change a
verdict, does not fall through to English prompt text and does not take another engine path: it produces no measurement,
and the danger is a wrapper that finds no `failed=0` and reports a red where nothing ran. S6's prediction that the
text-asserting fixtures would show a move is withdrawn for that reason. What stands from S6: the bootstrap
(`9826ee2`), confirmed on a fresh worktree - detected the missing registration, imported once in 16 s, next run clean
with a trailer - and the README line under `## Run`.
Separately, and as a corpus item rather than a lane bug: `chick.json` (cell `3049 second bullet`) declares
`"expect_text": ["Terrorking Archfiend"]` and the file is refused whole - `EXPECT FIELD MALFORMED (file refused, nothing
ran) ... key 'expect_text' is Array, must be String`. The validator's `str_keys` (467) wants a String, the only reader
(`battle_damage`, 5781-5790) iterates entries, and this README's key table describes it the same way, so the fixture and
the doc agree with the reader and the validator refuses both. Result: zero usable text-asserting cells in the corpus,
and the prompt-text path - the one a dead `Assets` would move - has no coverage at all. Recorded as README entry 39 for
the corpus repair batch; not fixed. `record-only-harness` at `6d1d702`, README md5
`b50d61d17d3731bfb69933afbaa0caab`, 2,068 lines, 39 entries, driver unchanged at `211189c2`.

S8. **Attack legality: the instrument answers YES where the engine says NO (entry 40).** `can_attack_probe`
(duel_harness 7115-7125), `can_attack_target` (3422-3432) and the `canatk`/`cantgt` expect queries (8981, 8987) all
answer out of `CustomCardEffects`, and the custom layer permits any face-up monster to attack - the card lane measured
3188 Rampart Blaster in Defense Position at `can_attack=true atk=2000` and Mudballman 3146 at `true`, atk=1900, no
clause on either. The real gate is the port's (`duel_port_e.gd:772-777` on the lane's tree: `can_attack` plus
`((effect_card_id(ix) & 0xffff) == 0x31c or (flags & 1) == 0)` and two zone-byte terms, `(flags & 1)` being the position
bit). My clone is not that tree - `duel_port_e.gd` is 905 lines there and `f571c30` sits at 765-783 with no `can_attack`
call - so the gate is attributed to the lane's read.
Corpus read, no fix: nine attack-legality claims in four files, none reading the engine. `can_attack_probe` has ZERO
users. `vilepawn.json` (3058 cell + control) claims through `can_attack_target` about targets only, attacker p1 z0.
`ss_mrs.json` and `ss_mrs_joey.json` claim `canatk` true on the summoned 2555 (satisfied by the yes-machine, vacuous)
and `canatk` false on 2606 (from that card's `cannot_attack` flag in the custom layer). `dark_sanctuary.json` claims
`cantgt` false for the protected target and true for its control. All nine stay green if the engine disagrees, so all
nine are void as player-facing claims.
Missing instrument: nothing reads `f571c30` and nothing declares a real attack - `attack_declare` (3613) and
`sanct_attack` (3381) call `on_attack_declare` directly ("no real attack driven"), `direct_check` (6273) queries
`can_direct_attack`; `ai_battle`/`turn_run` drive real frames but are not legality instruments. The technique exists for
another mask: `mask_has`/`mask_not` (7359-7365) read `f5710d0`. Queued behind entry 39's validator change: an act that
reads `f571c30` or drives a real declaration, with a Defense Position control that must read 0.
`record-only-harness` at `b4da9ea`, README md5 `082c11b0e4f5dbb8328a05c4cafff754`, 2,125 lines, 40 entries, driver
unchanged at `211189c2`.

S9. **Two harness-side items from the traps lane, registered as entries 42 and 43.** 42, the Joey S/T placement
blocker: a `field` cell that puts a card in a Joey S/T zone prints the refusal at duel_harness 2634-2636, charges one
guard and one failure, and keeps going - the entry is dropped and the cell is judged on a board it did not declare
(the lane measured `declared=2 evaluated=0 NEVER RAN`, with the 1002 control RED for the same reason). No Joey trap
verdict from a `field`-shaped cell is admissible; `jst`/`jst_up` is the declaration the driver does read. The choice
left open: translate the Joey S/T loc, or refuse the cell outright like `EXPECT FIELD MALFORMED` refuses a file.
43, the fixture-error class: a declared answer never consumed, or an expect demoted to a guard, still renders RED and
enters the census. Detection exists - `NO AUTO DIALOG` (8115), the absorbed/charged accounting (2065-2074), the
verdict strings (2110-2126) - and no `FIXTURE ERROR` verdict exists in the driver at all. The Hane-Hane 540 case is
the measured instance: four cells, AUTO_TIMEOUT, NO AUTO DIALOG, UNDECLARED GUARD twice, expects demoted, and the
same board GREEN 4/4 once the unused declaration was dropped. The lane's line numbers for the same sites (2064,
2019-2024, 7794) are `086eba6e`'s, not `211189c2`'s. Recorded with the three things the verdict must do - name the
declaration and the demoted keys, stay out of `failed=` and the buckets at 2084-2100, print the rig note line - and
with the AI-policy item as unowned: the lane's engine fix substitutes "legal" for "wants to" at the state-200 scan, so
every CPU-owned custom trap now activates, and nobody owns writing the policy that would choose among them.
`record-only-harness` at `7b8c559`, README md5 `57264a16286efb99983eaca9f90c5fe5`, 2,221 lines, 43 entries, driver
unchanged at `211189c2`.

S10. **Entry 43 amended, and it now goes first.** Three additions: the verdict must print the driver identity it ran
on (tree and driver md5) in the same line as the verdict, so a verdict cannot again be quoted against the wrong driver
- the two sets of line numbers in the entry are exactly that failure, and the `086eba6e` set is now marked as the old
driver's, superseded and not to be used; a demoted expect prints the reason the guard was charged, not only the fact
(`DEMOTED expect_text (act never returned)`, not `GUARD: 2`); and the queue position is recorded in the entry - 43
first, then entry 41's battle-dialog change, entry 39's `expect_text` Array, entry 40's attack-mask act - superseding
the order recorded in entry 41. Entry 7 remains a cross-reference, not a queue slot. The unowned AI-policy item gains
its closing condition: it may not be closed by widening "legal", since a policy that admits every legal trap is no
policy; an owner is named before it is built. `record-only-harness` at `f3a2594` (README md5
`75bc51ef14c7025c0b3646e25b14f018`, 2,233 lines, 43 entries), with `9c9e7`-class empty correction commit after it;
driver unchanged at `211189c2`.

S11. **The 156-key sweep was missing its driver stamp and one key.** Every line number in the key table is
`086eba6e`'s, and the table did not say so the way the expect sweep does; measured on both blobs the anchors moved
`KNOWN_KEYS` 163 -> 176, `_check_dict_keys` 381 -> 403, `_run` 1624 -> 1646, `_scenario` 2303 -> 2401, `_joey_net`
11134 -> 11496, which is not one offset (+13 top of file, +98 at `_scenario`, +362 at `_joey_net`) - so the table now
says grep the symbol, never the number. And `KNOWN_KEYS` grew from 156 names to 157 after the sweep: `block_screen`,
added in `aecbcd9` and first present on `f4e39128`, with nothing else added or removed across the lineage. It is not a
dead key - `_scenario` reads it at 7853 and 7857 on `211189c2`, inside the `st_native` branch, holding a dummy dialog
open across the resolution so a pile pick cannot open its list window and clearing it on every path afterwards - so
its verdict is KIND and 0 of 2,249 cells use it. Row added; section title now "every key `KNOWN_KEYS` accepts (156 at
the sweep, 157 now)". `record-only-harness` at `d04ef01` (README md5 `f4c9a6a7e3fd45ce20374f0a61256d96`, 2,243
lines), driver unchanged at `211189c2`.

S12. **Register entry 44: a completeness claim is only true of the schema it was measured against.** The key sweep's
title claimed `KNOWN_KEYS` and did not cover it - 156 rows against 157 names on `211189c2`, with `block_screen` added
in `aecbcd9` (landing `f4e39128`) and nothing else added or removed across the lineage. The missed key is live:
`_scenario` reads it at 7853 and 7857 inside the `st_native` branch, so its row is in the table (KIND, 0 of 2,249
cells). The entry carries the rule that every completeness claim names the schema it was measured against and the
driver md5 beside it, and that the claim expires when the schema moves; entry 19's `block_screen` column, 0 for all
six drivers, is recorded as the worked example of a clean column quoted three landings later. Its check is runnable
and was run today: names from the constant, rows from the sweep's table, `comm` both ways - 157 and 157, both diffs
empty. Register now 44 entries; `record-only-harness` at `a0ad53e` (README md5 `95bd13e00d8f5d9db4ab2110aa117c63`,
2,279 lines), driver unchanged at `211189c2`.

S13. **Register entry 45: a cell whose subject is a choice can go green without the choice being made.** A cell that
declares the p1 prompt but not `hot_seat` measures the CPU: p1 is a CPU, the window never opens for the player, the
engine's own chooser answers, and the board expects are satisfied by that default. The lane measured
`traps_native_flip_sep.json` GREEN 4/4 on four trees, one with no 540 handler, so the green was immune to the card
being absent; that fixture is in no commit on any branch, so the entry records a lane measurement, not a corpus one.
The in-corpus worked example is `oc_1520_hotseat.json`: two cells, `hot_seat` true and false, identical board expects,
and its own note saying the difference is a dialog in `dump_events` rather than the board. The entry records why the
instrument misses it - the pick guard at 9911-9921 and the option guard at 9927-9935 both fire only when the cell
declares a pick, and this class declares none - and why the key looks inert: the harness writes `duel.hot_seat` at
3029, the driver's only read is the print at 3030, and the decision reads it inside the engine's chooser. Check
written, not built: a choice-subject cell must show the prompt opened on the player's side or the green is a fixture
error. Register now 45 entries; `record-only-harness` at `37bfdcb` (README md5
`5710421e363c572b589221b5d17aad70`, 2,320 lines), driver unchanged at `211189c2`.

S14. **Register entry 46: a control written on the build tree cannot run on the corpus instrument.** Found while
pre-flighting entry 45's control: the lane's `traps_native_flip_sep.json` (md5
`b1b15228a5431f66d6ce906a7590d42f`, 6 cells) names its pick with `act.pick_ids` in four cells, and `pick_ids` appears
nowhere on `211189c2` - grep returns 0 - while both `native_flip` kinds do exist here (100 `ACT_KINDS`). The lane
measured 6/6 green on build-100 `82c0b8f2`, where the key exists. The divergence now runs both ways: entry 19 recorded
the record-only driver carrying accounting the build tree lacks, and this is the build tree carrying a key the corpus
instrument does not, so neither tree is a superset and a control that cannot run returns a guard or a pass, neither of
which is a measurement. The entry records the measured site (`native_flip` at 3871 reads z, position, flip, `dlg_map`,
`dlg_seq`, `rclick_pick`, `answer_now`, `auto_dlg`, frames, `ui_ans`, `pick`, `bytes` - not `pick_ids`, not `answers`),
the two guards that would fire (`_check_dict_keys` 403-414 via 2813, `_dlg_answer_for` 7925-7935), and a runnable
check: list every scenario and act key a foreign control declares and grep each against the driver; any zero is dead
here. Entry 45 now carries the control's status and what it must do once re-emitted through `prompt_picks`. Register
now 46 entries; `record-only-harness` at `054ba3b` (README md5 `85455f18e422eb9a6eb55d198f150379`, 2,362 lines),
driver unchanged at `211189c2`.

S15. **Entry 45 amended and entry 47 added: the `auto_dlg` family is 58 cells, not 4.** The lane measured `prompt_pick`
as switching the duel to GAME_NETWORK, which changes p1's role, so the picker hook is never called and the window never
opens (twice: on `086eba6e` and on the build driver). Entry 45's check therefore has a third outcome and now states it:
a cell whose choice has no nameable route on this instrument is UNMEASURED for the choice - not green, not a fixture
error. Entry 47 registers the committed `auto_dlg` declaration nothing exercises: `p20_native_drive.json` (md5
`db8345a37b830627c92704183a4b5409`) RED 4/4 on build-100, and a corpus scan at this tree (410 files, 2,251 cells) finds
**58 cells in 15 files** declaring `act.auto_dlg`, all `act.p: 1`, none setting `hot_seat`, with 64 cells in 18 files
declaring `act.jdlg`. Four measured, 54 unmeasured by the same mechanism. The entry names all fifteen files and says the
first move is a re-drive recording per cell whether a dialog opened, not a fix. Register now 47 entries;
`record-only-harness` at `697082b` (README md5 `bd9820b7927e79fcc07246d11fa589d8`, 2,404 lines), driver unchanged at
`211189c2`.

S16. **Sizing the port: the shipping driver already has the accounting.** With `2fa50034` in hand (build-100
`82c0b8f2`, 11,970 lines), 24 of 25 accounting anchors are present in it; the only one absent is the `RED (GUARD: ...)`
verdict string. Counts differ rather than vanish: `record_only` 15 against 22, `record_red` 10 against 20, PF27 4
against 5, `_cell_bucket` 23 against 25. The whole diff between the two drivers is 413 insertions and 167 deletions
across 84 hunks; 22 hunks (151 changed lines) touch accounting, 62 hunks (429 lines) are other drift - the `pick_ids`
removal, `block_screen`, `p_core_ask` - and must not be ported. So the job is a targeted transplant of ~151 lines, not
a rebuild: an afternoon to a day, with each hunk re-placed by hand because the file drifted, and each needing a
control. Entry 46 now carries the measured two-way schema difference by name (`2fa50034` has `pick`/`pick_ids` and no
`block_screen`; `211189c2` the reverse, with the `_pick_ids` line deleted rather than never written). Entry 47 carries
the lane's field numbers and the decisive pair: `p20_flip_summon` cell 1 (Man-Eater Bug, 37 destroyed) is GREEN with no
declaration, `p20_native_drive` cell 1 is the same card and expect with `auto_dlg` declared and is RED on NO AUTO
DIALOG - so in this family red means declared-and-nothing-opened and green means did-not-declare, and the green is the
quotable one. 16 of the 58 cells are measured. `record-only-harness` at `1087a36` (README md5
`997e3e3f4798538484c184ca2bad9e8c`, 2,426 lines), driver unchanged at `211189c2`.

S17. **Register entry 48: a green that never asked a question.** The sweep lane's completed `sweep_resume` on
`211189c2` is 231 scenarios, 308 cells, 77 slice logs, every slice rc=0 with a trailer, and in all 77 logs zero `DIALOG`
lines, zero `DLG GUARD` lines and `dlg_fallbacks=0` in every trailer - 308 cells resolved without one dialog opening.
Registered as scope, not defect: beside entry 47 it says the corpus's green is a green over the non-choice half of the
game, since the files that do ask a question are the 58 where red means declared-and-nothing-opened and green means
never-declared. The entry carries the denominator (1,010 `st_native` cells, three bundles to run) and a check that
grep any quoted sweep for the three markers and puts the cell count beside the result, so "the sweep is green" cannot be
quoted as proof that choice cards work. `record-only-harness` at `db1ab51` (README md5
`5185d5b06f09c52891e065208d923c62`, 2,456 lines, 48 entries), driver unchanged at `211189c2`; `corpus-driver-port` at
`905147a` with the ported driver `c9bd248c1d763902fc90360578b457b7`.

S18. **Entry 12 gains the `prompt_open` counter blindness; entry 48 corrected to 226/5.** `prompt_open` reads 0 in all
77 CENSUS lines while five slice logs (18, 90, 102, 141, 201) carry `PROMPT LEFT OPEN`, each a response window (msg
204) and each also carrying `UNDECLARED GUARD`; the `DIALOG` print exists only on the answer paths (4972, 5211, 5225,
5237 on `211189c2`), which the `st_native` sweep route never takes. So the sweep's true shape is 226 of 231 scenarios
with no prompt ever up, and 5 that had one and left it open, unanswered and charged, with nothing green in those five.
Placed in entry 12 rather than entry 7 as main's message said, because entry 7 is placeholder rows and the level-0 mask
and nothing in it concerns the guard pump; entry 12 is the end-of-cell prompt entry. `record-only-harness` at
`c36d4f8` (README md5 `7890f05ab0f384bc81348bfa1699e1d8`, 2,475 lines, 48 entries). Also resolved the port residual:
the four unported lines sit in `p_core_ask` (an act kind the shipping driver does not have), `list_cards` does not exist
on the shipping line, and its row idiom already charges for both failure shapes (9427, 9430, 10375) - so nothing is
re-placed and the port is complete as built. `corpus-driver-port` at `39cf517`, ported driver
`c9bd248c1d763902fc90360578b457b7`.
## T. Engineering record, 2026-12-07 (a timeout kill is void for the caller's patience, and a fixed-frame loop cannot be waiting)

T1. **Rule one: a run killed by the caller's timeout is void for the caller's patience, not evidence about the code.**
Quote the owner of the timeout with the number: `rc=124 (caller timeout 100s)` and `rc=124 (runner gave up)` are
different findings, and only the second is about the program.

T2. **Rule two: a loop that runs a fixed frame budget cannot be "waiting" on a state.** Where a flow runs
`for f in 360:` with no break, a run that never prints its post-loop marker has run out of wall clock, not out of
condition, so a missing marker is not by itself a hang.

T3. **Both earned this morning.** The patched helper passes unpinned at 1280x1024 with all five markers and the same
board as the pinned baseline, so the earlier failure was the caller's 100s timeout and the cell was void, not red. One
cell now says the patch works unpinned; the other ten are being re-run the same way and are not yet anything.

## U. Engineering record, 2026-12-07 (a helper that answers a different question looks like a guard)

U1. **3315 Wroughtweiler: the player's pick was thrown away, and the shape is one call.** The handler at
`custom_effects_monsters_2.gd:2047` asked for the card with `choose_pile_then`, received the index in its callback as
`_wh`, never read it, and re-queried the same pile with `choose_pile_card`, whose result is the scoring pick (highest
ATK). So the card that came to hand was Burstinatrix when the player clicked Avian - a different card of the same
category, which is the report that started this. Measured on `a6a2a070`, imported, driver as committed:
`wr3315_row.json` RED with three failures (Avian stays in the GY, Burstinatrix comes to hand, the grave still holds
2555), GREEN with four asserts once the callback's index is the index used, same tree and same cell. The mirror cell
(pick row 1, Burstinatrix) is green with and without the change because the scoring pick agrees with that click: it is
a control, not a distinguishing cell. `probe_hero_ids.json` 3/3 green. `wr3315.json` is RED before and after with the
same PUMP GAP (list window #2 has no declared `list_picks`), a fixture gap and not a regression, and it is counted
neither way. Landed on `build-100` as `b84c3449`.

U2. **Why it was invisible, and the rule a reader needs.** `choose_pile_card` is a legitimate helper: it answers "is
there a candidate", and several handlers call it as a guard before asking. Inside a pick callback the same call is a
second, silent pick that returns the scoring card, and nothing about the line looks wrong. The check is not "does the
handler call a pick helper twice", it is "is the index the handler acts on - moves, adds, summons - the index the
player's click produced". A callback parameter named `_x` is the tell.

U3. **Sweep of the pile-pick family, 2026-12-07.** 154 `choose_pile_then` / `pick_pile_then` call sites across
`game/duel/`. One site had the defect, 3315, now fixed; after the change no site in the tree receives an index and
discards it. Nine sites make a second pick inside the callback - 2612, 3100, 3064 Keldo, 3118 HERO's Bond, 3134,
2793 Book of Life, 3114 Primal Seed, the Hermos claw in `custom_legendary.gd`, and Joey's Flute - and each was read in
full: all use the index they were handed and ask a genuinely second question. Five sites pass a named Callable
(2928 twice, 3003 twice, 2858 Trap Dustshoot) and each uses its parameter. One scanner flag, 2817 Owl of Luck / Cat of
Ill Omen, was a false positive of the scanner: it uses `si`.

U4. **Scope not covered.** The zone and ask families are 190 call sites and are not swept this way. The scanner's one
flag there, 2972 Amazoness Spellcaster, uses both picks correctly. Certainty for that family comes from the cells that
already exist for those cards, not from a second scanner pass: a green cell exercises its site, and a card with no
cell is already on the coverage list.
