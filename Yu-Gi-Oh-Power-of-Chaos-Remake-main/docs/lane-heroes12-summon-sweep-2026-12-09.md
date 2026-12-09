# Summon-trigger sweep over the Elemental HEROs — measured 2026-12-09

Question (NOTES 11.2, the player's "the HERO effects are all dead" half): when a HERO is summoned **through the
engine's own path**, does the custom summon trigger fire?

Method: the real summon, not the hook. `act kind "core_hand_action", action 0` is the engine's own card-action
handler `f53a400` for a Normal Summon (the shape `wrong_card_row.json` uses); it prints `CMENU ... mask=0x11
normal=true` and `CACT action=0 ret=0` in the log, so the summon is the engine's, not a fixture placement.
`summon_trigger` / `p16_steps op summon` do NOT summon — the harness says so itself: they fire `on_summon_or_flip`
and put nothing on the field (measured: a `summon_trigger` cell for 3159 read `field={0:"3159@1800"}` only because
the fixture had placed it, and the search still did not land).

## What fires

| id | card | trigger | cell | verdict |
| --- | --- | --- | --- | --- |
| 3273 | Elemental HERO Solid Soldier | Normal Summon: SS a Lv4-or-lower HERO from the hand | `lane_heroes12_summon_trigger_sweep.json` | **GREEN** + control RED |
| 3271 | Elemental HERO Liquid Soldier | Normal Summon: SS a Lv4-or-lower HERO from the GY | `lane_heroes12_summon_trigger_sweep.json` | **GREEN** + control RED |
| 2560 | Flame Wingman - Infernal Rage | Fusion Summoned: add a "Favorite" card | `lane_heroes12_2560.json` | **GREEN** (fusion route) |
| 2569 | Thunder Giant - Voltic Thunder | Fusion Summoned: destroy all other cards | `lane_heroes12_2569.json` | **GREEN** (fusion route) |
| 3159 | Elemental HERO Stratos | Normal Summon: add a HERO from the Deck | not this lane | owned by the 13-24 lane, which reported it RED |

So on this tree, the custom dispatch is reached by a real Normal Summon: two of two normal-summon triggers tested
fire and resolve their effect on the board (a card arrives from the hand in one, from the GY in the other), and the
two fusion-summon triggers fire as well. **Nothing in this lane reproduces "every HERO summon effect is dead" on the
engine's own summon path.**

## What that leaves, and what the rig still needs

- **2556 Bubbleman.** Not a summon-path problem: the Special Summon gate is `pile_count(hand) == 1`
  (`custom_effects_monsters_1.gd:236`) and the rig pads every hand to six cards with filler. `clear_hand` takes a
  player index and discards the declared card too (measured: `hand=[] gy=[2556, ...]`). The rig needs a way to build
  a one-card hand — e.g. a `hand_size` / `no_filler` scenario key, or `clear_hand` that runs BEFORE the declared hand
  is dealt. The draw-2 half additionally needs a summon route that dispatches `on_summon_or_flip`; `summon_post`
  places the card and opens nothing.
- **2564 Neos Knight.** The ATK bonus needs `state.knight_bonus`, written only in `_note_fusion_materials` from
  `take_fusion_check`. On the one real-fusion route here (Polymerization 1003) the fusion lands and the ATK reads
  2500 with 3638 Double Lance (1700) and with 2555 Avian. The rig needs a fusion route that records materials
  through the custom path (the contact-fusion route refuses recipe fusions: `can_special_summon=false` for
  2560/2564/2569/3146 with the materials on the field), or the harness would need to print `state.fused_ids` /
  `knight_bonus` so the two explanations can be separated. The double-attack half (`max_attacks` = 2) has no reader
  at all: `pP.canatk` is `can_attack`.
