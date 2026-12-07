# Prompt key table: which fixture key answers which window

Written 2026-12-07 from cells that were run, not from reading the parser. Tree 2de36a24, harness 64a265dc, 12822 lines. Every row names the card and the fixture that produced it, so a later lane can re-run the proof instead of trusting this table.

The rule behind the table: a window shape has exactly one key that answers it, and the wrong key does not always tell you. Two of the shapes below fall to row 0 in silence, which is the engine's first candidate and not the pick the cell names. Read the "wrong key" column before writing a batch.

| # | Window shape | Key that answers it | Wrong key | Where it was measured |
|---|---|---|---|---|
| 1 | Zone/row declare raised by a summon trigger (`choose_zone_then` from `on_summon_or_flip`) | `pick_ids` (card ids; row 0 is the engine default, so name a non-row-0 card) | silent row 0 | 2812 Swarm of Scarabs, `zz_2812_pickid.json` |
| 2 | `declare_mode: list` from `ask_pick` inside a card effect | `prompt_picks` (substring of the option label) | silent row 0, and the cell still reads green if it does not name a card | 2526 Cerulean Sacred Phoenix, `zz_2526_list.json`; 2903 Apprentice Magician, `zz_2903_counter.json` |
| 3 | `choose_zone_then` opened from a battle-damage hook | `list_picks` (row indices, `act.list_picks`) | `declare_picks`: loud. The pump prints "CHOICE opened a declare dialog with 2 row(s) and no declared list_picks; nothing answered" and the window stays open until `choice_steps` runs out | 3270 Elemental HERO Ice Edge, `zz_3270_icedge.json` |
| 4 | `choose_zone_then` / `pick_zones_then` opened by an ignition effect on a field monster | `list_picks`, plus `act.loc: "field"` and `act.card` (the act needs the zone the card sits in, or it runs against zone -1) | `act.card` with no `loc`: pre-flight PF16 ("the card is not declared in hand"); no `act.card` at all: PF17 ("the generic activate path needs act.card") | 2911 Union Rider, 2995 Guardian Ceal, 2705 Woodland Sprite, `zz_batch1_2911_2995_2705.json` |
| 5 | Pile window (deck / GY / banished), `ask_pile_card` or a pile hook | `pile_picks` (row indices, one per window in order) | silent row 0; a window with no declared row raises a pump gap | 3100 Freed the Brave Wanderer, `zz_3100_pile.json` |
| 6 | Yes/No gate (optional effect, "you can") | `confirm_decline` (decline) or `answers` / `confirm_answers` (accept) | an undeclared gate answers YES and the cell measures a branch it never named | 2526 opt gate, `zz_2526_list.json` |

## Pre-flight rejections worth knowing before writing cells

The fixture pre-flight refuses a cell instead of measuring it, and it names the defect. These three cost me three runs on one batch and none of them was a card finding:

- PF08 - a monster card id placed in a S/T zone (5-9). The board cannot be produced, so the cell measures nothing. Union monsters equipped are the trap here: put a real Equip Spell in the zone instead (Axe of Despair 303, Horn of the Unicorn 313, Malevolent Nuzzler 320), and use `preequip` to link it.
- PF16 / PF17 - `act.card` without `loc`, or a generic activate with no card at all. The act needs both.
- A made-up reader name is rejected the same way, which is why a cell can never pass on a key that does not exist.

## Reading a row pick honestly

Row 0 is the engine's first candidate. A cell whose pick resolves to row 0 has measured the engine's default, not the player's choice, and its control will read green for the wrong reason. Every cell in this family should name a non-row-0 candidate and pair with a control asserting the row-0 candidate stayed put. Fifteen of the thirty-four designation cards in this class were measured that way as of this note.
