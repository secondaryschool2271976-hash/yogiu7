# Lane: cards that pick from Deck / GY / Banished / hand — 2026-12-09

Branch `lane/choose-deck-gy-hand` off `notes/coin-call-hero-audit` (`08b847a`).
Godot `4.7.2.stable.official.ed1daf0bf`, pack `card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`,
harness `md5=3f29005bb0963558b7c32c1699f9b813` / 15,614 lines, `--game=yugi`, `xvfb-run -a`,
`--rendering-driver opengl3 --audio-driver Dummy`.

Everything below marked **MEASURED** was run in this environment. Everything marked **code-read** is a
reading of the tree and carries no verdict.

## The instrument question this lane had to settle first

A pick-from-pile card asks through one of four doors, and only the first two reach the player:

| door | what happens | owner of the pick |
| --- | --- | --- |
| `ask_pile_card` / `choose_pile_then` / `pick_pile_then` | the engine's list window opens (`f407580`), the player marks a row | the player |
| `ask_hand_pick` | the touch list opens over the hand | the player |
| `choose_pile_card` alone | scores every legal card (`base_atk + level*50 + 300 if Spell`) and returns the winner, no window | the code |
| `custom_rand(duel) % n` / `discard_random` | MsvcRand, seed `0x5eed1234`, deterministic | the code (correct only where the printed text says "random") |

So a cell that declares `list_picks` and gets its row back proves the first row; a cell whose `list_picks`
comes back as `never used (no list window opened for them)` proves the third. That second line is the
detector this lane used for every FAILS below.

## FAILS, fixed and measured

### 3159 Elemental HERO Stratos — Deck search

Printed: *"If this card is Normal or Special Summoned: You can add 1 'Elemental HERO' monster from your Deck
to your hand."* The code (`custom_effects_monsters_2.gd`, `on_summon` arm) called `choose_pile_card` and added
the scoring winner. No list window.

`tests/duel_harness/lane_pick_3159.json`, two cells, same board (Stratos in hand, Burstinatrix 2557 and
Clayman 2558 on top of the Deck), only the declared row differs:

| tree | row 0 cell | row 1 cell |
| --- | --- | --- |
| unpatched | **RED** — `expected p0.hand.has:2558 == true, got false` / `2557 == false, got true`, `1 of 1 declared list_picks were never used (no list window opened for them)` | GREEN, and the hand got 2557 as well |
| patched | **GREEN**, hand 2558 | **GREEN**, hand 2557 |

The pair is the ownership proof: same board, opposite rows, opposite cards. The unpatched row-0 cell going red
is the mutation step — the same cell, one code change, flips.

Log evidence (patched): `PICKLINE close value=0 ... mode=1 loc=13` → `PICKLINE handler marks=0 keep=[0, 24] -> idx=0`;
row 1 → `idx=24`. Both runs `EXIT code=0`.

### 3158 Elemental HERO Ocean — Graveyard pick

Printed: *"return 1 HERO monster from your field or Graveyard to your hand."* The GY arm called
`choose_pile_card` and returned the scoring winner; only the field arm asked.

`tests/duel_harness/lane_pick_3158.json`, two cells, Ocean face up in zone 0, Burstinatrix 2557 and Clayman
2558 in the GY, `act kind standby_tick` (the effect is an `on_standby_tick` arm, not an on-summon one — the
first version of this cell summoned it in Main Phase 1 and measured nothing, which is why the two dialogs of
the standby pass are answered `[1, 0]`: the setup pass says yes and takes the row, the act's own pass says no):

| tree | row 0 cell | row 1 cell |
| --- | --- | --- |
| unpatched | GREEN by coincidence (the scorer also took 2557) | **RED** — `expected p0.hand.has:2558 == true, got false`, `no list window opened for them` |
| patched | **GREEN**, hand 2557 | **GREEN**, hand 2558 |

Log evidence (patched): `PICKLINE handler marks=0 keep=[0, 1] -> idx=0` and `marks=1 ... -> idx=1`.
Both runs `EXIT code=0`.


### 3078 Pandemonium — Deck search on a destroyed Archfiend

Printed: *"When an Archfiend monster is destroyed and sent to the GY, except by battle: its owner can add 1
Archfiend monster with a lower Level than the destroyed card from their Deck to their hand."* The body inside
`optional_effect` scored the Deck (`choose_pile_card`) and added the winner.

`tests/duel_harness/lane_pick_3078.json`: Pandemonium 3078 in the Field Zone, Lesser Fiend 2710 (Level 5) in
zone 0 destroyed by `native_destroy`, Shadow Tamer 2728 and Desrook Archfiend 3057 (both Level 3) on top of the
Deck.

| tree | row 0 cell | row 1 cell |
| --- | --- | --- |
| unpatched | GREEN by coincidence (the scorer took 3057) | **RED** - `expected p0.hand.has:2728 == true, got false`, `no list window opened for them` |
| patched | **GREEN**, hand 3057 | **GREEN**, hand 2728 |

Log evidence (patched): `PICKLINE handler marks=0 keep=[0, 2] -> idx=0` and `marks=1 ... -> idx=2`.
Both runs `EXIT code=0` patched, `EXIT code=1` unpatched.

### 3142 Red-Eyes Wyvern — Graveyard pick

Printed: in your End Phase, if you did not Normal Summon/Set, banish this card from your GY to Special Summon 1
"Red-Eyes" monster from your GY. The body inside `ask_optional` scored the Graveyard and summoned the winner.

`tests/duel_harness/lane_pick_3142.json`: Wyvern 3142, Red-Eyes Black Dragon 81 and Red-Eyes Darkness Dragon
2627 in the GY, `act kind end_phase_tick`, `answers [1, 0]`.

| tree | row 0 cell | row 1 cell |
| --- | --- | --- |
| unpatched | **RED** - `expected p0.field.0 == 81.0, got 2627`, `no list window opened for them` | GREEN (the scorer also took 2627) |
| patched | **GREEN**, 81 on the field | **GREEN**, 2627 on the field |

Log evidence (patched): `PICKLINE handler marks=0 keep=[0, 1] -> idx=0` and `marks=1 ... -> idx=1`. Both runs
`EXIT code=0` patched. A cosmetic count line remains: `1 of 2 declared answers were never used` (only one
dialog fires here), which the harness counts but does not judge.

### The four code changes

`custom_effects_monsters_2.gd` only. All four replace a bare `choose_pile_card` + move with `choose_pile_then`,
which opens the engine's list and falls back to the scored pick only when there is nobody to ask (CPU, net,
replay, headless) — the same shape `2766 Soul Demolition` already uses.

