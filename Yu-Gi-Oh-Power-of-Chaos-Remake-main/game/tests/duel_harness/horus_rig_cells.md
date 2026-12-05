# Horus batch: real-scene rig cells

The harness cells in `horus_batch.json` call `can_activate` directly, so they cannot see whether the
click path that reaches that code is wired. These cells do: a real duel scene, a real X11 click.

Tool: `tests/duel_harness/scene_rig.gd` (Test-screen duel, real pointer through xdotool under xvfb,
screenshots are the rendered viewport). Verbs used here: `state`, `loc P LOC I` (click a pile slot),
`actions` (read the pile action menu), `shot`.

Read-out: the pile action mask at `0xa1340a`. Bit 3 is the Activate option: `mobile_pointer._extract_actions`
maps bit n to action n+1 and `_action_name(4)` is "Activate" / "تفعيل". A real click on your own Graveyard
sets it only when `duel_port_f.gd:_m_gy_act_pick(0)` finds an eligible card, which is gated by `GY_ACT_IDS`.

## RIG-GY: Graveyard activation menu (Yugi engine, offline, player 0)

Setup for every cell: game yugi, P0 hand `[81]`, King's Sarcophagus (3400) face-up at zone 5 unless the
field column says none, the listed card in P0's Graveyard, P1 nothing. Click at `DuelGeometry.location(0,14,0)`
= (760, 360), then `actions`.

| cell | GY card | field | mask | Activate offered | verdict |
|---|---|---|---|---|---|
| RIG-GY-1 | Imsety 3401 | KS 3400 | 0x8 | yes | green |
| RIG-GY-2 | Hapi 3402 | KS 3400 | 0x8 | yes | green |
| RIG-GY-3 | Duamutef 3403 | KS 3400 | 0x8 | yes | green |
| RIG-GY-4 | Qebehsenuef 3404 | KS 3400 | 0x8 | yes | green |
| RIG-GY-5 | Exxod 3405 | KS 3400 | 0x8 | yes | green |
| RIG-GY-6 | Hapi 3402 | none | 0x0 | no | green |
| RIG-GY-7 | Ra's Disciple 3406 (not in GY_ACT_IDS) | KS 3400 | 0x0 | no | green |

RIG-GY-6 and -7 are the controls that keep the cell from passing on "any GY card offers Activate".
Screenshots: `gy_positive.png` (Hapi, mask 0x8, the Activate tab is drawn at the Graveyard edge) and
`gy_negative_mut.png` (same setup with the mutation below, no tab).

### Mutation (red first)
Delete `3402` from `duel_port_f.gd:82` `GY_ACT_IDS`. RIG-GY-2 then reads mask 0x0 (was 0x8) and the
Activate tab is gone from the screenshot. Restored with `git checkout --`; the constant is back to
`[2507, 2625, 2650, 2653, 2658, 3138, 3139, 3181, 3401, 3402, 3403, 3404, 3405]`.

### Not covered yet
Joey's own list (`joey_port_w.gd`) and the online/hot-seat path: the same click cell has to be repeated
for the Joey engine before this wiring can be called covered in all three modes.

## RIG-GY-CHOICE: the Graveyard offers a choice when more than one card can be activated

Interaction, found by driving the real scene: click your Graveyard once (the pile highlights, the Activate
option appears), click it a second time to take Activate.

Before the fix, with Imsety 3401 and Hapi 3402 both eligible in the Graveyard: the second click summoned
Imsety (the first slot) with no prompt, field `0: 3401`, Graveyard `[3402]`. The player could not summon
Hapi. That is the red.

| cell | Graveyard | click 2 | result |
|---|---|---|---|
| RIG-GY-CHOICE red (pre-fix) | 3401, 3402 | Activate | field 3401, no prompt: engine picked |
| RIG-GY-CHOICE green (post-fix) | 3401, 3402 | Activate, then the second card in the list | list opens with both; picking the second summons 3402, Graveyard keeps 3401 |
| RIG-GY-SINGLE regression | 3402 | Activate | resolves directly, no list, field 3402 |

Fix: `duel_port_f.gd` `_m_gy_act_slots` collects every eligible slot; `_m_gy_act_pick` returns the first of
that list (unchanged for the mask); action 3 with one slot resolves it exactly as before, with more than one
it opens `CustomDuelOps.ask_pile_card` on the Graveyard and resolves the slot the player picks. Headless,
CPU, replay and non-normal game modes still fall back to the first slot, because `ask_pile_card` refuses
there (same fallback rule as every other custom pick).

