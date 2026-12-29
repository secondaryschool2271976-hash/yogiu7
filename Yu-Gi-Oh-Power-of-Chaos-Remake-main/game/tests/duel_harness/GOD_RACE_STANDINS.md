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

## The full matrix: all ten against every spec that can reach them (2026-12-29)

The exclusion at `extra_card_effects.gd:326` covers the level/attribute token family 9004-9010;
`:399` covers `SPEC_WARRIOR` (9002); `:409` covers `SPEC_SPELLCASTER` (9060); `:417` covers
`SPEC_REDEYES_OR_DRAGON_EFFECT` (9061). Every other spec reads the card's stored race, attribute or
level and never asks `GOD_STANDIN_IDS`, so a stand-in that passes those tests is still accepted.

The ten rows, with the fields the specs read (from `assets/cards/extra_cards.json`):

| id | card | stored race | attribute | level |
| --- | --- | --- | --- | --- |
| 2500 | Obelisk the Tormentor | Warrior (15) | divine | 10 |
| 2501 | The Winged Dragon of Ra | Dragon (1) | divine | 10 |
| 2502 | Slifer the Sky Dragon | Dragon (1) | divine | 10 |
| 2503 | Ra - Sphere Mode | Dragon (1) | divine | 10 |
| 2504 | Ra - Immortal Phoenix | Dragon (1) | divine | 10 |
| 2505 | Holactie the Creator of Light | Warrior (15) | divine | 12 |
| 2664 | Ra, Sun Boss form | Dragon (1) | divine | 10 |
| 2523 | Brain Controller | Spellcaster (18) | DARK | 1 |
| 2578 | Fiend Reflection of the Millennium | Spellcaster (18) | WIND | 4 |
| 2601 | Maiden of the Millennium Moon | Spellcaster (18) | LIGHT | 4 |

What each is still accepted as:

| id | accepted by | why the exclusion misses it |
| --- | --- | --- |
| 2500, 2505 | nothing | race Warrior, and 9002 excludes them; attribute is divine, which no attribute spec matches |
| 2501, 2502, 2503, 2504, 2664 | nothing | race Dragon, and 9004-9010 exclude them; attribute is divine |
| 2523 Brain Controller | 9045 `SPEC_LV4_EFFECT`, 9049 `SPEC_DARK_EFFECT`, 9057 `SPEC_DARK` | race 18 and DARK are both real; Level 1 satisfies "Level 4 or lower" |
| 2578 Fiend Reflection | 9045 `SPEC_LV4_EFFECT`, 9047 `SPEC_WIND` | race 18 and WIND are both real; Level 4 satisfies the Level test |
| 2601 Maiden of the Moon | 9045 `SPEC_LV4_EFFECT`, 9055 `SPEC_LIGHT` | race 18 and LIGHT are both real; Level 4 satisfies the Level test |

`SPEC_SPELLCASTER` (9060) would be the natural home for all three Spellcaster-race stand-ins, and it
does exclude them - the three above are reached by the ATTRIBUTE and LEVEL tokens instead.

The recipes those five specs are live in, so the exposure is a card a player can fuse, not a token:

| recipe | card | slots |
| --- | --- | --- |
| 3262 | Elemental HERO Brave Neos | 2561 Neos + 9045 Level 4 or lower Effect Monster |
| 3250 | Elemental HERO Great Tornado | 9001 HERO + 9047 WIND |
| 3258 | Destiny HERO - Dangerous | 9040 Destiny HERO + 9049 DARK Effect Monster |
| 3204 | Elemental HERO The Shining | 9001 HERO + 9055 LIGHT |
| 3200 | Elemental HERO Escuridao | 9001 HERO + 9057 DARK |
| 3985 | Earthbound Servant Geo Gremlina | 9063 Earthbound + 9057 DARK |

So: 2523 can fill the second slot of Brave Neos, Dangerous and Escuridao; 2578 can fill Brave Neos
and Great Tornado; 2601 can fill Brave Neos and The Shining. The seven Divine-attribute stand-ins are
refused everywhere, which is why the owner's report named Ra, Obelisk and Slifer and not these three.

Nothing here is a decision. The fix, if it is taken, is to add the stand-in test to the attribute and
level tokens (or to the top of `spec_match` beside the `NO_FUSION_MATERIAL_IDS` refusal at :315, which
is the same shape and the one place every spec passes through). That change alters what six recipes
accept and needs its own measurement per recipe.
