# Rig notes - 2026-12-06 - harness-audit lane

## Canonical instrument (reproducible)
branch `harness-canonical-b89abfae`, tip d84f285cca80a1b25b295010df343d6238988ba9,
driver `game/tests/duel_harness/duel_harness.gd` md5 b89abfaed710a0947741495741ffe529, 12014 lines.

## GREEN: ui runner coordinate fix (measured)
Defect: both ui runners passed design-space geometry straight into `Input.parse_input_event`, so every
click landed off-target. Measured 2026-12-06: the p0 hand is (319,555) in design space and the window is
959 px tall, so the click landed mid-board; `--card=77` summoned nothing and no list window was ever
reached (no log in /tmp had ever printed `LIST PATH`).
Fix: one `_vp()` conversion inside `_mouse` (the choke point for `_click`, `_rclick`, `_list_tap`, target
taps). Patch `ui_runners_coord_fix.patch` md5 ea0d1fce53cbf01d08e9ada662492f7e; applied to canonical it
yields ui_kitab.gd f14b90fd4cdbc5db0bdd5bd178acd8d8, ui_ritual.gd 2d354a403e038255b4b9a4c2bbb3c922.
Evidence: `--card=77` -> field z0:77A@1700/1150, hand loses 77. List cell 3137 with GY [81,3133]:
`LIST entries [81, 3133]`; `--list_row=0` -> 81 on field, 3133 in GY; `--list_row=1` -> 3133 on field,
81 in GY. Row chosen decides the card, so the old constant-1 close value is dead.

## PRODUCT FINDING: custom Traps are never offered from a set card
`duel_port_m.gd:1193` asks the custom layer `can_activate(..., {})` with an EMPTY ctx, so a custom trap
whose condition reads summon data (`custom_effects_traps.gd:55-56`: event summon/normal_summon and
summon_atk >= 1500) always answers false, the menu mask stays 0 and the card is never offered.
Discriminator, same board and route: Bottomless Trap Hole (2521) never fires; Trap Hole (1002), an
original card whose mask comes from the engine's own branch, fires and destroys the summon.
Consequence: the god-vs-BTH cell is not about Obelisk - the trap is never offered at all.
Also withdrawn: the earlier "set this turn so the engine refuses it" inference; the armed bit (zone+0x8f
bit 1) was already 1 before any write (before=0x3).

## Register
- An unknown act key in a fixture ("check_in_handler") is charged as an undeclared guard instead of being
  refused at pre-flight: a silent guard where a refusal belongs.
