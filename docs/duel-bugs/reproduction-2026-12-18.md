# Duel-mechanics defects: reproduction, 2026-12-18

## THE BOUNDARY OF EVERY MEASUREMENT IN THIS FILE

The duel scene never issues a command: `grep "issue("` over `scenes/duel/` returns nothing. Player input reaches
the engine as KEY BITS (`core/duel_input.gd`, "5407f0: bits que consume el motor"), and the engine's own command
machine reads those bits and enqueues the command itself. Every `issue(0xc5)` in the tree is the engine acting for
itself (`duel_port_o.gd:720`, `:1411`, `duel_port_j.gd:1641`, `duel_port_k.gd:328`, `duel_port_l.gd:569`), and
`0xc5` takes a HAND slot, so it cannot activate a card already in a zone.

Consequence, and it is why the set-first activation is not measured: any player action the engine's menu machine
owns - activating a placed card, choosing a target, picking from a list - is reachable in this probe only by
driving input bits. The harness has its own helper layer for the same reason. Every arm below measures the
engine's decisions, not the player's taps.

## THE ONE LINE

**His description does not match any frame this rig can produce - on either tree (main and the 2.2.6 he runs),
across six routes: effect destruction 0x79, battle destruction 0x7a, a normal summon, a set monster, a Spell set
into a S/T zone, and a Spell activated from the hand.** What the frames do show is a card in flight, a shatter
travelling to the Graveyard, and a portrait - each of which reads as "nothing at the zone" to a careless reader and
is none of them a vanish. Start from the six arms and their false reds, not from his sentence.

The one route not measured: activating a card that was SET first (his commonest). The engine's own command for
activating a placed card was not identified here, and the project's harness reaches activation through its own
helpers rather than a command, so wiring that path is work rather than one run.

Branch: `إصلاح-أخطاء-المبارزة` (git does not allow spaces in a ref name, so the spaces in his name are hyphens),
cut from `main` at `d7610948`. Nothing in the product is changed on this branch. This file and the instrument
below are the whole of it so far.

His list, in his words, none of it about a card's effect text:

1. a card comes down and disappears;
2. a card disappears the moment it is destroyed - restated at 12:55 as «الكارت لما بيجي يتدمر بيختفي قبل ما
   يتدمر» (it goes BEFORE the destruction);
3. a Spell activates and disappears;
4. cards appear in the middle of the screen;
5. Normal monsters with no effect activate by themselves, in the middle of the screen, while they are not on the
   field and not in the deck - seen against the CPU;
6. things happen he did not do, when he does something that should require something;
7. and it produces a freeze.

Added at 12:55, and he asked for these first: the draw looks like it happens twice - «تحس الكارت بينزل مرتين...
انت تحس حركه الكارت بيجي مرتين» (one card, two arrivals).

## The instrument

`game/tests/duel_bugs_probe.gd` + `.tscn`. It stands up the real product board (`replay_viewer` +
`duel_presentation`) on a real `Duel` built from `common/duel/yugi_image.bin`, drives the real command machine
(`duel.exec_commands`), and samples every rendered frame:

