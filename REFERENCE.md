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
