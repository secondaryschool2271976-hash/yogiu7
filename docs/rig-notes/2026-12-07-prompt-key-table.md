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

## Scanning the engine for a card's picker: grep the bare id, never the label

Three dispatch shapes exist, and a scan that reads only the first reports absence that reads like an answer:

1. `NNNN: # Card name` label blocks inside a `match cid:` (most cards).
2. A bare `if cid == NNNN` condition inside another hook function. 3158 Elemental HERO Ocean is this shape: `custom_effects_monsters_2.gd:3020`, inside the standby/return hook, with `can_opt(...)`. A label-only scan reports "no block in either monster file" for it, which is wrong.
3. Cards dispatched only through a shared helper or a constant table (`HERO_IDS`, `UNION_IDS`, fusion tables in `extra_card_effects.gd`), with no per-card branch at all.

The rule that follows: grep the bare id (`grep -rn '3158' *.gd`), read every hit, and only then say a card has no picker. 2674 True Exodia is the one card in this family that genuinely has none: it is a win-condition check at `custom_effects_monsters_1.gd:3023-3044`.

Two more fixture facts learned the hard way on 2519, both worth a line here:

- A field entry with `c: 1` does NOT set a monster face-down. The log still prints `up=true` for that zone, so a cell written to hit a "face-down monster" filter measures a face-up board and the window never opens.
- `jfield` entries did not place a monster on the opponent's side for me: with `"p": 1` and with no `p`, the two monsters landed on player 0 and the opponent's zones stayed empty. Until that is settled, a face-down-opponent board has to be built another way, and the cheapest other way for 2519 is its second candidate class: a monster that was special summoned this turn (the filter reads `ss_turn_hist`).

## Card text: quote it, do not recall it

`game/translations/arabic-cards.json` is the readable source: 1787 entries keyed by bare digit string (the same ids the fixtures use), each with `english_name`, `name` and a full `description`. It carries the newer cards that `common/db/cards.json` (1114 yugi-era cards) and `common/bin/card_desc*.bin` do not. Quote the Arabic line and say it is the Arabic line; the English name field is there, the English rules text is not.

That catalog settled two notes on the first read, and one of them corrected me:

- 3084 Dark Master - Zorc: the text names exactly the three branches the code implements (1-2 destroy every monster the opponent controls, 3-5 destroy one, 6 destroy every monster you control), so the branch map in the cell note is a quote of the card, not an inference from the code.
- 2935 Roulette Barrel: the text reads "roll a six-sided die twice, choose 1 result, and destroy 1 monster on the field whose Level equals the result". It says on the field with no owner restriction, so the engine offering Roulette Barrel itself among the candidates is correct by the card, not suspicious. The only divergence left is that the text says the player chooses one of the two results and the engine accepts either, which is a rules question and not a fixture question.

## Fixture format defect: jfield down:true does not place on the opponent's side

Recorded as its own finding, because it is the fixture format and not any card.

Entry used (twice, in one cell):

    "jfield": [{"p": 1, "card": 2692, "zone": 0, "down": true},
               {"p": 1, "card": 2914, "zone": 1, "down": true}]

with `"field": [[{"card": 2519, "zone": 0, "c": 0}], []]` and a phase-3 activate. What the log printed: no `jfield ... -> engine p1 zone ...` line at all, `p1` zones stayed empty, and the cell read `expected p1.field.0 == 2692.0, got 0`. The same entries with no `p` key behaved the same way, which is consistent with the W05 warning that pre-migration jfield `p` values are one player over: the placement went to player 0 either way.

The related trap, also format and not card: a `field` entry with `"c": 1` does NOT set a monster face-down. The log prints `up=true` for that zone, so a cell written to hit a face-down-monster filter measures a face-up board and its window never opens.