- the card the board actually DRAWS in a zone (mapped from the sprite's texture back to a card id),
- what the presentation's table projects and what engine memory holds,
- whether anything is drawn at the zone at all - the shatter is a `RegionBatch`, not a `Sprite2D`, so a
  sprite-only reader reports "nothing" while the destruction is on screen. That mistake was made once in this
  probe's own history and is recorded here so it is not repeated.

```
xvfb-run -a <godot 4.7.2> --path Yu-Gi-Oh-Power-of-Chaos-Remake-main/game \
    res://tests/duel_bugs_probe.tscn -- --data=<repo root> --arm=d|e|w
```

Limit, and it decides what the numbers mean: no phone, no eye. This measures the board's own draw against the
model on the same frames. A symptom that only exists on the device, or in a route this rig cannot drive (battle
destruction), is not measured here and is not called reproduced.

## Finding 1 - the draw arrives twice. REPRODUCED (arm `w`)

One draw, issued through the engine's own draw (`CustomDuelOps.draw`), 4-card deck, empty hand:

```
F00 visible=0
F01 visible=1 at=(521,584)          <- the card is ALREADY drawn in the hand
...
F11 visible=2 at=(521,584) (591,547) <- a second copy appears at the deck and starts to fly
F20 visible=2 at=(521,584) (521,583) <- the flight lands on top of the copy already there
F21 visible=1 at=(521,584)
TALLY arrivals=1 frames_with_two_visible=10
```

So it is not the event being emitted twice: one draw produced one queued event. It is one event drawn twice. The
card is drawn at rest in the hand from the first frame, and the draw's own flight then plays and lands on it.

Where the two copies come from:

- `duel/core/duel_cmds.gd:528` - the draw command (`0x61`, `f548e80`) moves the card into the hand in memory
  (`f542960(p)`) and THEN presents the motion (`present_card_motion(3, index, LOC_DECK, LOC_HAND, "draw", ...)`).
  The hand already holds the card when the animation is enqueued, so the table, which is synced from memory,
  draws it in the hand immediately.
- `scenes/duel/duel_presentation.gd:783` - the `draw` arm builds the flight (`from_pos` deck, `to_pos` hand) but
  never hides the destination hand slot. The `hand_to_monster` / `set` / `summon` arms do exactly that
  (`d["hide"] = [d["center"]]`), which is why a summon does not show the card twice and a draw does.
- `scenes/duel/duel_presentation.gd:1237` - the one thing the draw arm adds is a one-frame `wait` before the
  flight, which shifts the flight later (F11) instead of hiding the card that is already there.

What a fix would have to touch, NOT DONE: the destination hand slot has to be hidden for the flight's duration
(the same contract the summon arms use), and the `hand_slot` bookkeeping already exists on the event
(`_event_hides` reads `hand_slot` at `duel_presentation.gd:1320`). This is written down, not changed.

## Fix 1 - the draw, measured both ways (commit on this branch)

One line in the draw arm of `duel_presentation.gd` (`:783`): the destination hand slot is hidden for the length
of the flight, `d["hide"] = [d["to_pos"]]`, the same contract the summon and set arms keep. The command layer is
untouched - the memory write before the motion is not the defect.

Same probe, same draw, both trees:

| | frames with two visible copies | flight frames with the slot hidden | visible on the frame after landing |
| --- | --- | --- | --- |
| before (line removed) | 10 | 0 of 19 (`hide_missing=19`) | 1 |
| after | 0 | 19 of 19 | 1 |

`RESULT RED fails=2` before, `RESULT GREEN` after. The assertion is on frames, not on the event count: a cell
that asserted "one draw event" passes on the broken tree, because there always was exactly one event. The third
assertion (one copy visible on the frame after the flight lands) is the control against a fix that simply hides
the card for good, and it passes on both trees, which is what makes it a control and not a second claim.

Two things this fix does not cover, both stated so they are not read into it:

- **The phone.** Every number here is the board in this sandbox. He has not seen it.
- **A one-frame flash remains.** On F01 the card is drawn at rest in the hand before the flight's first frame,
  because the engine writes it into the hand before the presentation collects the event. One frame at 60 Hz. It
  was there before the fix too and it is not what "it drops twice" describes, but it is a frame where the card
  is somewhere it has not arrived yet.

### The same question asked of the other arms (found / not found)

- **summon, set, special**: the destination zone IS hidden for the animation (`duel_basic_effects.gd:35`, `:51`,
  `:62`). Found, covered.
- **a search or a return from the Graveyard into the hand**: these go through the generic `move` arm, which hides
  nothing at the destination, so the same shape as the draw. FOUND, NOT FIXED - no frames measured on it here,
  and it is deliberately outside this one-line change.
- **a mill (deck -> Graveyard)**: the destination is a pile rather than a slot and the pile redraws from memory
  the moment the card is written. Suspected same shape, NOT MEASURED.

## The generic move arm - measured, and it does NOT need the same line (arm `m`)

A search out of the deck into the hand (`CustomDuelOps.add_from_pile_to_hand` -> the generic move presenter,
`duel/core/duel_port_d.gd:39`), traced the same way as the draw:

```
TALLY frames_with_two_visible=0 flight_frames=19 landing_frame=19 visible_after_landing=1 hide_missing=19
PASS  no frame draws two visible copies of the arriving card
PASS  the flight runs at least one frame
PASS  exactly one copy is visible on the frame after the flight lands
RESULT GREEN
```

The destination is not hidden and does not need to be: unlike the draw, the card is not written into the hand
before the motion. The table picks it up on the landing frame (`table_sync`). So this arm gets no change - a hide
here would be a line nobody measured a need for.

Not measured, and named so it is not assumed: a return from the Graveyard to the hand (the same presenter and the
same arm; only the source pile differs, and that difference was not run), and a mill.

## The phantom at the centre of the board - the frame measurement is blocked too (arm `p`)

Symptom 4 (cards appear in the middle of the screen) and the `card_effect` half of symptom 5 sit at
`Vector2(525, 300)`, the board centre, set by the fallback in `duel_basic_effects.gd:162`. The ledger's fix for it
(`f716e938`) was measured as "no event produced", and this arm was written to answer it in frames instead.

It cannot, and the control is what says so. Same event, a `card_effect` naming a card that is nowhere:

```
with f716e938:      the event is dropped at enqueue, active="-" on every frame, nothing drawn at the centre
with f716e938 reverted (git revert --no-commit):  active=card_effect for every frame ... and still nothing drawn
```

The event runs on the unfixed tree and no card appears at the centre, which means the card in a `card_effect` is
drawn through effect art this rig does not have - the same wall as the battle arm. A reader that reports "nothing
drawn" on both trees is measuring the missing art, not the product. So #4 and #5 stay UNMEASURED in frames, and
the arm is left in the probe with this note rather than deleted, so the next lane does not write it again.

## The real data pack, and the difference between his build and main (2026-12-18, later)

The effect art exists and is reachable: `YU_GI_OH_DATA.pck` (README link, MediaFire, md5
`25c970ccefa30bb49e661e3e05916ecd`, 307,552,788 bytes) extracts to 8,336 files with the project's own
`tools/patch/pck.py`; `yugi/duel/effect/` is 1.8 MB with expl1..7, shine and the layout files. The rig's data root
is now that extraction.

**His build is not main.** He runs 2.2.6 (`1b5cbaa1`, version_code 97446913). `duel_basic_effects.gd` differs
between 2.2.6 and main by 40 insertions and `duel_presentation.gd` by 254, and the 2026-12-16 "the card travels to
the Graveyard inside the shatter" block (`travel` in `_break_card`) exists on main and NOT in 2.2.6. So every
frame trace taken on main is a trace of a tree he is not running, and the two trees have now both been measured.

Destruction, both routes, both trees, with the art present:

| route | main: frames with the zone empty and nothing drawn | 2.2.6: same |
| --- | --- | --- |
| `0x79` effect destroy | 18, first at F16 | 8, first at F32 |
| `0x7a` battle destroy | 2, first at F50 | 2, first at F50 |

On `0x79` the shatter is drawn from the frame the card sprite leaves (6 effect sprites, then the broken-card
batch). On main the pieces travel to the Graveyard and leave the zone at F16, which is why main shows 18 such
frames; on 2.2.6 the shatter stays in place and the zone is only empty after the whole effect. On `0x7a` the card
sprite is drawn until B18 and the explosion is drawn from B01, continuously, on both trees.

So: **neither route shows the card leaving before its destruction is drawn, on either tree.** What his sentence
describes (the monster vanishing the moment it is attacked, then appearing in the Graveyard) is not in these
frames. Two things this rig still cannot see, and they are where the difference would have to live: a real battle
(the attack animation and the damage step ahead of the command, which this arm does not drive) and the Graveyard
pile, which draws as a pile rather than as a card face, so "it appears in the Graveyard" was not measurable here
(`card_first_drawn_in_the_grave_at=-1` on every run).

## STANDING RULE for this probe

**Only a frame where the card is drawn NOWHERE counts as a vanish.** A card in flight is drawn, just not at the
zone; a portrait draws the card in the middle of the board. Twice on 2026-12-18 a "nothing drawn at the zone" count
looked like a red and was a flight (arm `n`, 19 frames) or the shatter travelling to the Graveyard (arm `d` on main,
18 frames). Every arm below separates the two by POSITION, and a reader that counts only at the zone is measuring
geometry, not the product.

## The activation arm - measured, not reproduced (arms `s --activate=1`, `a2`)

His point 2: a Spell that vanishes while it is activating. A Spell activated from the hand (`0xc5`, activation bit
set), zone 5, 120 frames, on 2.2.6 with the real art, the portrait and the zone card separated by position:

```
A2 02-20  the table holds 2521 in the zone, nothing drawn AT the zone - the card is in flight from the hand
A2 21     the card face appears at the zone
A2 23+    active=portrait_native, the card face still drawn at the zone
A2 25     memory finally holds 2521 in the zone
TALLY frames_with_card_at_zone=99  frames_memory_holds_it_at_the_zone_and_nothing_drawn=0
```

Two answers, both negative for the defect:

- **the card is not moved on activation.** Memory writes it into the zone at A2 25 and it stays there while the
  portrait runs. Nothing sends it to the Graveyard at the moment it activates.
- **the zone draws the card whenever memory holds it there**: 99 frames drawn, 0 frames with the card held and
  nothing drawn.

Not covered, and named: the activation of a card that was SET first (the face-down path), a Trap, and the frames
after the effect resolves when the card finally leaves for the Graveyard.

## A normal summon and a set monster - the card is drawn on every frame (arms `n`, `t`)

Symptom 1 is "a card comes down and disappears". Measured on the engine's own placement command (`0xc4`), face
up and face down, 60 frames:

```
summon (face up):   the card is drawn at the hand, then in flight for 19 frames, then at zone 0 from frame 21.
                    frames where the card is drawn NOWHERE while the table already holds it: 0
set monster:        the flight draws the card back, it lands at frame 21, and the set animation draws a back at
                    the zone on every frame it runs (T23 onward)
```

So on these routes the card never leaves the screen: it flies and lands. Symptom 1 is NOT reproduced here.

Two instrument corrections are recorded because both of them would have produced a false red on these arms, and
one of them did before it was caught:

- "not drawn AT the zone" is not "not drawn": a card in flight is at neither end. The first version of arm `n`
  counted 19 frames of "nothing drawn" while the card was visibly travelling; the count that means a vanish is
  frames where the card is drawn NOWHERE.
- a sprite can sit at the zone and still be missed by a reader that only walks the board's direct children. The
  set monster's back is one of those.

## The Spell/Trap placement staleness suspicion## The Spell/Trap placement staleness suspicion - MEASURED, AND DISPROVED (arm `s`)

The suspicion was that `BasicEffects.zone_stale` (`duel_basic_effects.gd:339`) clamps the zone to 0..4 and reads
`table.field[p][z]`, so a placement in zone 5-9 would be judged against monster zone 4. Measured both ways on the
same set, one argument apart - a Spell set into field zone 5 with a different monster standing in monster zone 4,
and the same set with zone 4 empty:

```
monster in zone 4:  zone5 tab=2521 from frame 2, card back drawn at the zone on 19 frames
zone 4 empty:       identical, frame for frame over the whole run
TALLY set_spell frames_with_a_card_back_at_zone5=19 frames_with_a_face=0 (both arms)
```

The placement draws its own copy in both arms, so there is no wrong-slot judgement here. The reason is the mode:
`hand_to_spell` is presented as `move`, and the staleness test is only consulted by the `set` and `summon`
renderers, which are the monster-zone paths (0..4) where the clamp is correct. So the clamp is not a defect in
this route, and no change is made for it.

What this leaves untested, stated so it is not read as covered: a SET MONSTER (0xc4 with the face-up bit clear)
does go through the `set` renderer, and that is the arm where the staleness test actually runs - its zone is 0..4,
which is what the clamp allows, so the range matches there by construction rather than by measurement.

## Battle destruction, 0x7a - frames measured, and this rig cannot answer the question yet (arm `b`)

`0x7a` issued through the engine's own queue on a monster in zone 0:

```
B00 drawn=2555
B01-B17 drawn=2555, explosion overlay alive
B18 tab=-1 drawn=-1 (the engine's own detach; the zone word keeps the id until the Grave write)
B18-B33 drawn=-1, overlay explosion@9..16
```

The card is drawn for 18 frames and the detach lands while the explosion is still running. Whether anything is
drawn at the zone AFTER the card leaves cannot be answered here, and the reason is in the data, not in the
product: **this rig has no effect art**. The repo's data root carries only the three engine images
(`common/duel/{yugi,kaiba,joey}_image.bin`, 296 KB in total) and `find common -name "*expl*"` is empty, so every
effect sprite resolves to nothing. `fx=0` on those frames is the missing art, not a measurement. The shatter on
the 0x79 route was measurable only because it is built from the card's own face, which the pack does carry.

What would unblock it: the effect art out of the published APK added to the data root, or the same measurement on
the device. Until one of those, "the card goes before its destruction is drawn" on the battle route stays
UNMEASURED, and this file does not claim it.

## Finding 2 - "it disappears before it is destroyed". NOT REPRODUCED on the 0x79 route (arms `d`, `e`)

The destroy route the engine uses for an effect destruction (`0x79` -> `duel/core/duel_port_a.gd:551`, `present("destroy_effect")` at `:570`, the zone clear at `:572`):
`destroy_effect` is presented at step 1, the zone is cleared and the card is written to the Graveyard at step 2.
Traced frame by frame on one monster:

```
F00 mem=2555 drawn=2555 fx=0 active=-
F01 mem=2555 drawn=-1   fx=1 active=destroy_effect  <- card sprite gone, shatter IS drawn (1 batch)
F02 mem=-1   drawn=-1   fx=1 active=destroy_effect  <- memory clears one frame after the shatter starts
...  shatter travels to the Graveyard inside the effect (duel_basic_effects.gd:450)
```

Two destructions in the same tick, traced on the second card (the queue is one deep, so its shatter waits behind
the first):

```
G07 mem=2556 drawn=2556 fx=1
G08 mem=2556 drawn=-1   fx=2 active=destroy_effect  <- its shatter starts 8 frames after the first
G09 mem=-1   drawn=-1   fx=2
```

In both traces there is no frame where the zone is empty and nothing is drawn at it: the shatter covers the zone
from the frame the card sprite leaves, and memory clears at or after that frame. On this route the card does not
go before the destruction is drawn.

So his symptom 2 is real but not this route. The open candidates, in the order they should be tested:

- **Battle destruction** (`0x7a` -> `duel/core/duel_port_a.gd:615` `f4054b0`), which is a different
  handler and a different presentation mode (`explosion`, not `destroy_effect`). A monster killed in battle is
  the commonest destruction he sees, and this rig has not driven one yet.
- **The routes that bypass `0x79`**: `CustomDuelOps.send_zone_to_gy` (`custom_duel_ops.gd:2124`) calls
  `f544300` directly, and `f54e250 -> f54de00` issues `0x79` but the battle route moves the card itself
  (`duel_port_a.gd`, the comment block at the banishing diversion names both).
- **The phone**: the same frames at a different frame rate. Not measurable here.

## The rest of the seven, as they stand

| # | symptom | status |
| --- | --- | --- |
| 1 | a card comes down and disappears | not reproduced yet. Next test: a set into a Spell/Trap zone. `BasicEffects.zone_stale` (`duel_basic_effects.gd:339`) clamps the zone to 0..4 and reads `table.field[p][z]`, while `normalize` accepts zones 0..10 - a placement in zone 5-9 is checked against monster zone 4, so the staleness test can answer about the wrong slot. CODE-READ, NOT MEASURED. |
| 3 | a Spell activates and disappears | not reproduced yet. Same suspicion as #1 for the set/activate path, plus the `card_effect` `hide` contract (`duel_basic_effects.gd:168`). CODE-READ, NOT MEASURED. |
| 4 | cards appear in the middle of the screen | the position is known and named: `Vector2(525, 300)` is the board centre, set by the `card_effect` fallback (`duel_basic_effects.gd:162`) and by `duel_presentation.gd:937`. |
| 5 | Normal monsters activate by themselves | already addressed on `main` by `f716e938` (activation presentation pair): a Normal-class monster with no handler no longer gets the burst, and a `card_effect` the board cannot locate is dropped instead of drawn. That lane measured it as "no event produced", never as frames and never on a phone. UNMEASURED on a device, so it is not closed. |
| 6 | things happen he did not do | not reproduced. Named candidate from the ledger (2026-12-17): an op that does not gate on the Activate bit, so an effect resolves on a card the game would not let him activate. CODE-READ in NOTES.md, NOT MEASURED here. |
| 7 | the freeze | not reproduced. The ledger's open 3295 hang row is the nearest thing on record and is still unmeasured. |

## What this does not say

Nothing here is a fix, and nothing here may be reported to him as fixed. Two of the seven have a measured
sentence each (2: not on the 0x79 route; and the draw: reproduced), one is already in code and unverified on a
device (5), and four are code-read only.

## Snatch Steal (1068), his 13:49 report - first pass

**Symptom 1, the monster kept as a Spell/Trap: CODE-CONFIRMED, with the line.** 1068 is in
`CustomCardEffects.NATIVE_OVERRIDES` (`custom_card_effects.gd:44-45`), and the engine's own effect-table lookup
returns -1 for every override card (`duel_port_l.gd:811` in `f56e540`), so the engine does NOT run a native effect
for it: the custom arm is the one that resolves. That arm is `custom_effects_spells.gd:3621` ->
`_equip_from_opponent(duel, p, 1068, false)`, and it does exactly what he describes - it takes the opponent's
monster out of its monster zone and puts it in the activator's OWN Spell/Trap zone
(`duel.f5423a0(p, my_st - 5, tmp, 1)` at `:3731`, then `link_equip`/`set_zflag_net` on that same S/T zone at
`:3735-3736`). Real Snatch Steal takes control of the monster: the monster stays in a MONSTER zone, and the Spell
is what sits in the S/T zone.

**Symptom 2, 2000 LP instead of 1000: NOT REPRODUCED YET.** The clause is
`CustomEffectsSpells.on_standby_tick` (`:3739`): for each S/T zone on the non-turn player carrying the
`equip_from_opponent` flag it calls `heal(1 - pl, 1000)`. The flag is written in ONE place per resolution
(`:3736`), and the hook has ONE call site (`custom_card_effects.gd:1090`, once per turn/phase change). So a 2000
needs either two flagged zones or two ticks of the same standby phase, and neither is visible in the code alone.
The rig could not drive it yet: `CustomEffectsSpells.can_activate(1068)` refuses in a headless board without an
activation context, so the resolution was never reached and the tick healed nothing. What that measurement needs:
the card resolved through the engine's own activation (the same entry point the set-first path is missing), then
one real Standby Phase through the phase machine, counting every LP change.

**A fix candidate, NOT applied:** move the monster to the controller's monster zone instead of the S/T zone in
`_equip_from_opponent`, and point the equip link at that monster zone. It is one function, but it touches the
equip readers, the online replication pair (`net_rep_monster_to_st`) and the 1046 twin that shares the function,
so it is not a one-line change and it is not made here.

### CORRECTION, same day: the path CHANGED between 2.2.6 and 2.2.9

The first Snatch Steal pass above compared the dispatch line and reported the two builds as the same. They are not,
and the check that shows it is membership, not the call site:

| | 2.2.6 (1b5cbaa1) | 2.2.9 (ba1967d8) |
| --- | --- | --- |
| 1068 in `CustomCardEffects.NATIVE_OVERRIDES` | no | yes |
| 1068 in `CustomEffectsSpells.IDS` | no | yes |
| a `1068:` dispatch arm in the module | none | `:3620` -> `_equip_from_opponent` |
| `CustomEffectsSpells.handles(1068)` at runtime | **false** (measured in the 2.2.6 worktree) | true |
| who resolves the card | the ENGINE's native effect | our custom code |

So on 2.2.6 the engine runs Snatch Steal itself and the only custom piece is `note_native_control_equip`, which
records the link after the engine's own equip. On 2.2.9 the engine's effect lookup returns -1 for the override and
`_equip_from_opponent` moves the monster into the S/T zone. He reported the same symptom on both, but the
mechanism under it changed - and a fix in `_equip_from_opponent` cannot explain his pre-update screenshot.

The LP splits the same way: on 2.2.6 the only possible source of a heal is the engine's native clause (the custom
one cannot fire - no flag is ever written for it there); on 2.2.9 the native clause is suppressed and the custom
one gives 1000 per flagged zone, so a 2000 there needs two flagged zones or two ticks.

