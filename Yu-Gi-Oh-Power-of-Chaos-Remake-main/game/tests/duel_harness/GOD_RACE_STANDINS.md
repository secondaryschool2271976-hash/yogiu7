# God-card stand-ins: the three readers and the evidence

Referenced from `duel/core/extra_card_effects.gd:196`. This file records what the readers do.
It records no decision and proposes nothing.

## The rows

Ten pool rows carry a stand-in race, because this engine has no spec token for the base table's
Divine type at 24:

| stored race | ids |
| --- | --- |
| Warrior (type bits 15) | 2500 Obelisk, 2505 Holactie |
| Dragon (bits 1) | 2501 Ra, 2502 Slifer, and their forms 2503, 2504, 2664 |
| bits 18 | 2523 Brain Controller, 2578 Fiend Reflection of the Millennium, 2601 Maiden of the Millennium Moon |

All ten are pack 7 and available in all three campaigns.

The three God cards are fusion materials by design: they are materials so that a specific fusion can
be made (the owner's correction, 2026-12-11 18:00). The stored race is what makes them readable as
generic material by the specs that read a race.

## The three readers

1. `duel/core/custom_duel_ops.gd:1233` `ctype()` returns `(prop_of(duel, idx) >> 20) & 0x1f`, the
   duel's own race reader. The exclusion does not touch it: a God card still reads as the race its
   row stores.
2. `duel/core/extra_card_effects.gd:233-236` is the level/attribute token family, `SPEC_DRAGON`
   (9004) through `SPEC_WATER_LV10` (9010). An id in `GOD_STANDIN_IDS` returns 0 for the whole
   family before the per-token match runs.
3. `duel/core/extra_card_effects.gd:285` is `SPEC_WARRIOR` (9002):
   `((prop >> 20) & 0x1f) == 15 and not (raw_id in GOD_STANDIN_IDS)`.

So the exclusion refuses a God stand-in as generic material on the spec path, and only there.
Everything else about the card is unchanged: it still summons, still attacks, and its frame is
chosen by `autoload/card_db.gd:436` `card_shape_of`, which returns `god_blue`, `god_red` or
`god_gold` from `divine` or `type_id == 24` and never reads the race.

## The Holactie summon

2505 is special-summoned by a condition with explicit ids, `duel/core/custom_effects_monsters_1.gd:203-205`:
in hand, with 2500, 2501 and 2502 face-up on your own field. That path never calls `spec_match`, so
the exclusion cannot reach it, and the three tributed monsters are the three Gods themselves, not
fusion material.

Measured cells:

- `zz_2505_summon.json` - "2505 HOLACTIE: the three Gods face-up on the field plus Holactie in hand,
  special summon tributes all three".
- `zz_2505_player.json` - "2505 PLAYER PATH: three Gods face-up + Holactie in hand -> hand menu
  OFFERS Special Summon (mask 0xc00) and taking it (action 10) summons Holactie and tributes all
  three", plus a record-only control on the same file: Holactie in hand with no Gods on the field,
  the hand menu mask is 0x0 and nothing is offered.

## The evidence for the exclusion itself

Shipped artifact: `assets/duel/core/extra_card_effects.gdc` in the release APK (version_code
97002370), 136,000 bytes, md5 `410605413251e5861636975c289d43ef`. The constant sits at offset 17260,
80 bytes, one occurrence in the file: ten uint32 ids, each followed by variant type 2, reading
2500, 2501, 2502, 2503, 2504, 2505, 2664, 2523, 2578, 2601.

Fixtures, both in this directory:

- `zz_god_standin.json` - one cell. 2500 Obelisk, stored as a Warrior, is refused as the Warrior
  material for 3251 Clay Guardian, so no Clay Guardian is summoned.
- `zz_god_standin_2564.json` - three cells on one board: the CLAIM (Obelisk refused as the Warrior
  material for 2564 Neos Knight, so no Neos Knight), the MUTANT that expects the fusion to happen
  and therefore fails while the exclusion holds, and the CONTROL (Neos plus a genuine Warrior, 2557,
  still fuses into Neos Knight).

## What is still open

2523, 2578 and 2601 are still accepted as material by the specs that read level or attribute. Five
recipes were counted affected in the 2026-12-11 audit (NOTES.md, 11.120). No decision is attached to
that, here or in the ledger.
