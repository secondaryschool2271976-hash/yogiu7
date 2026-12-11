# The action dispatch census: which cards open which window, and what can answer it

Every interactive choice the duel engine asks for arrives as an action request, dispatched at
`duel/core/duel_port_f.gd:f53e370` on `m.u16(0xa13414) & 0x3f`. This is the map of that dispatch:
what each action number opens, which cards request it, and whether an answer op exists today.

Derived 2026-12-07 on build 120 (`69884f7c`), from the effect table in the pack
(`common/duel/yugi_image.bin`, 24-byte rows `[card id, five handler addresses]`; `kaiba_image.bin` is identical).

| act | window (port's own description) | handler | cards | op today |
|----|-----------------------------------|---------|-------|----------|
| 1 | hand discard, dlg type 8, msg 0xeb, "descarte con actualización de prioridad" | f578c40 | 4: 968 Graceful Charity, 1071 Delinquent Duo, 1221 Card Destruction, 1256 Rigras Leever | `type8_pick` |
| 2 | hand discard, dlg type 8, msg 0xeb, "descarta de la mano con prioridades" | f578da0 | 5: 1023 Tribute to The Doomed, 1029 Magic Jammer, 1067 Final Destiny, 1072 Darkness Approaches, 1421 Return of the Doomed | `type8_pick` |
| 3 | none: random discard, one rand per card | f578ee0 | 2: 1071 Delinquent Duo, 1510 Jowgen | no op possible |
| 4 | none: random removal, command c1 | f578fb0 | 1: 1436 Fire Sorcerer | no op possible |
| 5 | none: RNG consumed, uses the selected index, command ce | f579090 | 1: 964 Lightforce Sword | no op possible |
| 6 | opponent-hand card select, reveals the chosen card, msg 0xf4 | f579540 | 3: 1070 Confiscation, 1077 The Forceful Sentry, 1205 Exchange | **none** |
| 7 | card select for the 0xea40 transfer routine, msg 0xec | f579160 | 2: 1031 Horn of Heaven, 1059 Share the Pain | **none** |
| 8 | attribute selection | f579460 | 2: 1145 DNA Surgery, 1146 The Regulation of Tribe | **none** |
| 9 | type selection | f5794a0 | 1: 1448 Scroll of Bewitchment | **none** |
| 10 | two successive type picks, dlg type 5, msg 0xf2 | f5794e0 | 1: 1097 Earthshaker | **none** |
| 11 | none: CPU state sentinel | f5808b0 | 1: 1097 Earthshaker | no op possible |
| 12 | pick one of five, dlg type 10, msg 0xf6 | f579fe0 | 1: 1081 Painful Choice | **none** (list shape, not wired) |
| 13 | special summon from hand, msg 0xed | f579260 | 1: 1149 Major Riot | **none** |
| 14 | target card select for three effect variants: msg 0xee/0xef/0xf0, then the list window | f579370 | 3: 1116 Spear Cretin, 1159 The Shallow Grave, 1520 Gilasaurus | `target_pick` (new, unproven) |
| 15 | optional card response, dlg type 1 | f53de40 | 0 (engine-raised) | `confirm_answers` |
| 16 | zone select, msg 0x10 | f53e2a0 | 0 (engine-raised) | partial: raw click |
| 17 | optional spell discard, dlg type 1 + msg 0xb/0xc + cursor | f53dee0 | 1: 1321 Magic Drain | partial |
| 18 | yes/no ask, dlg type 1 | f53e100 | 0 (engine-raised) | `prompt_pick` / `confirm_answers` |
| 19 | human decides 0x5f0, dlg type 1 | f53e180 | 1: 1520 Gilasaurus | `confirm_answers` |
| 20 | own-zone select, msg 0xf, returns the index | f53e220 | 2: 1073 Fairy's Hand Mirror, 1317 Shift | partial: raw click |

29 distinct cards request a window. 9 are answerable by a card-naming op today (actions 1 and 2).
4 need no op because the engine picks with no window at all (actions 3, 4, 5, 11).
The missing-op queue is 11 cards across seven shapes (6, 7, 8, 9, 10, 12, 13).

## "Partial" is worse than missing

A partial row is one where a cell can click the right thing without the harness knowing what it clicked.
Those cells can be green and still not prove which card was chosen. That is the hole the type-8 hand window
had until `type8_pick` closed it. Treat a partial row as unmeasured, not as covered.

## The nine cards are not the population

The window is not only a card effect. `f53e830` is also called by engine-initiated discards that no card
owns: the hand-limit discard (`duel_port_m.gd:831`) and the "opponent discards N" helper `f56e280`
(`duel_port_l.gd:885`). A cost sweep can meet a type-8 window on a cell whose card is not on this list, and
it will still be answerable with `type8_pick`. Read the nine as "cards that raise it themselves", not as
"every cell that can meet it".

The 695 cards with a custom effect are absent on purpose: a custom effect that wants a discard goes through
`CustomDuelOps`, which does not open these windows. They only meet one if the engine's own path also runs.

## Method, so it can be argued with

Parse every function in `duel/core`, seed on functions containing `f53e830`/`f53e870`/`f53e8b0`/`f53e8f0`/
`f53e930`/`f53e950` or a literal action in `f53e760`/`f53e7c0`, add one level of indirection (handlers that
call a seed), then mark every effect-table row whose handler is in that set. Window descriptions are the
port's own `##` comments; dialog types and messages are read from each handler's `f540d60`/`f5417e0` calls.

## Limits

- One level of indirection only. A handler calling a helper that requests an action two levels down is missed.
- The table scan requires a row's handler columns to look like code addresses; a row with an unusual column is skipped.
- **`duel/joey` is not scanned.** The Joey engine's own ports (`joey_port_*`) have their own dispatch and are not in this census.
- Card ids are engine effect ids, named through `translations/arabic-cards.json`.
- Known defect found while writing `target_pick`: `_list_row_card` returns 0, not -1, for some custom pile
  windows (`df3143_three_targets.json`, row 0 of 3 prints `card=0`), so a card-named op refuses there. That is
  loud, not silent, but it means a custom-list window cannot yet be named by card.

If a lane finds a card that opens a window and is not on this list, send the id and the cell and it can be traced.