## RIG-SCENE-3: King's Sarcophagus second effect, both picks made by the player

Cell 3 of the harness was gate-green only: headless cannot answer its two picks. Closed here on the real scene.

Setup: P0 hand [81], King's Sarcophagus (3400) face-up at zone 5, 40-card deck whose main list starts with Hapi
3402. Clicks: an empty zone to reach Main Phase 1, hover the Sarcophagus, click it to activate, then answer the
two prompts. `wait dlg` / `wait list` (new rig verb) replace fixed sleeps so the run cannot click into an
animation.

| step | what the player did | state |
|---|---|---|
| 1 | activate Sarcophagus (hover, click) | "Choose the card to discard" over the hand |
| 2 | clicked the 2nd hand card | that card (id 8) to the Graveyard |
| 3 | deck list opens for the Horus | list window, one card |
| 4 | clicked the card | Hapi 3402 to the Graveyard |

Result: P0 Graveyard `[8, 3402]`, Sarcophagus still face-up at zone 5, no prompt left. Both cards were the
player's own choices, which is the part the headless cell could not exercise.

## RIG-SCENE-4: Imsety from hand, both picks made by the player

Cell 4 was gate-green only: headless cannot answer its picks. Closed here on the real scene (rc=0).
Setup: `hand_p` [3401, 81], deck whose main list starts with King's Sarcophagus 3400.
Drive (`c4flow2`): click an empty zone for Main Phase 1; click the Imsety hand card to select it, click it
again to activate (mask 0x8, offered); the pick list opens with the remaining hand cards by name plus
`Auto-select`; press the first row; then the `Draw 1 card?` box is answered with a real click on its Yes
button.
Result: P0 Graveyard `[81, 3401]`, King's Sarcophagus 3400 in hand. `C4B RESULT gy=[81, 3401] hand=[..., 3400] -> PASS`.
Both picks were the player's own clicks, which is what the headless cell could not do.

## RIG-SCENE-12: Exxod Fires of Rage from the Graveyard

Cell 12 was gate-green only. Closed here on the real scene (rc=0).
Setup: `grave_p` [3405], normal deck.
Drive: empty-zone click for Main Phase 1, click the Graveyard pile at (760,360), click the card in it.
Result: the card banishes itself - `P0 ... banish=[3405]` - and its second part opens the box
`Add 1 "Forbidden One" monster to your hand`, whose Yes button at (409.5,316.5) the player clicks; the hand
gains the card (deck 34 -> 33) and no prompt is left. `p0.banish.has:3405` holds with the pick made by the
player, not by the engine.

## RIG-LV8-OPP (scene, offline yugi) - LV8 must also negate the opponent's Spell

Setup: `field_p` LV8 (2593) at P0 zone 0; Dark Hole (335) moved into P1's hand with `idmv 1 335 11`; normal deck.
Drive: `idmv 1 335 11` -> `click 232 480` -> `oppflow2 yes`, which waits for the box, clicks its Yes button
with the real pointer, moves the pointer onto the LV8 card, clicks it, then samples the board every 2 s.

Measured 2026-12-05 (aaeefac tree + the rig commands in this file), twice, on different shuffles:
- Yes/No box: type 1, msg 8, card 335, two buttons 111x33 centred at (409.5, 309.5) Yes and (529.5, 309.5) No.
  A real pointer click inside the Yes rect (465, 326) closes it: `dlg_after=false`.
- After the answer the chain machine sits in f53bd50 state 10, which is the pointer step: it does nothing
  until something is under the cursor. Pointer onto the LV8 card at (369, 352) -> action mask 0x8,
  `activate_offered=true`, state 10.
- Clicking the card moves f53bd50 to state 11 and the chain resolves: at T+6 s P1's field is empty and
  `P1 gy=[335]`, P0 still `field={ 0: "2593@3000" }`. LV8 negated the opponent's Dark Hole and survived.
- `OPP2 RESULT offered=true lv8_alive=true dh_in_gy=true -> PASS`.

The earlier RED entry in this file was a rig gap, not an engine gap: the run answered the box and then read
the action mask with the pointer still on the button, so the state-10 pointer step never ran and the mask read
0x0. The engine offers the negation on the opponent's turn exactly as it does on the own side. No engine
change was made for this cell.

Consequence for every cell that asserts a refusal: the mask alone is not evidence. A refusal cell has to show
the pointer was on the card first, or it is asserting the same emptiness this cell misread.

## Chain-window scope: face-up monsters whose negate effect is unreachable