Runtime on 2.2.6, for the record: `issue 0xc5 1068 256 0` places the card face-up in P0's S/T zone with both
opponent monsters untouched (`waiting=true`, no dialog, no list, no mask) - the activation does not resolve from
that command, and neither a real click nor a viewport touch on the hand card starts it (`touch_card` empty,
`press_bits` 0x200). The rendered row question is open on 2.2.6.

## Snatch Steal on 2.2.9, measured with the harness (fixture `zz_standby_1068_drain.json`)

Run in a `ba1967d8` worktree (exact 2.2.9) with the real pack, fixture md5 `bbff0bcde0107832225676eea28d1c16`.

**The wrong row is measured in state, on the build he runs.** Cell 1 is the real route (`st_native` /
`hand_activate`, dialog and target answered):

```
before: P1 field={ 0: "37@2300" }
after:  P0 field={ 5: "1068", 6: "37" } | P1 field={}      phase=2 turn=1
```

Zone 6 is a Spell/Trap zone. The stolen monster leaves the opponent's monster row and is placed in the activator's
S/T row beside Snatch Steal in zone 5. **The cell is GREEN and asserts `p0.field.6 == 37`** - the existing fixture
encodes the defect as the expected result, so it will go red on a correct fix and has to be recut with it.

**The standby clause gives 1000, not 2000, per pass.** Cell 2 (`standby_tick`, preseeded board):
`P1 lp=8000 -> 9000`, GREEN, with its controls behaving (own standby leaves 8000; flagless and empty-zone controls
declared static with their mutants). So one pass through the phase hook is +1000 on current source.

