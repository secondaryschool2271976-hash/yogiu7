# Duel UI input: measured facts (Joey, 0.1.0-Abdo.113 / a6a2a070)

Mechanism notes from the Fusion Gate / Polymerization route work. All numbers measured on
build a6a2a070 with the ui_driver harness (`tests/ui_driver/ui_walk.tscn`) against the full
data pack. Read this before writing a step file that clicks cards, or you will measure the
wrong turn and blame the card.

## Own hand card positions (p0)

`scenes/duel/duel_geometry.gd:hand()`:

```
span = min((100 + 8) * count, 512) - 100
x    = 525 - span / 2 + span * i / (count - 1)      # i = hand index, 0 = leftmost
y    = 584                                          # centre, card is 100 x 145
```

Card centres by hand size (x, at y 584):

| count | centres |
| ----- | ------- |
| 6 | 319, 401, 484, 566, 649, 731 |
| 5 | 319, 422, 525, 628, 731 |
| 4 | 359, 470, 580, 691 |

Verified by hover three ways on a six-card hand: x=649 returned index 4, x=484 returned
index 2, x=319 returned index 0 (`duel_screen().get('_hover_card')` reports the index, id and
rect). Neighbouring cards overlap by 50 px, so a click on a card edge lands on the wrong
card. Always click the centre, and read `_hover_card` back before pressing Enter.

## Tribute summon asks a yes/no question first

Hovering a monster that needs a Tribute and pressing Enter does not summon it. The engine
raises a two-button confirm: "Summoning this monster requires N Tribute. Do you wish to
Summon?" with yes / no. On 800x600 the yes button is near (404, 314) and no near (603, 314).
A click anywhere else on screen dismisses the prompt and cancels the summon silently: no
dialog id, no board change, no log line. If a tribute summon "does nothing", check for this
prompt in a screenshot before looking at the card or the phase.

Levels decide the count, not the UI. Red-Eyes Black Dragon is Level 7 and needs two
Tributes; Summoned Skull is Level 6 and needs one. A one-fodder field offering no summon for
Red-Eyes is the engine being correct (`cursor_action` 0).

## Phase cell clicks do not move the phase when you expect

A click on a phase cell at (235, cell_y + 28) does not change the phase byte at that moment.
Reading `duel.m.u8(0xa13412)` immediately after the click still returned 0. In one run the
same hover offered no action after the click (too early, cards cannot act yet) and in another
offered action 1 with the byte still reading 0. So the byte is not a reliable "I am in Main
Phase 1" flag by itself. What is reliable: read `duel().get('cursor_action')` on the card you
mean to use. A summon is offered only when the engine is ready; if it reads 0, wait and
re-hover rather than concluding the card is unusable.

## Card ids used in the route scenarios (internal id space)

Polymerization 1003, Red-Eyes Black Dragon 81 (L7), Summoned Skull 21 (L6), Sangan 47 (L3),
Mystical Elf 1 (L4), Monster Reborn 1008, Chain Destruction 969. Black Skull Dragon 2694 is
the fusion result. Card stats come from `common/db/cards.json` keyed by `internal_id`, not by
`index`: the two id spaces disagree and `index` will give you the wrong card.

## Harness gotcha

A step object with both `eval` and `shot` keys runs the shot and drops the eval, so the value
you wanted never reaches the log. Use two steps: `{"eval": ...}` then `{"shot": ...}`.

## The scenario hand lands late: wait for it, do not race it

`--scenario=` hands are applied after the duel object exists, not before. A read taken right
after `board().size() > 0` can still show the deck's own opening hand: one run read
`[3, 1429, 1003, 1023, 1079, 1008]` where the scenario asked for
`[1003, 81, 21, 47, 1, 1008]`. A right-click on a fixed hand slot before that point sets a
different card, or nothing, and the rest of the step file measures a board it did not build.

Gate the prologue on the ids, not on frames:

```
waitfor  board().get('hand_ids').has(1) and board().get('hand_ids').has(1003)   # Mystical Elf + Poly
```

Same shape for the turn handover: after the end-turn click the draw can take fifteen seconds
of animation, and a card hovered before it lands reports `cursor_action` 0 because the engine
is not in Main Phase 1 yet. Wait on `board().get('hand', 0)` reaching the expected count, then
hover.

