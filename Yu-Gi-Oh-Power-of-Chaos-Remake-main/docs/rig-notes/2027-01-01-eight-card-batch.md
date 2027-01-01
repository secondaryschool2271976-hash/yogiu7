# The eight cards of 1 Jan 2027: what is measured, what is held, and what it cost (2027-01-01)

Base: `origin/main` f7c6079a, where this batch landed (branch `cards/eight-batch-2027-01-01`, 18 commits,
rebased onto ed907813 first). This record is its own commit on top of that.
Harness `tests/duel_harness/duel_harness.gd` md5 0c2c173f33a926c73d3e7982f24fe1bd, 27301 lines.
Pack `card_id.bin` md5 00129527721aa4f71e1d8e5e519029f9. Data root `/tmp/data/data` (the folder that
holds `common/duel`; `/tmp/data` alone reads INSTRUMENT on this box).
Card pool `game/assets/cards/extra_cards.json`, faces `game/assets/cards/arabic_cards.zip`
(2888 entries, md5 791e9bf393eb0361467e985be4d02c09).

## The eight

| id | card | passcode | cells | where |
|----|------|----------|-------|-------|
| 4019 | Allure of Darkness | 1475311 | Core x2 (banish has / count 0) + Joey cast probe | `zz_0101_allure_4019.json`, `logs/allure_4019*.log` |
| 4020 | The Tricky | 14778250 | SS from the hand by discarding 1, plus a hand-only control | `zz_0102_tricky_4020.json`, `logs/tricky_4020_measured.log` |
| 4021 | Legacy of Yata-Garasu | 30461781 | set, activate, first bullet, card to GY | `zz_0103_traps_4021_4026.json`, `logs/traps_4021_4026*.log` |
| 4022 | Zero Gardna | 93816465 | Tribute; both protection halves in a real battle with a mutant twin | `zz_0104_zerogardna_4022.json`, `zz_0109_zerogardna_4022_battle.json`, `logs/zerogardna_4022*.log` |
| 4023 | Graceful Revival | 98273947 | revive; Trap leaving kills the monster; monster leaving kills the Trap; no-link control | `zz_0107_graceful_4023.json`, `logs/graceful_4023_full.log` |
| 4024 | Emissary of the Afterlife | 75043725 | both hands searched; Level 3 Normal taken, Level 3 Effect left | `zz_0105_emissary_4024.json`, `logs/emissary_4024*.log` |
| 4025 | Alector, Sovereign of Birds | 17573739 | hand SS with two same-Attribute monsters; once-per-turn negate | `zz_0106_alector_4025.json`, `logs/alector_4025*.log` |
| 4026 | Accumulated Fortune | 98444741 | link-4 gate refusing half (expect_can FALSE at depth 0) and positive half (draws 2 at link 4, draw-1 control) | `zz_0103_traps_4021_4026.json`, `zz_0108_accumulated_4026_link4.json`, `logs/accumulated_4026_link4.log` |

## Two cards are held, and why

4025 and 4026 print a clause the effect layer cannot read, so they are in the pool but not in any
pack: `"release": "incomplete"` (the marker `CardDB.is_released` reads) **and** `"pack": 0` (the bits
the browse filter and the reward path test). Each row's `_note` names the clause it waits on.

- **4025 Alector** - "There can only be 1 face-up 'Alector, Sovereign of Birds' on the field" is not
  enforced: the effect layer cannot count copies by name. Its summon and its once-per-turn negate ARE
  measured.
- **4026 Accumulated Fortune** - "you cannot activate this card if multiple cards with the same name
  are in that Chain" is not enforced: the chain's own card ids are not readable from the effect layer.
  The Chain Link 4 gate IS measured, both halves.

To release one: drop both `release` and `pack` (set `pack` back to 7), and add the clause. Do not drop
one and keep the other - `card_list.gd:250` tests pack bits and never reads `release`, while
`reward_modals.gd:902` tests both.

**The hold is coupled to the image field.** `card_db.gd:273` restores `pack` and `image` from
`original_rows` for a row with `pack == 0` **and** no image. Those two rows name their face, so the
restore does not fire - but a future edit that empties `image` on a held row silently puts it back in
every pack.