**A natural phase progression cannot be driven here, measured.** `engine_standby` (the act that pumps the engine's
own frames and lets IT enter the phase, no forced register) over 240 frames on that board:
`phases_seen=[2] sp_entries=0` - the engine sits in Main 1 waiting for the player and never reaches a Standby
Phase. The no-equip control ran the same 240 frames and its LP did not move (UNMEASURED as a claim, correctly,
because nothing moved). So "two distinct opponent Standby Phases, naturally" needs the player's input, which is the
same blocked door as the activation; it is NOT measured, and two manual passes in one phase are not offered as
proof.

### Narrow source proposal for the wrong zone (NOT applied, NOT landed)

In `custom_effects_spells.gd:_equip_from_opponent` (`:3716-3736`), the monster is moved into `my_st` - a free
S/T zone - and the equip link points there. The bounded change is: move it into a free MONSTER zone of the
activator instead, and point the link at that monster zone. Scope: this function and its two replication calls
(`net_rep_monster_to_st` becomes a monster-to-monster move; `net_rep_send_move` keeps op 9 with the monster's new
zone as the target). Explicitly out: 1046 Germ Infection (`_equip_in_place`, the monster must not move), and the
2.2.6 native path, which is a different mechanism.

**Must-fail comparison:** the existing PRECONDITION cell (`p0.field.6 == 37`) is the wrong-zone arm - it must go
RED once the monster lands in a monster zone - and a new cell asserting `p0.field.<free monster zone> == 37` is the
claim. Neither exists yet; the first already exists as the fixture's own precondition.

**Gaps this proposal does not close, named so they are not assumed:** control transfer must revert when Snatch
Steal leaves the field (the leave-field branch and `clear_zone_state`), the online peer must be told the same move
and the same link target, and the monster must keep its position/flags when it changes rows. None of those is
measured here.