## A missed material pick leaves Polymerization face-up and unresolved

Polymerization activates out of the hand into S/T slot 0 (`st[0]` = 1003, face-up) and then
asks for its materials. If a material click misses the card (see the overlap warning above)
nothing resolves: `mon` keeps only what was already on the field, `grave` stays empty and the
Polymerization stays face-up in the S/T zone. Read `st` and `grave` together, not `mon` alone,
or an unresolved activation looks like a fusion that did nothing.

## The tribute summon, measured end to end

Gated on the hand containing the ids the scenario asks for, this sequence works on
route_poly_field (a6a2a070):

1. hover x=648, right-click, Enter -> Mystical Elf (id 1, hand index 4 of 6) is set face-down
   in monster zone 0; hand drops to 5.
2. click the end-turn cell at (235, 485); wait for the hand to come back at 6 (draw).
3. click the M1 cell at (235, 260) twice with an Enter between, then hover x=484
   (hand 6, index 2) -> Summoned Skull, `cursor_action` 1.
4. Enter raises the tribute confirm: `dlg().get('msg')` reads **1**.
5. click (404, 314) for yes; the dialog clears and the summon resolves.
6. click the set monster in zone 0 as the tribute, then (472, 312) for the position.
   Result: `mon` [21, 0, 0, 0, 0], `grave` [1], `atk` [2500, ...], hand 5.

After the summon resolves, a character splash animation plays over the field and the engine
takes no card input: a hover during it reads `cursor_action` 0. Wait for the splash to clear
before hovering the next card. This is the same shape as the draw delay and it is easy to
misread as a phase problem.

Clicking anywhere other than yes or no on the confirm answers it as No, silently, and the
summon is dropped.

## The gate for "the engine is busy", and the position click

`duel_screen().get('_visual').busy()` is the state predicate for an animation playing over the
field. While a summon animates it is `true` and `_visual.active` carries the animation:
`{kind "summon", mode "summon", card <id>, zone <z>, cmd 60, frames <n>, center <pos>}`. When
the animation clears it is `false` and `active` is `{}`. In both states `cursor_action` reads 0,
`dlg().get('msg')` is null, `dlg_list()` is empty and the phase byte is 0, so a hover alone
cannot tell "the engine is busy" from "this card cannot activate". Gate on `busy()`.

Do not write the dump as one compound expression. `_visual.active` and friends error on a null
node, and an eval that errors prints nothing at all, which reads as a dump that never ran.
One plain eval per field.

The position click is not needed. After the tribute click the summon resolves into attack
position by itself: `atk` already reads 2500 at that point. A click at (472,312) in the window
around the summon animation is the one input in the window where a measured board lost its
monster: mon [21] at the dump with `busy()` false and `active` empty, then mon empty and
`grave_ids` [1, 21] one dump later with no further input, deck 38 and banish 0 unchanged and
hand unchanged. A tribute summon ate the card it summoned. Recorded as measured; the summon
path is not ours to change from here.

## Where the numbers live

Commits made from the measuring worktree are local to that worktree. They are not build-100's
tip and no other tree can see them; say "my tree is at <sha>" and hand over format-patch files,
and fetch before saying anything about a branch that someone else ships.

## Correction: the tribute summon did not eat the monster

An earlier version of this note said a tribute summon ate the card it summoned, because a run
showed `mon` [21] at one dump and `mon` empty with `grave_ids` [1, 21] one dump later with no
input from the step file in between. That reading was wrong.

What actually happened: the opponent answered the summon with Torrential Tribute (internal id
1425, a Normal Trap: destroy all monsters on the field when a monster is Summoned). The visual
layer said so and the board could not: at the dump before the monster vanished, `_visual.active`
read `{p 1, card 1425, kind "reaction_activation", cmd 62, mode "portrait_native", frames 125,
wait_voice true, voice_duration_ms 4161, sound joey/voice/internal/joey_15.wav}`. Deck 38,
banish 0 and hand unchanged throughout, so nothing was reshuffled and nothing was consumed by
the summon path.

The lesson is the same one as the busy gate, one step further: when a card disappears with no
input from the step file, read `_visual.active` first, not last. The board state cannot see an
opponent's activation, and a dump that reads only the board will keep producing "the engine ate
it" findings.