Eligibility for the response window is `f552090` (duel_port_h.gd): it scans S/T zones 5-9 (`f551dc0`), the turn
player's hand quick-plays (`f551f50`) and one set 0x5f5 monster. It never scans monsters in zones 0-4, and `f53bc40`
(duel_port_f.gd:1799) gives a field monster only the 0x5f5 action. Every face-up monster below therefore has no route
into the window, for either player:

| id | card | printed negate | relies on this window |
|----|------|----------------|-----------------------|
| 2545 | Dark Paladin | Spell activation (discard 1) | yes |
| 2593 | Horus the Black Flame Dragon LV8 | Spell activation, either player | yes - measured red both sides |
| 2635 | Silent Magician | Spell activation, once per turn | yes |
| 2638 | Silent Magician Zero | opponent's Spell/effect, w/ Shining Sarcophagus | yes |
| 2639 | Silent Swordsman | Spell activation, once per turn | yes |
| 2643 | Silent Swordsman Zero | card/effect targeting Shining Sarcophagus | yes |
| 2648 | Sorcerer of Dark Magic | Spell activation | yes |
| 2660 | The Unstoppable Exodia Incarnate | Spell/Trap activation, once per turn | yes |
| 2741 | Ryu Senshi | Normal Trap activation | yes (Trap side) |
| 2772 | Dark Balter the Terrible | Normal Spell activation | yes |
| 2785 | Tyrant Dragon | Trap effects targeting it | yes (Trap side) |
| 2965 | Chaos Command Magician | monster effects targeting it | yes (monster side) |

Does not rely on this window: 2546 Dark Paladin - Wave-Motion (printed text has no negate; its code handler is
extra), 2823 Gravekeeper's Watcher (hand effect, different path), and every set S/T negate (f551dc0 covers zones 5-9).

## Effect-level cells for the chain negates (horus_lv8_chain.json) - NOT window cells

Three harness cells pass: LV8 negates its own controller's Spell, LV8 negates the opponent's, 2741 Ryu Senshi
negates a Normal Trap. Each drives `chainlink` (which writes the entry directly, like the engine's f53b960) then
`activate` with `can: true`, and asserts `chainneg.<n>` - so they prove the card's negate works and marks the
entry once it is activated.

They do NOT prove the response window offers it: removing the zone 0-4 scan in f552090 leaves all three green,
because `activate` goes through f551a40 and never asks f552090. That is the "cell that passes on a broken card"
trap. The window is measured by RIG-LV8-OWN (scene, green with the scan, red without it).

## Open lead (unproven): the eligibility scan may skip the ask instead of gating it

`f53c2a0` states 11/13 (duel_port_f.gd) call `f552090` and then `_f_chain_advance()` in BOTH branches, with a
second advance in the eligible branch. `_f_chain_advance(2)` moves the machine one state, so the eligible branch
steps 11 -> 13 and never reaches state 12, which is the `f53bd50` ask.

Measured once, opponent's turn, LV8 face-up: the scan returned 0 for P0, the machine advanced once to state 12 and
P0 was asked, which is how RIG-LV8-OPP passes. So the ineligible branch asks. The eligible branch is NOT measured.

If the reading is right, a native responder the scan does find (a set S/T accepted by `f551dc0`) is never asked.
That is a real engine defect, opposite in shape to the retracted one, and it needs one run: a set S/T on P0 that
`f551dc0` accepts against Dark Hole, with the state trace showing 11 -> 13 with no 12 and no dialog. Do not change
the branch order before that run, and do not cite this note as a finding.


## Rules for the LV8 negate cells (RIG-LV8-OWN / RIG-LV8-OPP)

- `oppflow2 yes <player>` takes the owner of the negated Spell explicitly. It defaults to 1, which is the
  opponent-side cell. Deriving the owner from the board does not work: the Spell has left the field before the
  verdict sample (tried twice, `spell_owner=-1` both times).
- The verdict line prints `spell_owner` and `pile_read=p%d.loc14`. Keep both fields permanently - they are what
  makes a wrong pile index visible in a log months later, and they cost one printf.
- **A pass is worth what the red under it is worth.** The own-turn cell must be re-run with the wrong owner
  (`oppflow2 yes 1`) whenever the harness cut changes, because a harness change can make the red direction
  unreachable without touching the green. Recorded on 2dcd2c13: owner 0 PASS, owner 1 FAIL, opponent default PASS.
- Own-turn activation path: a single hand click only selects (`mask=0x18`, entries Activate/Set), `alist`
  reports `menu_visible=false` so `abtn Activate` cannot press it, and tap-then-click on the same slot plays
  the card: `tfind 0 11 0` then `click 319 584`.