## Picking cards that DO ask (code-read, one of them measured elsewhere)

These call `choose_pile_then` / `pick_pile_then` / `ask_hand_pick` on their resolution path:

| card | pile | door |
| --- | --- | --- |
| 2766 Soul Demolition | opponent GY (activator's pick) | `pick_pile_then` — **MEASURED** this run: `pick_2766_soul_demolition.json` 2 cells, `EXIT 0`, control caught |
| 3288 Kid Guard | Deck (Elemental HERO) | `choose_pile_then` |
| 3164 Hero Signal | hand, then Deck | `choose_pile_then` |
| 3001 Agido | GY (Fairy of the rolled Level) | `choose_pile_then` inside `optional_effect` |
| 2873 Dark Designator | opponent's Deck | `pick_pile_then` on the declare path; the cancelled-declare fallback is `choose_pile_card` |
| 3231 / 3234 Yubel line | hand / Deck / GY | location asked through `ask_pick` over `_yubel_loc_label`; the copy inside the chosen pile is taken with `choose_pile_card` |

## FAILS found by code reading, NOT fixed and NOT measured

Each of these picks a card out of a pile where the printed text leaves the card to the player, and each does
it with `choose_pile_card` (score) or with the first legal copy:

| card | file:line | pile | cause |
| --- | --- | --- | --- |
| 2577 Fallen Paradise of the Sacred Beasts | `custom_effects_spells.gd:1348` | hand → Deck → GY → banish | `choose_pile_card` per pile, first pile that has a match wins; no window |
| 3230 / 3231 Yubel revive | `custom_effects_monsters_2.gd:3619`, `:3652` | hand / Deck / GY | `choose_pile_card` "first legal copy" (the comment says the location is the player's choice) |
| 2836 Dark Scorpion Burglars | `custom_effects_monsters_2.gd:3150` | opponent's Deck | `choose_pile_card` — the opponent's choice, so this only bites when the opponent is the local player |

### 3232 Spirit of Yubel — withdrawn from the FAILS list (code-read)

The clause "add 1 'Yubel'-mentioning Spell/Trap from your Deck to your hand, or Set it" takes the card with
`choose_pile_card` (`custom_effects_monsters_2.gd:3586`), so it would auto-pick. It cannot fire today: its filter
is `YUBEL_MENTIONING_ST`, an **empty** array (`:3573`), and the comment above it records that all 816 rows of
`extra_cards.json` were searched and no Spell or Trap prints "Yubel". A pick over an empty candidate set is not a
failure; it is a clause with nothing to offer. It goes back on the list the day such a card ships.

None of these has a cell yet. They are listed so the next run starts from a list, not from a re-read.

## RANDOM picks that are correct (printed text says "random")

`custom_rand` is deterministic (`MsvcRand`, seed `0x5eed1234`), so these repeat across runs:

- 2516 BLS Envoy Evening Twilight — "banish 1 random card from your opponent's hand" (`monsters_1.gd:1903`)
- 2665 Thestalos — "discard 1 random card" (`monsters_1.gd:2076`)
- 3222 / 3228 Aqua Neos, Marine Neos — "destroy 1 random card in your opponent's hand" (`monsters_2.gd:5083`)
- 2881 Reaper on the Nightmare, 3027, 2651, 2670 — `discard_random`

These are not failures. A lane that "fixes" them would be changing the card.

## Cards that move a pile but ask nothing, correctly (no choice in the text)

- 2547 Dimension Fusion, 2629 Return from the Different Dimension — "as many as possible": the loop summons
  every legal card, so scoring the order changes nothing the player could have chosen.
- 2583 Gandora-X (search "Final Geas"), 3182 Sunrise (search "Miracle Fusion") — the filter names one card, so
  there is no choice to offer.
- 2887 Rope of Life — targets the specific destroyed monster; the `choose_pile_card` is only the not-found
  fallback.
- 2766 Soul Demolition's opponent-side GY pick — the opponent's choice, and there is no local opponent in a
  solo cell. The activator's side is asked (measured above).

## What this lane did not do

- No gate, no build, nothing published. `release/feed` is another lane's.
- 92 card blocks in the four effect files touch a pile pick; 4 are fixed and measured here, 3 are listed above
  as FAILS by code reading, and the rest are the correct-asks / correct-randoms / no-choice rows.
- The `declare_picks` key is not needed for these two cards (their windows are list windows answered by
  `list_picks`, `credited_list=1`); a cell that declares `declare_picks` alone gets row 0 silently.