## The fusion pile is gated on Fusion Gate being on the field

Measured with the headless duel harness (`act kind "fmenu"`, `expect p0.validated`, mask
0x200 = the Gate's fusion, 0x400 = a contact fusion the card offers itself), Yugi rules,
Red-Eyes 81 + Summoned Skull 21 with Black Skull Dragon 2694 in the fusion deck:

| board | pile mask |
| --- | --- |
| Red-Eyes in hand, Summoned Skull on field, no Gate, no Polymerization | 0 |
| both materials in hand, no Gate, no Polymerization | 0 |
| Fusion Gate 1547 in HAND only, materials split | 0 |
| Fusion Gate 1547 in HAND only, both materials in hand | 0 |
| Fusion Gate 1547 in the field zone (zone 10), materials split | 0x200 |

So the fusion menu does not fuse with the field empty, and a Gate in hand does not open it. If
a player reports that the fusion button works while the card "does not activate", the pile
offering 0x200 means the Gate was already in the field zone at that moment, which is worth
checking before calling the fusion menu defective.

## A Field Spell replaces, it does not stack

Measured on the Yugi route with the ui_driver, board() reading zone 10:

- Fusion Gate 1547 at hand index 0, hover x=319: `cursor_action` 4 (Activate). A single left click
  (a tap, not Enter) puts 1547 in the field zone, face-up. Hand 6 -> 5, no dialog, grave empty.
- Umi 333 then at hand index 0, same x: `cursor_action` 4 again, tap puts 333 in the field zone
  and sends **1547 to the graveyard**. Field reads 333, `grave_ids` [1547], st all zero,
  `_visual.active` {kind "cmd11", cmd 19, mode "field_change", a 5, terrain 5, sound scene_change}.

So a second Field Spell replaces the first and the replaced card goes to the grave, which is the
correct rule and not a defect. Both cards carry type_id 22 with kind_bits 1 in cards.json, which
is the field-spell signature in that table; a cell that needs "is this a Field Spell" should use
both fields, because type_id 22 on its own also covers equips and other spells.

Scenario for it: `scenarios/route_fgate_two.json`.

## Dumps that catch an intermediate state

The dumps here are step-driven reads at chosen frames, so they see states the final board cannot:
`{"eval": ...}` steps between `{"wait": n}` steps, with `_visual.busy()` and `_visual.active`
read at every one. That is how the opponent's Torrential Tribute activation was caught (busy true,
active carrying p 1, card 1425, reaction_activation) at a point where the board still looked
intact, and how the field_change animation was caught with the replaced card already in the grave.
A cell that reads only the end state cannot distinguish "the effect did nothing" from "the effect
ran and the board ended where it started".

## Where the ui_driver cannot reach a phase (measured limit, not a finding)

Trying to drive a duel out of Main Phase 1 on the Yugi screen, a6a2a070, with Fusion Gate in hand
as the probe card. What was tried and what each did:

| input | result |
| --- | --- |
| click the BP phase cell at (235,382) | no phase change. The card still read `cursor_action` 4 afterwards and Enter placed it in the field zone. |
| move to empty board space (600,300), press Enter, six times in a row | nothing advanced. All six reads: `cursor_action` 4, field 0, hand 6, `_visual.active` empty. Enter on empty space does nothing on this screen. |
| click the M1 cell at (235,260) twice with an Enter between | this one does work, but only in the Joey runs (it is what let the tribute summon be offered). It was not exercised on Yugi. |

The phase cell geometry from an earlier measurement: `_ph_pos` = [[221,82],[221,157],[221,232],
[221,307],[221,382],[221,457]], clickable x 221-249 and y cell_y+3 to cell_y+57, so (235,382) is
inside the BP cell by that geometry and still did nothing.

`duel.m.u8(0xa13412)` reads 0 in every state measured so far, including Main Phase 1 and after a
completed summon, so it is not a usable phase flag. `duel().get('phase')` was never successfully
read: the one run that tried it used a malformed eval tag and returned null, so that is untested
rather than absent.

Consequence: a phase that refuses a spell cannot be produced from the ui_driver at these
coordinates. That case needs the engine side, where the phase is an argument to the action.