## Every door a player could meet a card through, and what closes it

1. Card list browse - `card_list.gd:250` (`pack & mask`).
2. Card list owned view - `card_list.gd:286` (`_owned` **and** `pack & all`).
3. Pack opening / rewards - `reward_modals.gd:902,910,921` (`pack != 0` and `is_released`).
4. Card search - `card_search_engine.gd:194` sets `_usable`, `:272` skips unusable rows entirely.
5. Deck editor picker - `deck_editor.gd:508` -> `CardDB.usable_in` -> `_filter` (`card_db.gd:1110`, `pack & bits`).
6. A deck containing the id - `new_deck_ranking.gd:83` rejects `pack & 7 == 0`; no deck file lists any of the eight.
7. Trade / collection import - no such feature exists; rewards are the only path that grants a card.

## The four rig traps this batch paid for

1. **The Joey spell route is `joey_native_cast`**, not a Core act. A Core-shaped cast on the Joey
   engine drives nothing and reads as a card refusal. (4019's Joey probe.)
2. **A monster's activation is `{kind:"activate", loc:"field", p, z, phase:2, frames:220}`**, and
   `{"op":"activate","z":n}` inside `st_native` does NOT activate a face-up monster - it only writes
   the request words. A cell built on the op reads a red that is the rig's. (4022.)
3. **A prompt inside an act needs a plan.** `"plan":[{"ch":"list_picks","v":0}]` is spent by the drain
   at the end of the act, so the board is read after the answer. `list_picks` alone is spent by the
   end-of-cell pump and the cell measures its own aftermath (UNMEASURED). `declare_picks` is not what a
   declare dialog's CHOICE pump reads. And `act.steps` do not run at all after an `activate` act.
   (4020, 4023.)
4. **`indest_battle` seeds as a bool, not as a turn number.** The gate
   (`custom_duel_ops.gd:4384 indest_battle_holds`) takes `true` (permanent) or an int equal to
   `turn_number(duel)` (this turn only). Seeded as the NUMBER 1 through the harness's `set_zflags` it
   does not hold at the battle, while `true` does - so a cell written on the int assumption reads a
   FALSE RED against the card. The card-written turn-number stamp IS honoured: 2601 Maiden of the
   Millennium Moon survives a 2300 attacker and still pays the damage (`zz_0110_stamp_form_2601.json`).

## Three more traps, cheaper but sharp

- **A repeated `internal_id` keeps the FIRST row.** Appending a probe row under an id the pool already
  uses silently measures the row that was there.
- **A fixture the pre-flight rejects executes 0 scenarios.** Its log says "NOTHING RAN" and its cells
  are not placements, not refusals, not findings. Three runs of this batch were spent reading one such
  log as a result.
- **"A card cannot be placed" and "a card's own enforce branch destroyed it" print the same line.**
  The pile dump one line above separates them: `gy=[...,4023]` means placed-then-destroyed. (4023's
  whole investigation.)
- **PROPGATE reads `prop`; the duel cells do not.** Four of these rows were green in eight duel cells
  and red at the gate on class bits and ATK bits, and only the gate could see it: the cells never read
  `prop`, so eight green measurements sat on four rows that were wrong for every path that does read
  it - the collection, the rewards, the display. A card batch is not measured until PROPGATE has run
  on it. prop layout:
  `attr<<29 | level<<25 | race<<20 | class<<18 | subtype<<17 | (atk/10)<<9 | def/10`.
- **WINDOWS is a real gate and its allow-list is per FILE, not per directory.**
  `tools/build_windows.py` keeps a `DEV_ONLY` tuple naming every tracked file that is deliberately
  not published, one path at a time; a new rig note, runbook or note-in-an-asset-directory has to name
  itself there **in the same commit that creates it**. This record went red on WINDOWS for exactly
  that and cost a landing cycle. Do not move the file somewhere else to dodge the check and do not
  widen the rule to a directory: the per-file list is what makes the check mean anything. The list
  also asks one question before a path joins it - does the shipped game read this file at runtime? - 
  and a path the game does read belongs in `prepare_public.allowed()`, not in `DEV_ONLY`.
