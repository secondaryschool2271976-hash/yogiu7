# Fusion Gate (1547): what the build line actually does

Measured 2026-12-07 on `origin/next-build-94-chatpanel` at **e393845** ("2918 Double Spell files the borrowed
Spell in OUR Graveyard; 3217 Favorite Hero gains 500 with a Field Zone"). Godot 4.7.2 headless, the data pack
extracted from `YU_GI_OH_DATA.pck`. Nothing here was measured on `field-spell-b94`, and the cell that starts it
(0e2bdc59) never merged, so it is carried in as a test-side file.

The report behind this note: the player says that in Kaiba mode online he activates Fusion Gate and the game never
offers an Activate button, so he cannot fuse. His screenshot shows the Gate face up in his field zone and his hand
holding Fusion Gate, Mystical Sheep #2, Harpie's Brother and Baby Dragon.

## 1. The Activate question, answered by mask

Core (the engine the Kaiba duel runs). Three surfaces, all measured:

| surface | mask | meaning |
|---|---|---|
| Fusion Gate in hand, field zone empty | 0x18 | Set 0x10 + **Activate 0x8**: the hand menu does offer Activate |
| Fusion Gate in hand, a Gate already face up | 0x18 | same, Activate still offered |
| the face-up Gate in the field zone (loc 10) | **0x0** | the card itself never offers Activate |
| the Fusion deck pile (loc 12), Gate face up, valid recipe in hand | **0x200** | the Fusion action lives here |
| the Fusion deck pile, no Gate in the field zone | 0x0 | |
| the Fusion deck pile, Gate face up, no valid recipe | 0x0 | |

So "no Activate button on Fusion Gate" is the designed behaviour of this port, not a missing commit: the field
spell's own menu is empty and the fusion is offered on the Fusion deck pile instead (`f5710d0` loc 12 -> `f552e00`).
Joey differs: there the face-up Gate does offer Activate (0x8).

## 2. Does a completed fusion banish the materials and put the monster on the field

Yes on Core, by the player's own route, green today. `fgate_player_route.json` cells 1-2:

1. play 1547 from hand through the card action handler `f53a400` action 3 (the hand-menu Activate) -> Gate face up
   in the field zone;
2. Fusion action on the pile: mask 0x200, action 9 (`duel_port_f.gd:243` -> `f5703c0`), then tap 2555 and 2557;
3. result: **2559@2100 on the field, 2555 and 2557 banished, Graveyard empty, Gate still face up.**

6 asserts on the player-route cell, 4 on the placed-Gate cell, both green, 0 late.

## 3. The old green overstated, and the reason is in the instrument

`fusion_gate_drive.json` ("fgd_hand_mats_are_banished") was green, but it got there by calling `f5703c0` directly.
`f5703c0` builds its effect descriptor with `f401ad0(0x60b)` unconditionally, so that drive **fabricates the Fusion
Gate effect**: measured today, with an empty field, no Gate anywhere and no Polymerization, the same drive still
fuses 2559 and still banishes the materials. The Gate check lives only in the mask (`f5710d0` loc 12), never in
`f5703c0`. A cell that calls `f5703c0` therefore cannot speak for the card; the route through action 9 with the
mask can, and that is what the new cells measure. `fgate2` grew two keys for this: `play_card` (play the card from
hand first) and `enter_action9` (enter through the masked action instead of the direct call).

## 4. His own board

Card ids resolved from the pack's own list (`data/common/card/list_card.txt`, the bracket is the internal id):
Mystical Sheep #2 = 281, Harpie's Brother = 1174, Baby Dragon = 3, Time Wizard = 15, Thousand Dragon = 68,
Fusion Gate = 1547.

Measured, Gate face up, his hand (281, 1174, 3), Thousand Dragon in the fusion deck: the Fusion pile offers
**0x0**, and the Gate offers 0x0. Same board with Baby Dragon + Time Wizard instead of the sheep: **0x200**. So on
that board there is nothing to activate anywhere, and it is not a missing commit.

Why the sheep does not stand in: the engine's wildcard list is `f563b40` -> 108, 257, 268, 641. Mystical Sheep #2
(281) is not in it, so its "substitute for one Fusion Material Monster" text is not implemented in this port. That
is a separate card-level gap and it wants its own cell; it is not Fusion Gate.

What to tell him, in one line: with that hand the game had no fusion to offer, because Baby Dragon + Mystical Sheep
#2 is not a recipe the engine knows (the sheep's substitute rule is missing) and Thousand Dragon needs Baby Dragon
+ Time Wizard; the fusion is started on the Fusion deck, not by activating the Gate.

## 5. The Joey stall is not the custom-trap defect

`field_fgate_joey_offline.json` (carried in from 0e2bdc59) still stalls on the build line, and the reason is not
the trap site:

- the face-up Gate offers Activate (0x8), `f5b8c60` action 3 queues the chain entry (chain_n 1), the chain
  resolves, and the effect reaches its own material prompt: dialog **msg 92**, "Select 2 monsters that you wish to
  use as Fusion material", type 0, buttons 0;
- the custom-trap defect was "offered, accepted, never committed": the answer was written to a558b4 and never
  consumed, and no activation command was ever issued. Here the activation command exists and the effect runs.
- the stall is one step later and it is instrument-side: nothing in the harness taps the two materials on the Joey
  path (the Joey engine has no `f5703c0`; its fusion pick is its own native routine), so the dialog is answered and
  the engine is left waiting.

## 6. Not measured

- The Joey material pick driven to a resolved field.
- The online host mirror: both clients agreeing on 2559 and on the two banished materials. Note for whoever takes
  it: `_k_fusion_consume` issues opcodes 0x59/0x5a **and** calls `CustomDuelOps.banish_from_pile` locally, and in
  network mode `issue()` is a no-op ("commands arrive from outside"). That asymmetry is the first thing to look at.

## Files

- `game/tests/duel_harness/fgate_player_route.json` - 6 cells, all green, 17 asserts, 0 late.
- `game/tests/duel_harness/field_fgate_joey_offline.json` - the 0e2bdc59 cells, unchanged, red on the build line.
- `game/tests/duel_harness/duel_harness.gd` - `fgate2` `play_card` / `enter_action9`.
