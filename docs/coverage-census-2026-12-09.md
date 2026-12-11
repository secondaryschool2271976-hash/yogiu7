# Coverage census, 2026-12-09

**Snapshot: the lane docs as they stood on origin at 22:25 EET (Africa/Cairo) on 2026-12-09.** The lanes were
still committing while this was written; a verdict below is what its own doc said at that moment, and the doc
names which one. One doc was unreadable at its tip and is named in section 8.

One document, every card id in the game, and what the audit lanes of 2026-12-09 actually established
about it.

- Base: `notes/coin-call-hero-audit` at `cd955421`. Branch: `coverage-census-2026-12-09` (cut from that commit).
- Lane verdicts are taken from the fifteen lane docs on their own branches. Nothing here re-reads a cell,
  re-runs a harness, or re-decides a lane's call. Where a lane gave no verdict the card says so.
- No card code was changed, no cell was written, no lane doc was edited, `NOTES.md` was not touched,
  and nothing was pushed to `main`, `master` or `build-135`.

Three things this document is **not**:

1. A reference in `game/duel/` is a code read, not a measurement.
2. A mention in a cell file is a mention, not a verdict. A fixture can name a card and assert nothing
   about it; the lanes say so themselves.
3. `WORKS` here means "a lane measured a green cell that asserts this card's own clause". A card with
   no green is not broken. It is unmeasured, which is a different and much more common thing.

## 1. The card universe

Two sources, exactly as the lanes enumerated them:

| source | rows | how it is read here |
| --- | --- | --- |
| `game/assets/cards/extra_cards.json` | 883 | parsed directly: `category`, `monster_kind` / `subcategory`, `internal_id` |
| the base pack (`common/db/cards.json`, 1,114 rows, ids 0..2389) | 1,099 recoverable | **the pack is not in this tree**; ids recovered from `game/translations/arabic-cards.json` (1,100 ids under 2,500) plus the base spell and base trap tables the spells and traps lanes wrote out |

**The base pack gap, stated plainly.** `common/db/cards.json` and `common/bin/card_prop.bin` live inside
`YU_GI_OH_DATA.pck`, which is not in this repository. Every lane that enumerated base cards did it on a box
with the pack extracted to `/tmp/data`. This census runs without it, so:

- 1,099 of the pack's 1,114 ids are recoverable from `arabic-cards.json`. **15 base rows are not
  enumerable from this tree and are not listed anywhere below.** That is a hole in this document, not a
  hole in the game.
- Base **type** is recovered by elimination: the 197 ids the spell lanes list are spells, the 105 ids the
  traps lane lists are traps, the rest are monsters. Base **subtype** exists only where a lane wrote it
  down (the spell lanes did, per card; the traps lane gave totals only: 144 normal, 61 continuous,
  19 counter across all 224 traps). Base monster subtype is blank here.
- `extra_cards.json` needs none of this: its flags give the category and the subtype for all 883 rows.

One collision worth recording: `extra_cards.json` re-declares **id 1924 (Ojama Token)** at index 1797, and
the base pack already has 1924. It is the same card, so the universe is 1,982 distinct ids, not 1,983.
Any other duplicated `internal_id` would be the quieter trap the cards README describes (`CardDB` keeps the
first row); there is no second one in the 883 rows.

### Universe by category and subtype

| category | subtype | extra | base | total |
| --- | --- | --- | --- | --- |
| monster | (not in this tree) | 0 | 799 | 799 |
| monster | effect | 403 | 0 | 403 |
| monster | fusion | 102 | 0 | 102 |
| monster | normal | 44 | 0 | 44 |
| monster | ritual | 6 | 0 | 6 |
| spell | continuous | 31 | 20 | 51 |
| spell | equip | 26 | 51 | 77 |
| spell | field | 14 | 14 | 28 |
| spell | normal | 105 | 82 | 187 |
| spell | quickplay | 27 | 12 | 39 |
| spell | ritual | 6 | 16 | 22 |
| trap | (not in this tree) | 0 | 105 | 105 |
| trap | continuous | 24 | 0 | 24 |
| trap | counter | 12 | 0 | 12 |
| trap | normal | 83 | 0 | 83 |
| **total** | | **883** | **1099** | **1982** |

## 2. Code references in `game/duel/` (a read, not a measurement)

Method: 89 `.gd` files under `game/duel/`, comments and `"""` blocks stripped, three passes per id.

1. **A route.** The id sits in an `_IDS` / `MONSTERS` / `RECIPES` style constant array, in a `match` arm on
   `cid` / `raw_id` / `id`, or in a call that takes a card id (`has_faceup_id`, `find_pile_index_by_id`,
   `zone_id(...) ==`, `raw_id(...) ==`, `can_opt`, `cid == n`).
2. **Presence.** The id appears anywhere else as a bare integer. This is the deadcards lane's scan, and it
   is why the column says "mentioned only": the number may be an ATK, a cost or a zone index.
3. **The name.** The card's name appears inside a string literal in those files, because several handlers
   route on `name_matches(...)` and never name the id.

| finding | cards |
| --- | --- |
| id named in a card-id context (a route, or a candidate) | 955 |
| no id route, but the card's name appears in a code string | 15 |
| the id appears somewhere in the file, with no route and no name | 237 |
| the id and the name appear nowhere in `game/duel/` | 775 |

Two honest limits. A three-digit id can collide with an unrelated literal (`pay_lp(duel, p, 300)` is not a
reference to card 300), so the id column is a map, not proof; the lanes hit this exact wall, which is why
the deadcards lane measured four "dead" cards and found the engine handling all four. And a name match is
weaker still: `"forest"` or `"umi"` will match prose in a comment.

## 3. Cell mentions in `game/tests/duel_harness/`

Method: all 922 JSON fixtures in the tree at `cd955421`, parsed, and an id counted as mentioned when it
appears as a card reference: a `card` key, or an entry in a `hand` / `field` / `deck` / `grave` / `banish` /
`fusion` / `st` / `fspell` pile. Numbers that are ATK, LP or counts are not mentions.

958 of the 1982 ids are mentioned by at least one fixture. **This counts the corpus at `cd955421` only** - the new cell files each lane wrote live on that lane's branch and are not in this tree, so a card a lane measured yesterday can read "no cell" here. The lane's own doc names the cell it ran; that is the verdict column's job, not this one's.

A mention is not a verdict. `sweep_t.json` and `sweep_st_all.json` name 88 of the spell cards and, in the
README's own words, none of their cells activates anything; the spells-3 lane refused to count them as
coverage, and this census does not either.

## 4. Merged status per card

Eight buckets. The first five are lane verdicts, taken verbatim from the doc named in the row; the last
three are this census's own bookkeeping and are labelled as such.

| status | means | source of the call |
| --- | --- | --- |
| `FIXED` | a lane changed card code and measured GREEN after, RED before | lane doc |
| `WORKS` | a lane measured a green cell asserting the card's own clause | lane doc |
| `WORKS-PLACE` | a green cell exists but it only asserts that the card lands in a zone | lane doc |
| `FAILS` | a lane measured the card doing nothing, or doing the wrong thing | lane doc |
| `NO HANDLER` | a lane looked and found nothing in `game/duel/` that routes the card | lane doc |
| `UNMEASURED` | something references or mentions it and no lane gave a verdict | census |
| `NO CODE FOUND` | a **custom-pool** card with no lane verdict and nothing in `game/duel/` naming it, by id or by name: a static read, the strongest hint of a dead card, but not a measurement | census |
| `ENGINE-ONLY` | a **base-pack** card with no lane verdict and no custom reference: the native engine's own tables are its handler, so this is not a coverage gap. Also a static read | census |

Where one lane's table row and a later section of the same doc disagree, the later section wins (the
spells-2 doc does this thirteen times, on purpose, in its own update sections). Where two **different**
lanes disagree about the same card, both verdicts are kept and both docs named; they are collected in
section 6.

### Monsters (1354)

| id | card | subtype | src | status | lane verdict (doc) | code | cells | ladder decks |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | Blue-Eyes White Dragon |  | base | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, custom_effects_monsters_2.gd +4 | - | 2 |
| 1 | Mystical Elf |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +85 | 16: audit_battle_destroy.json | 2 |
| 2 | Hitotsu-Me Giant |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +80 | 1: ss_banish_cost3.json | 8 |
| 3 | Baby Dragon |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +74 | 12: fgate_player_route.json | 11 |
| 4 | Ryu-Kishin |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +76 | 3: ss_banish_cost.json | 0 |
| 5 | Feral Imp |  | base | UNMEASURED | - | name only: custom_effects_traps.gd | 41: archfiend.json | 0 |
| 6 | Winged Dragon, Guardian of the Fortress #1 |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +66 | 2: dark_sanctuary.json | 5 |
| 7 | Mushroom Man |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +61 | 14: banner2807.json | 0 |
| 8 | Shadow Specter |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +70 | 7: c16j_2902atk.json | 0 |
| 9 | Blackland Fire Dragon |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +50 | 5: dark_sanctuary.json | 2 |
| 10 | Sword Arm of Dragon |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +63 | - | 0 |
| 11 | Swamp Battleguard |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +57 | - | 4 |
| 12 | Tyhone |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +57 | 1: audit_half_a.json | 8 |
| 13 | Battle Steer |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +34 | - | 4 |
| 14 | Flame Swordsman |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +39 | 6: pm_chunk0.json | 0 |
| 15 | Time Wizard |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 2: fgate_player_route.json | 0 |
| 16 | Right Leg of the Forbidden One |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +53 | 4: mil2608_ankh_keeps_2632.json | 0 |
| 17 | Left Leg of the Forbidden One |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +15 | 3: mil2608_ankh_keeps_2632.json | 0 |
| 18 | Right Arm of the Forbidden One |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +20 | 3: mil2608_ankh_keeps_2632.json | 0 |
| 19 | Left Arm of the Forbidden One |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +16 | 3: mil2608_ankh_keeps_2632.json | 0 |
| 20 | Exodia the Forbidden One |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_card_effects.gd +36 | 3: mil2608_ankh_keeps_2632.json | 5 |
| 21 | Summoned Skull |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +21 | 19: hero_rule2.json | 0 |
| 22 | The Wicked Worm Beast |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +21 | - | 9 |
| 23 | Skull Servant |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_base.gd +13 | 3: trap_six.json | 0 |
| 24 | Horn Imp |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_h.gd +29 | - | 0 |
| 25 | Battle Ox |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +21 | 1: jam.json | 4 |
| 26 | Beaver Warrior |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, duel_port_l.gd +12 | - | 7 |
| 27 | Rock Ogre Grotto #1 |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, duel_port_l.gd +5 | - | 2 |
| 28 | Mountain Warrior |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, duel_port_l.gd +9 | - | 0 |
| 29 | Zombie Warrior |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +11 | - | 0 |
| 30 | Koumori Dragon |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_effects_monsters_2.gd +10 | - | 0 |
| 31 | Two-Headed King Rex |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +26 | - | 6 |
| 32 | Judge Man |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_m.gd +5 | - | 4 |
| 33 | Saggi the Dark Clown |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +3 | 12: p18_2778.json | 0 |
| 34 | Dark Magician |  | base | UNMEASURED | - | name only: custom_duel_ops.gd, custom_effects_traps.gd | 9: batch_54_t_kots.json | 2 |
| 35 | The Snake Hair |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +3 | - | 0 |
| 36 | Gaia the Dragon Champion |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 7: pm_chunk0.json | 0 |
| 37 | Gaia The Fierce Knight |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 132: c16_2902_noatk.json | 0 |
| 38 | Curse of Dragon |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 9: hero8_2713_patrician_battle.json | 10 |
| 39 | Dragon Piper |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: flip_piper.json | 0 |
| 40 | Celtic Guardian |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +7 | 7: dtribe_2796.json | 5 |
| 41 | Illusionist Faceless Mage |  | base | UNMEASURED | - | mentioned only: duel_port_f.gd, joey_port_f.gd +3 | - | 3 |
| 42 | Karbonala Warrior |  | base | UNMEASURED | - | mentioned only: duel_port_f.gd, joey_port_f.gd +4 | - | 0 |
| 43 | Rogue Doll |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 44 | Oscillo Hero #2 |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_w.gd +3 | - | 3 |
| 45 | Griffore |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 46 | Torike |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 47 | Sangan |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 23: bc2523.json | 96 |
| 48 | Big Insect |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 49 | Basic Insect |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 2: p9_2629.json | 0 |
| 50 | Armored Lizard |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_f.gd +5 | - | 2 |
| 51 | Hercules Beetle |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 2 |
| 52 | Killer Needle |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 5 |
| 53 | Gokibore |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 54 | Giant Flea |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 2 |
| 55 | Larvae Moth |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 2: ss_menu_sweep_core_B.json | 0 |
| 56 | Great Moth |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 2: ss_menu_sweep_core_B.json | 0 |
| 57 | Kuriboh |  | base | UNMEASURED | - | name only: custom_duel_ops.gd, custom_effects_spells.gd | 4: p17_2737.json | 0 |
| 58 | Mammoth Graveyard |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 7 |
| 59 | Great White |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 6 |
| 60 | Wolf |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, joey_port_f.gd +3 | - | 0 |
| 61 | Harpie Lady |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, joey_port_f.gd +3 | 1: p1_b27.json | 0 |
| 62 | Harpie Lady Sisters |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, joey_port_f.gd +3 | 2: ss_menu_sweep_core_B.json | 0 |
| 63 | Tiger Axe |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_w.gd +4 | - | 1 |
| 64 | Silver Fang |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, custom_effects_monsters_2.gd +5 | 1: ss_prims.json | 7 |
| 65 | Kojikocy |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 2 |
| 66 | Perfectly Ultimate Great Moth |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 2: ss_menu_sweep_core_B.json | 0 |
| 67 | Garoozis |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 4 |
| 68 | Thousand Dragon |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 2: fgate_player_route.json | 0 |
| 69 | Fiend Kraken |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 70 | Jellyfish |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 5 |
| 71 | Cocoon of Evolution |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 72 | Kairyu-Shin |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 73 | Giant Soldier of Stone |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 10: bth_probe_1.json | 0 |
| 74 | Man-Eating Plant |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 75 | Krokodilus |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 76 | Grappler |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 77 | Axe Raider |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 14: bth_ans_probe.json | 4 |
| 78 | Megazowler |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 79 | Uraby |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 2 |
| 80 | Crawling Dragon #2 |  | base | UNMEASURED | - | mentioned only: duel.gd, public_view.gd +6 | - | 6 |
| 81 | Red-Eyes B. Dragon |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, extra_card_effects.gd +4 | 157: ab2769.json | 12 |
| 82 | Castle of Dark Illusions |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 5: bls_collision.json | 0 |
| 83 | Reaper of the Cards |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 6: ctl_0022_answer_now.json | 0 |
| 84 | King of Yamimakai |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 85 | Barox |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 86 | Dark Chimera |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 87 | Metal Guardian |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 88 | Catapult Turtle |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 89 | Gyakutenno Megami |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 1: damage_calc_act_1.json | 0 |
| 90 | Mystic Horseman |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 91 | Rabid Horseman |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 92 | Zanki |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 0 |
| 93 | Crawling Dragon |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | - | 3 |
| 94 | Crass Clown |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 95 | Armored Zombie |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +2 | 1: lv9.json | 2 |
| 96 | Dragon Zombie |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, joey_port_f.gd +2 | 2: flip_nofixture.json | 6 |
| 97 | Clown Zombie |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | 1: lv9.json | 0 |
| 98 | Pumpking the King of Ghosts |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zl.gd +2 | - | 4 |
| 99 | Battle Warrior |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_g.gd +9 | 4: p9_2769.json | 0 |
| 100 | Wings of Wicked Flame |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, custom_effects_monsters_1.gd +30 | - | 0 |
| 101 | Mask of Darkness |  | base | UNMEASURED | - | mentioned only: duel_port_f.gd, duel_port_l.gd +8 | 8: flip_classic_own_side.json | 0 |
| 102 | Job-Change Mirror |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, duel_port_o.gd +4 | - | 0 |
| 103 | Curtain of the Dark Ones |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_w.gd +2 | 1: zz_designation_1532_lair.json | 0 |
| 104 | Tomozaurus |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 0 |
| 105 | Spirit of the Winds |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 0 |
| 106 | Kageningen |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 0 |
| 107 | Graveyard and the Hand of Invitation |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 0 |
| 108 | Goddess with the Third Eye |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | 1: batch_54_t_kots.json | 3 |
| 109 | Hero of the East |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 0 |
| 110 | Doma The Angel of Silence |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +3 | - | 3 |
| 111 | That Which Feeds on Life |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +3 | - | 0 |
| 112 | Dark Gray |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zo.gd +1 | - | 1 |
| 113 | White Magical Hat |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 2 |
| 114 | Kamionwizard |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 115 | Nightmare Scorpion |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 116 | Spirit of the Books |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 6 |
| 117 | Supporter in the Shadows |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 118 | Trial of Nightmare |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 119 | Dream Clown |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 120 | Sleeping Lion |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel.gd +7 | - | 0 |
| 121 | Yamatano Dragon Scroll |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +2 | - | 0 |
| 122 | Dark Plant |  | base | UNMEASURED | - | mentioned only: duel_port_m.gd, joey_port_f.gd +3 | - | 0 |
| 123 | Ancient Tool |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zp.gd +1 | - | 0 |
| 124 | Faith Bird |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zp.gd +1 | - | 2 |
| 125 | Orion the Battle King |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zp.gd +1 | - | 0 |
| 126 | Ansatsu |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zp.gd +1 | - | 1 |
| 127 | LaMoon |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_w.gd +10 | - | 0 |
| 128 | Nemuriko |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_z.gd +3 | - | 1 |
| 129 | Weather Control |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | 1: hero_3270_iceedge.json | 0 |
| 130 | Octoberser |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 4 |
| 131 | The 13th Grave |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 7 |
| 132 | Charubin the Fire Knight |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 133 | Mystical Capture Chain |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 134 | Fiend's Hand |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 135 | Witty Phantom |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 4 |
| 136 | Mystery Hand |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 137 | Dragon Statue |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 138 | Blue-Eyed Silver Zombie |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 139 | Toad Master |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 140 | Spiked Snail |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zp.gd +1 | - | 0 |
| 141 | Flame Manipulator |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | 6: audit_half_a.json | 0 |
| 142 | Necrolancer the Timelord |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 143 | Djinn the Watcher of the Wind |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 144 | The Bewitching Phantom Thief |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 145 | Temple of Skulls |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 146 | Monster Egg |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 147 | The Shadow Who Controls the Dark |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 148 | Lord of the Lamp |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 149 | Akihiron |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 150 | Rhaimundos of the Red Sword |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 151 | The Melting Red Shadow |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 152 | Dokuroizo the Grim Reaper |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 153 | Fire Reaper |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 154 | Larvas |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 1 |
| 155 | Hard Armor |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 156 | Firegrass |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | 1: poly_tester.json | 0 |
| 157 | Man Eater |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 1 |
| 158 | Dig Beak |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 159 | M-Warrior #1 |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 3 |
| 160 | M-Warrior #2 |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 161 | Tainted Wisdom |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: probe_3155_keepmap.json | 4 |
| 162 | Lisark |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 163 | Lord of Zemia |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 164 | The Judgement Hand |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 6 |
| 165 | Mysterious Puppeteer |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 4 |
| 166 | Ancient Jar |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 0 |
| 167 | Darkfire Dragon |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | 1: poly_tester.json | 0 |
| 168 | Dark King of the Abyss |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd, joey_port_zq.gd | - | 6 |
| 169 | Spirit of the Harp |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd | - | 0 |
| 170 | Big Eye |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd | - | 3 |
| 171 | Armaill |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd | - | 0 |
| 172 | Dark Prisoner |  | base | UNMEASURED | - | mentioned only: joey_port_f.gd | - | 0 |
| 173 | Hurricail |  | base | ENGINE-ONLY | - | - | - | 0 |
| 174 | Ancient Brain |  | base | ENGINE-ONLY | - | - | - | 4 |
| 175 | Fire Eye |  | base | ENGINE-ONLY | - | - | - | 0 |
| 176 | Monsturtle |  | base | ENGINE-ONLY | - | - | - | 0 |
| 177 | Claw Reacher |  | base | ENGINE-ONLY | - | - | - | 2 |
| 178 | Phantom Dewan |  | base | ENGINE-ONLY | - | - | - | 0 |
| 179 | Arlownay |  | base | ENGINE-ONLY | - | - | - | 0 |
| 180 | Dark Shade |  | base | ENGINE-ONLY | - | - | - | 0 |
| 181 | Masked Clown |  | base | ENGINE-ONLY | - | - | 1: p1_b27.json | 0 |
| 182 | Lucky Trinket |  | base | ENGINE-ONLY | - | - | - | 0 |
| 183 | Genin |  | base | ENGINE-ONLY | - | - | - | 0 |
| 184 | Eyearmor |  | base | ENGINE-ONLY | - | - | - | 0 |
| 185 | Fiend Reflection #2 |  | base | ENGINE-ONLY | - | - | - | 5 |
| 186 | Gate Deeg |  | base | ENGINE-ONLY | - | - | - | 0 |
| 187 | Synchar |  | base | ENGINE-ONLY | - | - | - | 0 |
| 188 | Fusionist |  | base | ENGINE-ONLY | - | - | - | 0 |
| 189 | Akakieisu |  | base | ENGINE-ONLY | - | - | - | 0 |
| 190 | LaLa Li-oon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 191 | Key Mace |  | base | ENGINE-ONLY | - | - | - | 0 |
| 192 | Turtle Tiger |  | base | ENGINE-ONLY | - | - | - | 2 |
| 193 | Terra the Terrible |  | base | ENGINE-ONLY | - | - | - | 6 |
| 194 | Doron |  | base | ENGINE-ONLY | - | - | - | 0 |
| 195 | Arma Knight |  | base | ENGINE-ONLY | - | - | 3: des_2770_all.json | 0 |
| 196 | Mech Mole Zombie |  | base | ENGINE-ONLY | - | - | - | 0 |
| 197 | Happy Lover |  | base | ENGINE-ONLY | - | - | - | 0 |
| 198 | Penguin Knight |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 199 | Petit Dragon |  | base | UNMEASURED | - | mentioned only: duel_port_j.gd, duel_port_l.gd +2 | 1: poly_tester.json | 0 |
| 200 | Frenzied Panda |  | base | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, custom_effects_spells.gd +16 | - | 4 |
| 201 | Air Marmot of Nefariousness |  | base | UNMEASURED | - | mentioned only: duel_port_f.gd, duel_port_l.gd +1 | - | 0 |
| 202 | Phantom Ghost |  | base | ENGINE-ONLY | - | - | - | 0 |
| 203 | Mabarrel |  | base | ENGINE-ONLY | - | - | - | 0 |
| 204 | Dorover |  | base | ENGINE-ONLY | - | - | - | 0 |
| 205 | Twin Long Rods #1 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 206 | Droll Bird |  | base | ENGINE-ONLY | - | - | - | 0 |
| 207 | Petit Angel |  | base | ENGINE-ONLY | - | - | - | 0 |
| 208 | Winged Cleaver |  | base | ENGINE-ONLY | - | - | - | 0 |
| 209 | Hinotama Soul |  | base | ENGINE-ONLY | - | - | - | 0 |
| 210 | Kaminarikozou |  | base | ENGINE-ONLY | - | - | - | 0 |
| 211 | Meotoko |  | base | ENGINE-ONLY | - | - | - | 0 |
| 212 | Aqua Madoor |  | base | ENGINE-ONLY | - | - | 1: audit_half_a.json | 4 |
| 213 | Kagemusha of the Blue Flame |  | base | ENGINE-ONLY | - | - | - | 0 |
| 214 | Flame Ghost |  | base | ENGINE-ONLY | - | - | - | 0 |
| 215 | Dryad |  | base | ENGINE-ONLY | - | - | - | 0 |
| 216 | B. Skull Dragon |  | base | UNMEASURED | - | mentioned only: extra_card_effects.gd | 1: poly_tester.json | 0 |
| 217 | Two-Mouth Darkruler |  | base | ENGINE-ONLY | - | - | - | 0 |
| 218 | Solitude |  | base | ENGINE-ONLY | - | - | - | 0 |
| 219 | Masked Sorcerer |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 220 | Kumootoko |  | base | ENGINE-ONLY | - | - | - | 0 |
| 221 | Midnight Fiend |  | base | ENGINE-ONLY | - | - | - | 0 |
| 222 | Roaring Ocean Snake |  | base | ENGINE-ONLY | - | - | - | 0 |
| 223 | Trap Master |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: flip_y1.json | 0 |
| 224 | Fiend Sword |  | base | ENGINE-ONLY | - | - | - | 0 |
| 225 | Skull Stalker |  | base | ENGINE-ONLY | - | - | - | 0 |
| 226 | Hitodenchak |  | base | ENGINE-ONLY | - | - | - | 0 |
| 227 | Wood Remains |  | base | ENGINE-ONLY | - | - | - | 0 |
| 228 | Hourglass of Life |  | base | ENGINE-ONLY | - | - | - | 0 |
| 229 | Rare Fish |  | base | ENGINE-ONLY | - | - | - | 0 |
| 230 | Wood Clown |  | base | ENGINE-ONLY | - | - | - | 0 |
| 231 | Madjinn Gunn |  | base | ENGINE-ONLY | - | - | - | 0 |
| 232 | Dark Titan of Terror |  | base | ENGINE-ONLY | - | - | - | 0 |
| 233 | Beautiful Headhuntress |  | base | ENGINE-ONLY | - | - | - | 6 |
| 234 | Wodan the Resident of the Forest |  | base | ENGINE-ONLY | - | - | - | 0 |
| 235 | Guardian of the Labyrinth |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 2 |
| 236 | Haniwa |  | base | ENGINE-ONLY | - | - | - | 0 |
| 237 | Yashinoki |  | base | ENGINE-ONLY | - | - | - | 0 |
| 238 | Vishwar Randi |  | base | ENGINE-ONLY | - | - | - | 0 |
| 239 | The Drdek |  | base | ENGINE-ONLY | - | - | - | 0 |
| 240 | Dark Assailant |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_l.gd | - | 0 |
| 241 | Candle of Fate |  | base | ENGINE-ONLY | - | - | - | 0 |
| 242 | Water Element |  | base | ENGINE-ONLY | - | - | - | 0 |
| 243 | Dissolverock |  | base | ENGINE-ONLY | - | - | - | 0 |
| 244 | Meda Bat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 245 | One Who Hunts Souls |  | base | ENGINE-ONLY | - | - | - | 0 |
| 246 | Root Water |  | base | ENGINE-ONLY | - | - | - | 0 |
| 247 | Master & Expert |  | base | ENGINE-ONLY | - | - | - | 0 |
| 248 | Water Omotics |  | base | ENGINE-ONLY | - | - | - | 5 |
| 249 | Hyo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 250 | Enchanting Mermaid |  | base | ENGINE-ONLY | - | - | - | 4 |
| 251 | Nekogal #1 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 252 | Fairywitch |  | base | ENGINE-ONLY | - | - | - | 0 |
| 253 | Embryonic Beast |  | base | ENGINE-ONLY | - | - | - | 0 |
| 254 | Prevent Rat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 255 | Dimensional Warrior |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_port_f.gd +11 | - | 6 |
| 256 | Stone Armadiller |  | base | UNMEASURED | - | mentioned only: duel.gd, duel_port_l.gd +10 | - | 0 |
| 257 | Beastking of the Swamps |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: batch_54_t_kots.json | 1 |
| 258 | Ancient Sorcerer |  | base | ENGINE-ONLY | - | - | - | 0 |
| 259 | Lunar Queen Elzaim |  | base | ENGINE-ONLY | - | - | - | 0 |
| 260 | Wicked Mirror |  | base | ENGINE-ONLY | - | - | - | 0 |
| 261 | The Little Swordsman of Aile |  | base | ENGINE-ONLY | - | - | - | 2 |
| 262 | Rock Ogre Grotto #2 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 263 | Wing Egg Elf |  | base | ENGINE-ONLY | - | - | - | 0 |
| 264 | The Furious Sea King |  | base | UNMEASURED | - | mentioned only: joey_port_zp.gd, joey_port_zq.gd | - | 0 |
| 265 | Princess of Tsurugi |  | base | ENGINE-ONLY | - | - | 12: p20_265.json | 0 |
| 266 | Unknown Warrior of Fiend |  | base | ENGINE-ONLY | - | - | - | 0 |
| 267 | Sectarian of Secrets |  | base | ENGINE-ONLY | - | - | - | 0 |
| 268 | Versago the Destroyer |  | base | UNMEASURED | - | mentioned only: joey_port_zp.gd | 1: batch_54_t_kots.json | 6 |
| 269 | Wetha |  | base | ENGINE-ONLY | - | - | - | 0 |
| 270 | Megirus Light |  | base | ENGINE-ONLY | - | - | - | 0 |
| 271 | Mavelus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 272 | Ancient Tree of Enlightenment |  | base | ENGINE-ONLY | - | - | - | 0 |
| 273 | Green Phantom King |  | base | ENGINE-ONLY | - | - | - | 0 |
| 274 | Ground Attacker Bugroth |  | base | ENGINE-ONLY | - | - | - | 1 |
| 275 | Ray & Temperature |  | base | ENGINE-ONLY | - | - | - | 2 |
| 276 | Gorgon Egg |  | base | ENGINE-ONLY | - | - | - | 0 |
| 277 | Petit Moth |  | base | ENGINE-ONLY | - | - | - | 0 |
| 278 | King Fog |  | base | ENGINE-ONLY | - | - | - | 2 |
| 279 | Protector of the Throne |  | base | ENGINE-ONLY | - | - | - | 1 |
| 280 | Mystic Clown |  | base | ENGINE-ONLY | - | - | - | 2 |
| 281 | Mystical Sheep #2 |  | base | ENGINE-ONLY | - | - | 1: fgate_player_route.json | 0 |
| 282 | Holograh |  | base | ENGINE-ONLY | - | - | - | 0 |
| 283 | Tao the Chanter |  | base | ENGINE-ONLY | - | - | - | 0 |
| 284 | Serpent Marauder |  | base | ENGINE-ONLY | - | - | - | 0 |
| 285 | Gatekeeper |  | base | ENGINE-ONLY | - | - | - | 0 |
| 286 | Ogre of the Black Shadow |  | base | ENGINE-ONLY | - | - | - | 0 |
| 287 | Dark Artist |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 288 | Change Slime |  | base | ENGINE-ONLY | - | - | - | 0 |
| 289 | Moon Envoy |  | base | ENGINE-ONLY | - | - | - | 0 |
| 290 | Fireyarou |  | base | UNMEASURED | - | mentioned only: duel_port_n.gd | - | 0 |
| 291 | Psychic Kappa |  | base | ENGINE-ONLY | - | - | - | 0 |
| 292 | Masaki the Legendary Swordsman |  | base | ENGINE-ONLY | - | - | 5: pm_chunk0.json | 5 |
| 293 | Dragoness the Wicked Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 294 | Bio Plant |  | base | ENGINE-ONLY | - | - | - | 0 |
| 295 | One-Eyed Shield Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 296 | Cyber Soldier of Darkworld |  | base | ENGINE-ONLY | - | - | - | 7 |
| 297 | Wicked Dragon with the Ersatz Head |  | base | ENGINE-ONLY | - | - | - | 0 |
| 298 | Sonic Maid |  | base | ENGINE-ONLY | - | - | - | 3 |
| 299 | Kurama |  | base | ENGINE-ONLY | - | - | - | 0 |
| 350 | Yaranzo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 351 | Kanan the Swordmistress |  | base | ENGINE-ONLY | - | - | - | 0 |
| 352 | Takriminos |  | base | ENGINE-ONLY | - | - | - | 2 |
| 353 | Stuffed Animal |  | base | ENGINE-ONLY | - | - | - | 2 |
| 354 | Megasonic Eye |  | base | ENGINE-ONLY | - | - | - | 2 |
| 355 | Super War-Lion |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 356 | Yamadron |  | base | ENGINE-ONLY | - | - | - | 3 |
| 357 | Seiyaryu |  | base | ENGINE-ONLY | - | - | - | 0 |
| 358 | Three-Legged Zombies |  | base | ENGINE-ONLY | - | - | - | 6 |
| 359 | Zera The Mant |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 360 | Flying Penguin |  | base | ENGINE-ONLY | - | - | - | 2 |
| 361 | Millennium Shield |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 0 |
| 362 | Fairy's Gift |  | base | ENGINE-ONLY | - | - | - | 8 |
| 364 | Fiend's Mirror |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 365 | Labyrinth Wall |  | base | ENGINE-ONLY | - | - | - | 0 |
| 366 | Jirai Gumo |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 4 |
| 367 | Shadow Ghoul |  | base | WORKS | WORKS (lane-deadcards-2026-12-09.md) | - | - | 3 |
| 368 | Wall Shadow |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 4 |
| 369 | Labyrinth Tank |  | base | ENGINE-ONLY | - | - | - | 0 |
| 370 | Sanga of the Thunder |  | base | ENGINE-ONLY | - | - | - | 0 |
| 371 | Kazejin |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 5 |
| 372 | Suijin |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 373 | Gate Guardian |  | base | FIXED | FIXED (lane-deadcards-2026-12-09.md) | - | 2: ss_menu_sweep_core_B.json | 0 |
| 374 | Dungeon Worm |  | base | ENGINE-ONLY | - | - | - | 0 |
| 375 | Monster Tamer |  | base | ENGINE-ONLY | - | - | - | 0 |
| 376 | Ryu-Kishin Powered |  | base | ENGINE-ONLY | - | - | - | 6 |
| 377 | Swordstalker |  | base | ENGINE-ONLY | - | - | - | 3 |
| 378 | La Jinn the Mystical Genie of the Lamp |  | base | ENGINE-ONLY | - | - | - | 4 |
| 379 | Blue-Eyes Ultimate Dragon |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, extra_card_effects.gd | 3: poly_be3.json | 0 |
| 380 | Toon Alligator |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 0 |
| 381 | Rude Kaiser |  | base | ENGINE-ONLY | - | - | - | 0 |
| 382 | Parrot Dragon |  | base | ENGINE-ONLY | - | - | - | 3 |
| 383 | Dark Rabbit |  | base | ENGINE-ONLY | - | - | - | 0 |
| 384 | Bickuribox |  | base | ENGINE-ONLY | - | - | - | 0 |
| 385 | Harpie's Pet Dragon |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 3 |
| 386 | Mystic Lamp |  | base | ENGINE-ONLY | - | - | - | 0 |
| 387 | Pendulum Machine |  | base | ENGINE-ONLY | - | - | - | 0 |
| 388 | Giltia the D. Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 389 | Launcher Spider |  | base | ENGINE-ONLY | - | - | - | 4 |
| 390 | Zoa |  | base | ENGINE-ONLY | - | - | - | 0 |
| 391 | Metalzoa |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 2: ss_menu_sweep_core_B.json | 0 |
| 392 | Zone Eater |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 393 | Steel Scorpion |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 394 | Dancing Elf |  | base | ENGINE-ONLY | - | - | - | 0 |
| 395 | Ocubeam |  | base | ENGINE-ONLY | - | - | 1: flip_j1.json | 0 |
| 396 | Leghul |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 397 | Ooguchi |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 398 | Swordsman from a Foreign Land |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 399 | Emperor of the Land and Sea |  | base | ENGINE-ONLY | - | - | - | 0 |
| 400 | Ushi Oni |  | base | UNMEASURED | - | mentioned only: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd +8 | - | 3 |
| 401 | Monster Eye |  | base | ENGINE-ONLY | - | - | - | 0 |
| 402 | Leogun |  | base | ENGINE-ONLY | - | - | - | 0 |
| 403 | Tatsunootoshigo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 404 | Saber Slasher |  | base | ENGINE-ONLY | - | - | - | 0 |
| 405 | Yaiba Robo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 406 | Machine King |  | base | ENGINE-ONLY | - | - | - | 5 |
| 407 | Giant Mech-Soldier |  | base | ENGINE-ONLY | - | - | - | 0 |
| 408 | Metal Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 409 | Mechanical Spider |  | base | ENGINE-ONLY | - | - | - | 0 |
| 410 | Bat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 411 | Giga-Tech Wolf |  | base | ENGINE-ONLY | - | - | - | 1 |
| 412 | Cyber Soldier |  | base | ENGINE-ONLY | - | - | - | 0 |
| 413 | Shovel Crusher |  | base | ENGINE-ONLY | - | - | - | 0 |
| 414 | Mechanicalchaser |  | base | ENGINE-ONLY | - | - | - | 0 |
| 415 | Blocker |  | base | ENGINE-ONLY | - | - | - | 0 |
| 416 | Blast Juggler |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 417 | Golgoil |  | base | ENGINE-ONLY | - | - | - | 0 |
| 418 | Giganto |  | base | ENGINE-ONLY | - | - | - | 0 |
| 419 | Cyber-Stein |  | base | ENGINE-ONLY | - | - | - | 2 |
| 420 | Cyber Commander |  | base | ENGINE-ONLY | - | - | - | 0 |
| 421 | Jinzo #7 |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: p1_b27.json | 0 |
| 422 | Dice Armadillo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 423 | Sky Dragon |  | base | ENGINE-ONLY | - | - | - | 1 |
| 424 | Thunder Dragon |  | base | ENGINE-ONLY | - | - | - | 3 |
| 425 | Stone D. |  | base | ENGINE-ONLY | - | - | - | 0 |
| 426 | Kaiser Dragon |  | base | ENGINE-ONLY | - | - | 2: nv_cost_cells.json | 0 |
| 427 | Magician of Faith |  | base | ENGINE-ONLY | - | - | 16: flip_427_own.json | 0 |
| 428 | Goddess of Whim |  | base | ENGINE-ONLY | - | - | - | 0 |
| 429 | Water Magician |  | base | ENGINE-ONLY | - | - | - | 4 |
| 430 | Ice Water |  | base | ENGINE-ONLY | - | - | - | 0 |
| 431 | Waterdragon Fairy |  | base | ENGINE-ONLY | - | - | - | 0 |
| 432 | Ancient Elf |  | base | ENGINE-ONLY | - | - | - | 4 |
| 433 | Beautiful Beast Trainer |  | base | ENGINE-ONLY | - | - | - | 0 |
| 434 | Water Girl |  | base | ENGINE-ONLY | - | - | - | 0 |
| 435 | White Dolphin |  | base | ENGINE-ONLY | - | - | - | 0 |
| 436 | Deepsea Shark |  | base | ENGINE-ONLY | - | - | - | 0 |
| 437 | Metal Fish |  | base | ENGINE-ONLY | - | - | - | 1 |
| 438 | Bottom Dweller |  | base | ENGINE-ONLY | - | - | - | 2 |
| 439 | 7 Colored Fish |  | base | ENGINE-ONLY | - | - | 1: group_a_2697_stats.json | 4 |
| 440 | Mech Bass |  | base | ENGINE-ONLY | - | - | - | 0 |
| 441 | Aqua Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 442 | Sea King Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 443 | Turu-Purun |  | base | ENGINE-ONLY | - | - | - | 0 |
| 444 | Guardian of the Sea |  | base | ENGINE-ONLY | - | - | - | 0 |
| 445 | Aqua Snake |  | base | ENGINE-ONLY | - | - | 1: ss_banish_cost3.json | 0 |
| 446 | Giant Red Seasnake |  | base | ENGINE-ONLY | - | - | - | 4 |
| 447 | Spike Seadra |  | base | ENGINE-ONLY | - | - | - | 3 |
| 448 | 30,000-Year White Turtle |  | base | ENGINE-ONLY | - | - | - | 0 |
| 449 | Kappa Avenger |  | base | ENGINE-ONLY | - | - | - | 0 |
| 450 | Kanikabuto |  | base | ENGINE-ONLY | - | - | - | 0 |
| 451 | Zarigun |  | base | ENGINE-ONLY | - | - | - | 0 |
| 453 | Destroyer Golem |  | base | ENGINE-ONLY | - | - | - | 2 |
| 454 | Barrel Rock |  | base | ENGINE-ONLY | - | - | - | 0 |
| 455 | Minomushi Warrior |  | base | ENGINE-ONLY | - | - | - | 0 |
| 456 | Stone Ghost |  | base | ENGINE-ONLY | - | - | - | 0 |
| 457 | Kaminari Attack |  | base | ENGINE-ONLY | - | - | - | 0 |
| 458 | Tripwire Beast |  | base | ENGINE-ONLY | - | - | - | 4 |
| 459 | Bolt Escargot |  | base | ENGINE-ONLY | - | - | - | 0 |
| 460 | Bolt Penguin |  | base | ENGINE-ONLY | - | - | - | 0 |
| 461 | The Immortal of Thunder |  | base | ENGINE-ONLY | - | - | 2: flip_j1.json | 1 |
| 462 | Electric Snake |  | base | ENGINE-ONLY | - | - | 2: nv_cost_cells.json | 0 |
| 463 | Wing Eagle |  | base | ENGINE-ONLY | - | - | - | 0 |
| 464 | Punished Eagle |  | base | ENGINE-ONLY | - | - | - | 0 |
| 465 | Skull Red Bird |  | base | ENGINE-ONLY | - | - | - | 0 |
| 466 | Crimson Sunbird |  | base | ENGINE-ONLY | - | - | - | 0 |
| 467 | Queen Bird |  | base | ENGINE-ONLY | - | - | - | 1 |
| 468 | Armed Ninja |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: flip_y1.json | 0 |
| 469 | Magical Ghost |  | base | ENGINE-ONLY | - | - | - | 0 |
| 470 | Soul Hunter |  | base | ENGINE-ONLY | - | - | - | 0 |
| 471 | Air Eater |  | base | ENGINE-ONLY | - | - | - | 0 |
| 472 | Vermillion Sparrow |  | base | ENGINE-ONLY | - | - | - | 0 |
| 473 | Sea Kamen |  | base | ENGINE-ONLY | - | - | - | 0 |
| 474 | Sinister Serpent |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 475 | Ganigumo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 476 | Alinsection |  | base | ENGINE-ONLY | - | - | - | 0 |
| 477 | Insect Soldiers of the Sky |  | base | ENGINE-ONLY | - | - | - | 4 |
| 478 | Cockroach Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 479 | Kuwagata Alpha |  | base | ENGINE-ONLY | - | - | - | 4 |
| 480 | Burglar |  | base | ENGINE-ONLY | - | - | - | 0 |
| 481 | Pragtical |  | base | ENGINE-ONLY | - | - | - | 0 |
| 482 | Garvas |  | base | ENGINE-ONLY | - | - | - | 0 |
| 483 | Ameba |  | base | ENGINE-ONLY | - | - | 1: probe_3155_keepmap.json | 0 |
| 484 | Korogashi |  | base | ENGINE-ONLY | - | - | - | 0 |
| 485 | Boo Koo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 486 | Flower Wolf |  | base | ENGINE-ONLY | - | - | - | 0 |
| 487 | Rainbow Flower |  | base | ENGINE-ONLY | - | - | - | 0 |
| 488 | Barrel Lily |  | base | ENGINE-ONLY | - | - | - | 0 |
| 489 | Needle Ball |  | base | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 7: flip_489_needleball.json | 0 |
| 490 | Peacock |  | base | ENGINE-ONLY | - | - | - | 0 |
| 491 | Hoshiningen |  | base | ENGINE-ONLY | - | - | 1: probe_spotcheck_491_hoshiningen.json | 0 |
| 492 | Maha Vailo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 493 | Rainbow Marine Mermaid |  | base | ENGINE-ONLY | - | - | - | 0 |
| 494 | Musician King |  | base | ENGINE-ONLY | - | - | - | 0 |
| 495 | Wilmee |  | base | ENGINE-ONLY | - | - | - | 0 |
| 496 | Yado Karu |  | base | ENGINE-ONLY | - | - | - | 0 |
| 497 | Morinphen |  | base | ENGINE-ONLY | - | - | - | 0 |
| 498 | Kattapillar |  | base | ENGINE-ONLY | - | - | - | 0 |
| 499 | Dragon Seeker |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 500 | Man-Eater Bug |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 20: flip_sweep_b.json | 0 |
| 501 | D. Human |  | base | UNMEASURED | - | mentioned only: duel_port_b.gd, duel_port_h.gd +2 | - | 0 |
| 502 | Turtle Raccoon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 503 | Fungi of the Musk |  | base | ENGINE-ONLY | - | - | - | 0 |
| 504 | Prisman |  | base | ENGINE-ONLY | - | - | - | 0 |
| 505 | Gale Dogra |  | base | ENGINE-ONLY | - | - | - | 0 |
| 506 | Crazy Fish |  | base | ENGINE-ONLY | - | - | - | 0 |
| 507 | Cyber Saurus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 508 | Bracchio-raidus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 509 | Laughing Flower |  | base | ENGINE-ONLY | - | - | - | 0 |
| 510 | Bean Soldier |  | base | ENGINE-ONLY | - | - | - | 3 |
| 511 | Cannon Soldier |  | base | UNMEASURED | - | mentioned only: duel_base.gd, duel_decl.gd | - | 3 |
| 512 | Guardian of the Throne Room |  | base | UNMEASURED | - | mentioned only: joey_base.gd, joey_port_zo.gd | - | 2 |
| 513 | Brave Scizzar |  | base | ENGINE-ONLY | - | - | - | 0 |
| 514 | The Statue of Easter Island |  | base | ENGINE-ONLY | - | - | - | 3 |
| 515 | Muka Muka |  | base | ENGINE-ONLY | - | - | - | 0 |
| 516 | Sand Stone |  | base | ENGINE-ONLY | - | - | - | 0 |
| 517 | Boulder Tortoise |  | base | ENGINE-ONLY | - | - | - | 0 |
| 518 | Fire Kraken |  | base | ENGINE-ONLY | - | - | - | 3 |
| 519 | Turtle Bird |  | base | ENGINE-ONLY | - | - | - | 1 |
| 520 | Skullbird |  | base | ENGINE-ONLY | - | - | - | 0 |
| 521 | Monstrous Bird |  | base | ENGINE-ONLY | - | - | - | 0 |
| 522 | The Bistro Butcher |  | base | ENGINE-ONLY | - | - | - | 4 |
| 523 | Star Boy |  | base | ENGINE-ONLY | - | - | - | 0 |
| 524 | Spirit of the Mountain |  | base | ENGINE-ONLY | - | - | - | 0 |
| 525 | Neck Hunter |  | base | UNMEASURED | - | mentioned only: duel_base.gd, joey_port_zk.gd | - | 0 |
| 526 | Milus Radiant |  | base | ENGINE-ONLY | - | - | - | 0 |
| 527 | Togex |  | base | ENGINE-ONLY | - | - | - | 0 |
| 528 | Flame Cerebrus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 529 | Eldeen |  | base | ENGINE-ONLY | - | - | - | 0 |
| 530 | Mystical Sand |  | base | ENGINE-ONLY | - | - | - | 0 |
| 531 | Gemini Elf |  | base | UNMEASURED | - | mentioned only: duel_port_b.gd | - | 5 |
| 532 | Kwagar Hercules |  | base | ENGINE-ONLY | - | - | - | 0 |
| 533 | Minar |  | base | ENGINE-ONLY | - | - | - | 3 |
| 534 | Kamakiriman |  | base | ENGINE-ONLY | - | - | - | 0 |
| 535 | Mechaleon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 536 | Mega Thunderball |  | base | ENGINE-ONLY | - | - | - | 0 |
| 537 | Niwatori |  | base | ENGINE-ONLY | - | - | - | 0 |
| 538 | Corroding Shark |  | base | ENGINE-ONLY | - | - | - | 6 |
| 539 | Skelengel |  | base | ENGINE-ONLY | - | - | 8: flip_classic_own_side.json | 1 |
| 540 | Hane-Hane |  | base | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_horus.gd, custom_effects_monsters_1.gd | 14: flip_sweep_b.json | 0 |
| 541 | Misairuzame |  | base | ENGINE-ONLY | - | - | - | 2 |
| 542 | Tongyo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 543 | Dharma Cannon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 544 | Skelgon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 545 | Wow Warrior |  | base | ENGINE-ONLY | - | - | - | 4 |
| 546 | Griggle |  | base | ENGINE-ONLY | - | - | - | 0 |
| 547 | Bone Mouse |  | base | ENGINE-ONLY | - | - | - | 0 |
| 548 | Frog The Jam |  | base | ENGINE-ONLY | - | - | - | 0 |
| 549 | Behegon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 550 | Dark Elf |  | base | ENGINE-ONLY | - | - | - | 3 |
| 551 | Winged Dragon, Guardian of the Fortress #2 |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 1 |
| 552 | Mushroom Man #2 |  | base | ENGINE-ONLY | - | - | - | 4 |
| 553 | Lava Battleguard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 554 | Tyhone #2 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 555 | The Wandering Doomed |  | base | ENGINE-ONLY | - | - | - | 0 |
| 556 | Steel Ogre Grotto #1 |  | base | ENGINE-ONLY | - | - | 1: ss_prims.json | 2 |
| 557 | Pot the Trick |  | base | ENGINE-ONLY | - | - | - | 0 |
| 558 | Oscillo Hero |  | base | ENGINE-ONLY | - | - | - | 4 |
| 559 | Invader from Another Dimension |  | base | ENGINE-ONLY | - | - | - | 0 |
| 560 | Lesser Dragon |  | base | ENGINE-ONLY | - | - | - | 3 |
| 561 | Needle Worm |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: flip_sweep_a.json | 0 |
| 562 | Wretched Ghost of the Attic |  | base | ENGINE-ONLY | - | - | 1: probe_clause_3203_control.json | 0 |
| 563 | Great Mammoth of Goldfine |  | base | ENGINE-ONLY | - | - | - | 0 |
| 564 | Man-eating Black Shark |  | base | ENGINE-ONLY | - | - | - | 0 |
| 565 | Yormungarde |  | base | ENGINE-ONLY | - | - | - | 0 |
| 566 | Darkworld Thorns |  | base | ENGINE-ONLY | - | - | - | 2 |
| 567 | Anthrosaurus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 568 | Drooling Lizard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 569 | Trakadon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 570 | B. Dragon Jungle King |  | base | ENGINE-ONLY | - | - | - | 0 |
| 571 | Empress Judge |  | base | ENGINE-ONLY | - | - | - | 0 |
| 572 | Little D |  | base | ENGINE-ONLY | - | - | - | 0 |
| 573 | Witch of the Black Forest |  | base | ENGINE-ONLY | - | - | 1: searcher_573_witch.json | 96 |
| 574 | Ancient One of the Deep Forest |  | base | ENGINE-ONLY | - | - | - | 4 |
| 575 | Giant Scorpion of the Tundra |  | base | ENGINE-ONLY | - | - | - | 0 |
| 576 | Crow Goblin |  | base | ENGINE-ONLY | - | - | 2: kb3039.json | 0 |
| 577 | Leo Wizard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 578 | Abyss Flower |  | base | ENGINE-ONLY | - | - | - | 0 |
| 579 | Patrol Robo |  | base | ENGINE-ONLY | - | - | - | 3 |
| 580 | Takuhee |  | base | ENGINE-ONLY | - | - | - | 4 |
| 581 | Dark Witch |  | base | ENGINE-ONLY | - | - | - | 4 |
| 582 | Weather Report |  | base | ENGINE-ONLY | - | - | 1: flip_blanks.json | 0 |
| 583 | Binding Chain |  | base | ENGINE-ONLY | - | - | - | 0 |
| 584 | Mechanical Snail |  | base | ENGINE-ONLY | - | - | - | 0 |
| 585 | Greenkappa |  | base | UNMEASURED | - | id: custom_effects_horus.gd, custom_effects_monsters_1.gd | 1: flip_nofixture.json | 0 |
| 586 | Mon Larvas |  | base | ENGINE-ONLY | - | - | - | 0 |
| 587 | Living Vase |  | base | ENGINE-ONLY | - | - | - | 0 |
| 588 | Tentacle Plant |  | base | ENGINE-ONLY | - | - | - | 0 |
| 589 | Beaked Snake |  | base | ENGINE-ONLY | - | - | - | 0 |
| 590 | Morphing Jar |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd | 1: flip_sweep_b.json | 0 |
| 591 | Muse-A |  | base | ENGINE-ONLY | - | - | - | 0 |
| 592 | Giant Turtle Who Feeds on Flames |  | base | ENGINE-ONLY | - | - | - | 3 |
| 593 | Rose Spectre of Dunn |  | base | ENGINE-ONLY | - | - | - | 0 |
| 594 | Fiend Reflection #1 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 595 | Ghoul with an Appetite |  | base | ENGINE-ONLY | - | - | - | 0 |
| 596 | Pale Beast |  | base | ENGINE-ONLY | - | - | - | 2 |
| 597 | Little Chimera |  | base | ENGINE-ONLY | - | - | - | 0 |
| 598 | Violent Rain |  | base | ENGINE-ONLY | - | - | - | 0 |
| 599 | Key Mace #2 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 600 | Tenderness |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, duel_base.gd +4 | - | 0 |
| 601 | Penguin Soldier |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 6: hane540_v8.json | 0 |
| 602 | Fairy Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 603 | Obese Marmot of Nefariousness |  | base | ENGINE-ONLY | - | - | - | 0 |
| 604 | Liquid Beast |  | base | ENGINE-ONLY | - | - | - | 1 |
| 605 | Twin Long Rods #2 |  | base | ENGINE-ONLY | - | - | - | 3 |
| 606 | Great Bill |  | base | ENGINE-ONLY | - | - | - | 0 |
| 607 | Shining Friendship |  | base | ENGINE-ONLY | - | - | - | 0 |
| 608 | Bladefly |  | base | ENGINE-ONLY | - | - | - | 0 |
| 609 | Electric Lizard |  | base | ENGINE-ONLY | - | - | - | 2 |
| 610 | Hiro's Shadow Scout |  | base | ENGINE-ONLY | - | - | 1: flip_nofixture.json | 0 |
| 611 | Lady of Faith |  | base | ENGINE-ONLY | - | - | - | 6 |
| 612 | Twin-Headed Thunder Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 613 | Hunter Spider |  | base | ENGINE-ONLY | - | - | - | 1 |
| 614 | Armored Starfish |  | base | ENGINE-ONLY | - | - | 1: ss_banish_cost3.json | 2 |
| 615 | Hourglass of Courage |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: probe_placement_615.json | 0 |
| 616 | Marine Beast |  | base | ENGINE-ONLY | - | - | - | 0 |
| 617 | Warrior of Tradition |  | base | ENGINE-ONLY | - | - | - | 0 |
| 618 | Rock Spirit |  | base | ENGINE-ONLY | - | - | - | 0 |
| 619 | Snakeyashi |  | base | ENGINE-ONLY | - | - | - | 0 |
| 620 | Succubus Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 621 | Ill Witch |  | base | ENGINE-ONLY | - | - | - | 0 |
| 622 | The Thing That Hides in the Mud |  | base | ENGINE-ONLY | - | - | - | 0 |
| 623 | High Tide Gyojin |  | base | ENGINE-ONLY | - | - | - | 2 |
| 624 | Fairy of the Fountain |  | base | ENGINE-ONLY | - | - | - | 0 |
| 625 | Amazon of the Seas |  | base | ENGINE-ONLY | - | - | - | 0 |
| 626 | Nekogal #2 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 627 | Witch's Apprentice |  | base | WORKS | WORKS (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 628 | Armored Rat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 629 | Ancient Lizard Warrior |  | base | ENGINE-ONLY | - | - | - | 3 |
| 630 | Maiden of the Moonlight |  | base | ENGINE-ONLY | - | - | - | 2 |
| 631 | Stone Ogre Grotto |  | base | ENGINE-ONLY | - | - | - | 4 |
| 632 | Winged Egg of New Life |  | base | ENGINE-ONLY | - | - | - | 0 |
| 633 | Night Lizard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 634 | Queen's Double |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 635 | Blue-Winged Crown |  | base | ENGINE-ONLY | - | - | - | 3 |
| 636 | Trent |  | base | ENGINE-ONLY | - | - | - | 2 |
| 637 | Queen of Autumn Leaves |  | base | ENGINE-ONLY | - | - | - | 4 |
| 638 | Amphibious Bugroth |  | base | ENGINE-ONLY | - | - | - | 0 |
| 639 | Acid Crawler |  | base | ENGINE-ONLY | - | - | - | 0 |
| 640 | Invader of the Throne |  | base | ENGINE-ONLY | - | - | 1: flip_sweep_b.json | 0 |
| 641 | Mystical Sheep #1 |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: batch_54_t_kots.json | 0 |
| 642 | Disk Magician |  | base | ENGINE-ONLY | - | - | - | 0 |
| 643 | Flame Viper |  | base | ENGINE-ONLY | - | - | - | 0 |
| 644 | Royal Guard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 645 | Gruesome Goo |  | base | ENGINE-ONLY | - | - | - | 0 |
| 646 | Hyosube |  | base | ENGINE-ONLY | - | - | - | 1 |
| 647 | Machine Attacker |  | base | ENGINE-ONLY | - | - | - | 0 |
| 648 | Hibikime |  | base | ENGINE-ONLY | - | - | - | 4 |
| 649 | Whiptail Crow |  | base | ENGINE-ONLY | - | - | - | 2 |
| 700 | Performance of Sword |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_effects_monsters_1.gd +10 | 2: ss_menu_sweep_core_B.json | 0 |
| 701 | Hungry Burger |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 703 | Skull Guardian |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 704 | Tri-Horned Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 705 | Serpent Night Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 706 | Skull Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 707 | Cosmo Queen |  | base | ENGINE-ONLY | - | - | - | 0 |
| 708 | Chakra |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 709 | Crab Turtle |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 710 | Mikazukinoyaiba |  | base | ENGINE-ONLY | - | - | - | 4 |
| 711 | Meteor Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 712 | Meteor B. Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 713 | Firewing Pegasus |  | base | ENGINE-ONLY | - | - | - | 0 |
| 715 | Garma Sword |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 716 | Javelin Beetle |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 717 | Fortress Whale |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 718 | Dokurorider |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 721 | Magician of Black Chaos |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 3: ritual_dark_magic_720.json | 0 |
| 722 | Slot Machine |  | base | ENGINE-ONLY | - | - | - | 3 |
| 724 | Red Archery Girl |  | base | ENGINE-ONLY | - | - | - | 7 |
| 725 | Ryu-Ran |  | base | ENGINE-ONLY | - | - | - | 4 |
| 726 | Manga Ryu-Ran |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 5 |
| 727 | Toon Mermaid |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 9 |
| 728 | Toon Summoned Skull |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 729 | Dark-Eyes Illusionist |  | base | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 1: flip_nofixture.json | 0 |
| 730 | Relinquished |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 2: ss_menu_sweep_core_B.json | 0 |
| 731 | Jigen Bakudan |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 734 | Steel Ogre Grotto #2 |  | base | ENGINE-ONLY | - | - | - | 1 |
| 735 | Blast Sphere |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 7 |
| 736 | Hyozanryu |  | base | ENGINE-ONLY | - | - | - | 0 |
| 737 | Alpha The Magnet Warrior |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 6 |
| 740 | Lord of D. |  | base | UNMEASURED | - | mentioned only: joey_flute.gd | 2: joey_flute4.json | 6 |
| 741 | Red-Eyes Black Metal Dragon |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 2: ss_menu_sweep_core_B.json | 1 |
| 742 | Barrel Dragon |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 744 | Panther Warrior |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 3 |
| 745 | Three-Headed Geedo |  | base | ENGINE-ONLY | - | - | - | 7 |
| 746 | Gazelle the King of Mythical Beasts |  | base | ENGINE-ONLY | - | - | 1: searcher_573_witch.json | 1 |
| 751 | Jinzo |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: snare2704.json | 4 |
| 756 | Beta The Magnet Warrior |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 3 |
| 759 | Dark Magician Girl |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd, custom_effects_spells.gd +1 | - | 6 |
| 760 | Alligator's Sword |  | base | ENGINE-ONLY | - | - | - | 1 |
| 761 | Insect Queen |  | base | WORKS | WORKS (lane-deadcards-2026-12-09.md) | - | - | 5 |
| 762 | Parasite Paracide |  | base | ENGINE-ONLY | - | - | - | 0 |
| 766 | Blue-Eyes Toon Dragon |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 2: ss_menu_sweep_core_B.json | 2 |
| 794 | Dunames Dark Witch |  | base | ENGINE-ONLY | - | - | - | 3 |
| 795 | Garnecia Elefantis |  | base | ENGINE-ONLY | - | - | - | 4 |
| 796 | Total Defense Shogun |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 798 | Cyber-Tech Alligator |  | base | ENGINE-ONLY | - | - | - | 1 |
| 800 | Gamma The Magnet Warrior |  | base | UNMEASURED | - | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +17 | - | 1 |
| 808 | Buster Blader |  | base | UNMEASURED | - | name only: custom_effects_traps.gd | 3: batch_54_t_kots.json | 0 |
| 812 | Alligator's Sword Dragon |  | base | ENGINE-ONLY | - | - | - | 0 |
| 837 | Vorse Raider |  | base | ENGINE-ONLY | - | - | - | 5 |
| 845 | Valkyrion the Magna Warrior |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 0 |
| 1044 | The Unhappy Maiden |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1048 | The Stern Mystic |  | base | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 10: flip_1048_1521.json | 2 |
| 1049 | Wall of Illusion |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 1 |
| 1050 | Neo the Magic Swordsman |  | base | ENGINE-ONLY | - | - | - | 5 |
| 1051 | Baron of the Fiend Sword |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1052 | Man-Eating Treasure Chest |  | base | ENGINE-ONLY | - | - | - | 5 |
| 1053 | Sorcerer of the Doomed |  | base | ENGINE-ONLY | - | - | - | 4 |
| 1106 | Cyber Jar |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 6: core_regression.json | 4 |
| 1107 | Banisher of the Light |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1108 | Giant Rat |  | base | ENGINE-ONLY | - | - | - | 8 |
| 1109 | Senju of the Thousand Hands |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1110 | UFO Turtle |  | base | ENGINE-ONLY | - | - | - | 8 |
| 1111 | Flash Assailant |  | base | ENGINE-ONLY | - | - | 1: probe_spotcheck_1111_flash_assailant.json | 3 |
| 1112 | Karate Man |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 2 |
| 1113 | Dark Zebra |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 3 |
| 1114 | Giant Germ |  | base | ENGINE-ONLY | - | - | - | 2 |
| 1115 | Nimble Momonga |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1116 | Spear Cretin |  | base | ENGINE-ONLY | - | - | 1: flip_blanks.json | 0 |
| 1117 | Shining Angel |  | base | ENGINE-ONLY | - | - | - | 8 |
| 1118 | Boar Soldier |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: audit_half_a.json | 3 |
| 1119 | Mother Grizzly |  | base | ENGINE-ONLY | - | - | - | 8 |
| 1120 | Flying Kamakiri #1 |  | base | ENGINE-ONLY | - | - | - | 6 |
| 1121 | Ceremonial Bell |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 1122 | Sonic Bird |  | base | ENGINE-ONLY | - | - | 4: alias_ritual_deck_search.json | 5 |
| 1123 | Mystic Tomato |  | base | ENGINE-ONLY | - | - | - | 17 |
| 1124 | Kotodama |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1163 | Morphing Jar #2 |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1165 | Flame Champion |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1166 | Twin-Headed Fire Dragon |  | base | ENGINE-ONLY | - | - | - | 5 |
| 1167 | Darkfire Soldier #1 |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1168 | Mr. Volcano |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1169 | Darkfire Soldier #2 |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1170 | Kiseitai |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 1171 | Cyber Falcon |  | base | ENGINE-ONLY | - | - | - | 4 |
| 1173 | Flying Kamakiri #2 |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1174 | Harpie's Brother |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: fgate_player_route.json | 3 |
| 1201 | Big Shield Gardna |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: probe_1201_diag.json | 0 |
| 1202 | Dark Sage |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 1231 | Rocket Warrior |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 1 |
| 1240 | Berfomet |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1241 | Chimera the Flying Mythical Beast |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1242 | Beast of Gilfer |  | base | ENGINE-ONLY | - | - | - | 5 |
| 1243 | Ancient Lamp |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1246 | Copycat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1249 | Cyber Harpie |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: probe_spotcheck_1249_cyber_harpie.json | 0 |
| 1250 | Swift Gaia the Fierce Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1251 | Obnoxious Celtic Guard |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1252 | Fairy King Truesdale |  | base | WORKS | WORKS (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 1253 | Kinetic Soldier |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1254 | Slate Warrior |  | base | ENGINE-ONLY | - | - | 7: audit_battle_destroy.json | 5 |
| 1255 | Electromagnetic Bagworm |  | base | ENGINE-ONLY | - | - | 1: audit_battle_destroy.json | 0 |
| 1256 | Rigras Leever |  | base | ENGINE-ONLY | - | - | 5: audit_battle_destroy.json | 6 |
| 1257 | Masked Beast Des Gardius |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1307 | Bubonic Vermin |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 1: flip_nofixture.json | 1 |
| 1308 | Dark Bat |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1309 | Oni Tank T-34 |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1310 | Overdrive |  | base | ENGINE-ONLY | - | - | - | 6 |
| 1326 | The Legendary Fisherman |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1327 | Sword Hunter |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1328 | Drill Bug |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1329 | Deepsea Warrior |  | base | ENGINE-ONLY | - | - | - | 4 |
| 1330 | Bite Shoes |  | base | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: flip_blanks.json | 0 |
| 1331 | Spikebot |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1332 | Invitation to a Dark Sleep |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1333 | Thousand-Eyes Idol |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1334 | Thousand-Eyes Restrict |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1335 | Girochin Kuwagata |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1336 | Hayabusa Knight |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1337 | Bombardment Beetle |  | base | UNMEASURED | - | id: custom_effects_horus.gd, custom_effects_monsters_1.gd | 2: flip_nofixture.json | 0 |
| 1338 | 4-Starred Ladybug of Doom |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 2: flip_j1.json | 3 |
| 1339 | Gradius |  | base | UNMEASURED | - | name only: custom_effects_monsters_1.gd | - | 5 |
| 1340 | Red-Moon Baby |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1341 | Mad Sword Beast |  | base | ENGINE-ONLY | - | - | 1: p1_b27.json | 0 |
| 1342 | Skull Mariner |  | base | ENGINE-ONLY | - | - | - | 6 |
| 1343 | The All-Seeing White Tiger |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1344 | Goblin Attack Force |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1345 | Island Turtle |  | base | ENGINE-ONLY | - | - | - | 2 |
| 1346 | Wingweaver |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1347 | Science Soldier |  | base | ENGINE-ONLY | - | - | - | 2 |
| 1348 | Souls of the Forgotten |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1349 | Dokuroyaiba |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1350 | The Fiend Megacyber |  | base | FIXED | FIXED (lane-deadcards-2026-12-09.md) | - | - | 4 |
| 1351 | Gearfried the Iron Knight |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1401 | Swordsman of Landstar |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1402 | Humanoid Slime |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1403 | Worm Drake |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1404 | Humanoid Worm Drake |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1405 | Revival Jam |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1406 | Flying Fish |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1407 | Amphibian Beast |  | base | ENGINE-ONLY | - | - | - | 4 |
| 1408 | Shining Abyss |  | base | ENGINE-ONLY | - | - | - | 6 |
| 1409 | Gadget Soldier |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: searcher_573_witch.json | 7 |
| 1410 | Grand Tiki Elder |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1411 | The Masked Beast |  | base | ENGINE-ONLY | - | - | 11: ab2769.json | 0 |
| 1412 | Melchid the Four-Face Beast |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1413 | Nuvia the Wicked |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1430 | Lady Panther |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1431 | The Unfriendly Amazon |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1432 | Amazon Archer |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1433 | Crimson Sentry |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 1 |
| 1434 | Fire Princess |  | base | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 1 |
| 1435 | Lady Assailant of Flames |  | base | UNMEASURED | - | id: custom_effects_horus.gd | 2: flip_j1.json | 1 |
| 1436 | Fire Sorcerer |  | base | ENGINE-ONLY | - | - | 2: flip_j2.json | 0 |
| 1437 | Spirit of the Breeze |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1438 | Dancing Fairy |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1439 | Fairy Guardian |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1440 | Empress Mantis |  | base | ENGINE-ONLY | - | - | - | 5 |
| 1441 | Cure Mermaid |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1442 | Hysteric Fairy |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1443 | Bio-Mage |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1444 | The Forgiving Maiden |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1445 | St. Joan |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1446 | Marie the Fallen One |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1501 | The Portrait's Secret |  | base | UNMEASURED | - | mentioned only: joey_port_zm.gd | - | 5 |
| 1502 | The Gross Ghost of Fled Dreams |  | base | ENGINE-ONLY | - | - | - | 1 |
| 1503 | Headless Knight |  | base | ENGINE-ONLY | - | - | - | 4 |
| 1504 | Earthbound Spirit |  | base | ENGINE-ONLY | - | - | 10: flip_j1.json | 0 |
| 1505 | The Earl of Demise |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1506 | Boneheimer |  | base | ENGINE-ONLY | - | - | - | 3 |
| 1507 | Flame Dancer |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1508 | Spherous Lady |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1509 | Lightning Conger |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1510 | Jowgen the Spiritualist |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1511 | Kycoo the Ghost Destroyer |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 3 |
| 1512 | Summoner of Illusions |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1513 | Bazoo the Soul-Eater |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 5 |
| 1514 | Dark Necrofear |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 5 |
| 1515 | Soul of Purity and Light |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 3 |
| 1516 | Spirit of Flames |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 2 |
| 1517 | Aqua Spirit |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 5 |
| 1518 | The Rock Spirit |  | base | FIXED | FIXED (lane-deadcards-2026-12-09.md) | - | 2: ss_menu_sweep_core_B.json | 0 |
| 1519 | Garuda the Wind Spirit |  | base | ENGINE-ONLY | - | - | 2: ss_menu_sweep_core_B.json | 5 |
| 1520 | Gilasaurus |  | base | UNMEASURED | - | name only: duel_port_l.gd | 8: leg_all.json | 0 |
| 1521 | Tornado Bird |  | base | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 9: flip_1048_1521.json | 2 |
| 1522 | Dreamsprite |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1523 | Zombyra the Dark |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1524 | Supply |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 1 |
| 1525 | Maryokutai |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 1 |
| 1526 | The Last Warrior from Another Planet |  | base | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 1901 | Kuriboh |  | base | UNMEASURED | - | name only: custom_duel_ops.gd, custom_effects_spells.gd | - | 0 |
| 1903 | Glory of the King's Hand |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1920 | Insect Monster Token |  | base | ENGINE-ONLY | - | - | - | 0 |
| 1921 | Kuriboh Token |  | base | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: jam.json | 0 |
| 1922 | Sheep Token |  | base | ENGINE-ONLY | - | - | 1: jam.json | 0 |
| 1923 | Slime Token |  | base | ENGINE-ONLY | - | - | 1: jam.json | 0 |
| 1924 | Ojama Token | normal | extra | UNMEASURED | - | name only: custom_card_effects.gd, custom_duel_ops.gd | 1: ojama_trio_joey.json | 0 |
| 2000 | Blue-Eyes White Dragon |  | base | UNMEASURED | - | mentioned only: card_tables.gd, custom_duel_ops.gd +29 | 85: ask_defer_2532.json | 3 |
| 2034 | Dark Magician |  | base | UNMEASURED | - | name only: custom_duel_ops.gd, custom_effects_traps.gd | 1: batch_54_w_multi.json | 1 |
| 2387 | Pendulum Machine |  | base | ENGINE-ONLY | - | - | - | 0 |
| 2500 | Obelisk the Tormentor | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd +1 | 22: bdf_2870.json | 0 |
| 2501 | The Winged Dragon of Ra | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_horus.gd, custom_effects_monsters_1.gd +2 | 13: core_regression.json | 0 |
| 2502 | Slifer the Sky Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd, custom_effects_traps.gd | 11: core_regression.json | 0 |
| 2503 | The Winged Dragon of Ra - Sphere Mode | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_horus.gd, custom_effects_monsters_1.gd | 2: god_sphere_attack.json | 0 |
| 2504 | The Winged Dragon of Ra - Immortal Phoenix | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd, custom_effects_monsters_1.gd | 6: god_phoenix_unaffected.json | 0 |
| 2505 | Holactie the Creator of Light | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd, custom_effects_monsters_1.gd, extra_card_effects.gd | 8: core_regression.json | 0 |
| 2506 | Amulet Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | 1: hero19_3691.json | 0 |
| 2508 | Armed Dragon LV10 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 20: core_regression.json | 0 |
| 2509 | Armed Dragon LV10 White | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 17: armed10_list_cancel.json | 0 |
| 2510 | Armed Dragon LV3 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 21: battle_atk_3202_inferno.json | 4 |
| 2511 | Armed Dragon LV5 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 17: armed10_list_cancel.json | 12 |
| 2512 | Armed Dragon LV7 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 15: core_regression.json | 0 |
| 2513 | Armityle the Chaos Phantasm | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 2: p17_2577.json | 0 |
| 2514 | Armityle the Chaos Phantasm - Phantom of Fury | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 1: field_2576_2514.json | 0 |
| 2515 | Black Luster Soldier - Envoy of the Beginning | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 7: ss_banish_cost.json | 0 |
| 2516 | Black Luster Soldier - Envoy of the Evening Twilight | effect | extra | WORKS | WORKS (lane-choose-sacrifice-field-2026-12-09.md) | id: custom_effects_monsters_1.gd | 5: pflag_reader_proof.json | 0 |
| 2518 | Blue-Eyes Shining Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: shining_dragon.json | 0 |
| 2519 | Blue-Eyes Ultimate Dragon, the Boss-Surpassing Servant | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_designation_2519_beud.json | 0 |
| 2523 | Brain Controller | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 8: bc2523.json | 0 |
| 2524 | Breaker the Magical Warrior | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: leg7_green_b.json | 12 |
| 2525 | Calamity of the Sacred Beasts - Hamon, Lord of Striking Thunder | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2526 | Cerulean Sacred Phoenix of Nephthys | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 10: phoenix_2526.json | 0 |
| 2527 | Chaos Emperor Dragon - Envoy of the End | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 3: ss_banish_cost.json | 0 |
| 2528 | Chaos Sorcerer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: ss_banish_cost3.json | 0 |
| 2531 | Cyber Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 12: ask_defer_2532.json | 8 |
| 2532 | Cyber Dragon Core | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: ask_defer_2532.json | 6 |
| 2533 | Cyber Dragon Drei | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: choice_cases.json | 15 |
| 2534 | Cyber Dragon Herz | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: choice_cases.json | 2 |
| 2535 | Cyber Dragon Nachster | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: choice_cases.json | 6 |
| 2536 | Cyber Dragon Vier | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: core_regression.json | 16 |
| 2537 | Cyber Dragon Zwei | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | 2: choice_cases.json | 7 |
| 2538 | Cyber End Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2539 | Cyber End Dragon the Decisive Strike Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | 3: batch_54_v_cyberend.json | 0 |
| 2540 | Cyber Twin Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: multi_atk_n.json | 0 |
| 2541 | D.D. Warrior Lady | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 8: leg7_green_a.json | 2 |
| 2542 | Dark Magician Girl the Dragon Knight | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: hero19_3691.json | 0 |
| 2543 | Dark Magician Girl the Magician's Apprentice | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: ss_2535_2543_hopt.json | 21 |
| 2544 | Dark Magician of Chaos | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: fd_optional_batch1.json | 6 |
| 2545 | Dark Paladin | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: batch_54_t_kots.json | 0 |
| 2546 | Dark Paladin - Wave-Motion | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2550 | Don Zaloog | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd, custom_effects_traps.gd | 6: hero_spec_destiny.json | 4 |
| 2551 | Doom Virus Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: leg7_green_f.json | 0 |
| 2552 | Dragon Master Knight | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2554 | Egyptian Boss Slime | fusion | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_monsters_1.gd | 2: hero3262_brave_neos.json | 0 |
| 2555 | Elemental HERO Avian | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd, custom_effects_traps.gd | 183: ab7.json | 4 |
| 2556 | Elemental HERO Bubbleman | effect | extra | UNMEASURED | UNMEASURED (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 45: batch_54_p_thundergiant.json | 4 |
| 2557 | Elemental HERO Burstinatrix | normal | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd, custom_effects_spells.gd +1 | 59: batch_54_r_yata.json | 9 |
| 2558 | Elemental HERO Clayman | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 28: ab7.json | 1 |
| 2559 | Elemental HERO Flame Wingman | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | 33: ctl_contact_fusion_pile.json | 0 |
| 2560 | Elemental HERO Flame Wingman - Infernal Rage | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | 1: probe_fu_hook.json | 0 |
| 2561 | Elemental HERO Neos | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd | 42: ab7.json | 0 |
| 2562 | Elemental HERO Neos Alius | effect | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | 1: ha_b2.json | 16 |
| 2563 | Elemental HERO Neos Kluger | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | 4: hero8_3290_red.json | 0 |
| 2564 | Elemental HERO Neos Knight | fusion | extra | UNMEASURED | UNMEASURED (lane-heroes12-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 1: neos3295_replace.json | 0 |
| 2565 | Elemental HERO Shining Flare Wingman | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | - | 0 |
| 2566 | Elemental HERO Sparkman | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd | 15: fusion_route_hero_a.json | 14 |
| 2567 | Elemental HERO Tempest | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: poly_hero_measure_a.json | 0 |
| 2568 | Elemental HERO Thunder Giant | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: poly_hero_measure_a.json | 0 |
| 2569 | Elemental HERO Thunder Giant - Voltic Thunder | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_1.gd | 1: batch_54_p_thundergiant.json | 0 |
| 2570 | Elemental HERO Wildheart | effect | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 6: hero_inert8.json | 7 |
| 2572 | Exiled Force | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: hero3278_negate.json | 0 |
| 2573 | Exodia Necross | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 8: hero8_2621_gy.json | 9 |
| 2574 | Exodia, the Legendary Defender | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, extra_card_effects.gd | 1: horus_batch.json | 0 |
| 2575 | Exodius the Ultimate Forbidden Lord | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2578 | Fiend Reflection of the Millennium | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: field_2577_a.json | 1 |
| 2580 | Five-Headed Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: eq3294_damage.json | 0 |
| 2581 | Gandora the Dragon of Destruction | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: core_regression.json | 0 |
| 2582 | Gandora-G the Dragon of Destruction | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: probe_e_chunk2.json | 0 |
| 2583 | Gandora-X the Blackmetal Rampaging Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2584 | Gandora-X the Dragon of Demolition | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2585 | Gigarays Gandora the Dragon of Destruction | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 6: fd_name_lists.json | 0 |
| 2586 | Golem that Guards the Millennium Treasures | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 7: field_2577_a.json | 14 |
| 2587 | Granmarg the Rock Monarch | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_designation_2587_row.json | 12 |
| 2588 | Guardian Slime | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_horus.gd, custom_effects_monsters_1.gd | 3: fd_optional_batch1.json | 0 |
| 2589 | Hamon, Lord of Striking Thunder | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 8: field_2577_c.json | 0 |
| 2590 | Horus the Black Flame Boss | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_designation_static_a.json | 5 |
| 2591 | Horus the Black Flame Dragon LV4 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: zz_designation_static_a.json | 13 |
| 2592 | Horus the Black Flame Dragon LV6 | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 8: probe_2592_baou_immune.json | 9 |
| 2593 | Horus the Black Flame Dragon LV8 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2594 | Inferno of the Sacred Beasts - Uria, Lord of Searing Flames | effect | extra | UNMEASURED | UNMEASURED (lane-choose-sacrifice-field-2026-12-09.md) | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2595 | Infinity of the Sacred Beasts - Raviel, Lord of Phantasms | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: field_2576_ids.json | 0 |
| 2596 | King of the Swamp | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: batch_54_t_kots.json | 0 |
| 2600 | Magical Scientist | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2601 | Maiden of the Millennium Moon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: dtribe_2796.json | 2 |
| 2602 | Malefic Cyber End Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: batch_54_v_cyberend.json | 0 |
| 2603 | Marshmallon | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 8: continuous_spells_5.json | 0 |
| 2609 | Millennium Golem | normal | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 2: fd_optional_batch1_joey.json | 8 |
| 2611 | Millennium Scorpion | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 7 |
| 2612 | Millennium Seeker | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 5: field_2577_a.json | 0 |
| 2613 | Millennium-Eyes Illusionist | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2614 | Millennium-Eyes Restrict | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: mil2633_deck_search.json | 0 |
| 2616 | Mirror Force Dragon | fusion | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 4: hero97_attack_gate.json | 0 |
| 2617 | Mobius the Frost Monarch | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: choice_cases.json | 12 |
| 2618 | Moremarshmallon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: probe_e_chunk2.json | 0 |
| 2620 | Neo Blue-Eyes Ultimate Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: hero19_b.json | 0 |
| 2623 | Proto-Cyber Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 10 |
| 2624 | Raviel, Lord of Phantasms | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 15: field_2577_a.json | 0 |
| 2625 | Raviel, Lord of Phantasms - Shimmering Scraper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: ss_menu_sweep_core_A.json | 0 |
| 2626 | Reactor Slime | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 6: probe_2626_zone_menu.json | 0 |
| 2627 | Red-Eyes Darkness Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: ss_menu_sweep_core_A.json | 15 |
| 2628 | Red-Eyes Darkness Metal Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: rededm_2628.json | 2 |
| 2630 | Sacred Phoenix of Nephthys | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 8: hand_of_nephthys.json | 12 |
| 2632 | Sengenjin | normal | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 3: mil2608_ankh_keeps_2632.json | 0 |
| 2633 | Sengenjin Wakes from a Millennium | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: mil2632_deck_search.json | 0 |
| 2634 | Shield of the Millennium Dynasty | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: native_st_overblock.json | 0 |
| 2635 | Silent Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: ss_menu_sweep_core_A.json | 10 |
| 2636 | Silent Magician LV4 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 7: level_up_silent_magician_joey.json | 10 |
| 2637 | Silent Magician LV8 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 8: level_up_silent_magician_joey.json | 0 |
| 2638 | Silent Magician Zero | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: probe_e_chunk2.json | 10 |
| 2639 | Silent Swordsman | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: silent_swordsman_2639.json | 10 |
| 2640 | Silent Swordsman LV3 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: silent_sw.json | 10 |
| 2641 | Silent Swordsman LV5 | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 5: p1_b27.json | 10 |
| 2642 | Silent Swordsman LV7 | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 6 |
| 2643 | Silent Swordsman Zero | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: trap_six.json | 10 |
| 2648 | Sorcerer of Dark Magic | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 7: choice_cases.json | 0 |
| 2651 | Spirit Reaper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2657 | The Legendary Exodia Incarnate | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: ss_menu_sweep_core_A.json | 0 |
| 2660 | The Unstoppable Exodia Incarnate | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_spells.gd, extra_card_effects.gd | 6: battle_atk_survivors.json | 0 |
| 2661 | The Wicked Avatar | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | 1: zz_wicked_set.json | 0 |
| 2662 | The Wicked Dreadroot | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: zd4.json | 0 |
| 2663 | The Wicked Eraser | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_wicked_set.json | 0 |
| 2664 | The Winged Dragon of Ra, Sun Boss of Darkness | fusion | extra | UNMEASURED | - | id: custom_effects_horus.gd, custom_effects_monsters_1.gd, extra_card_effects.gd | 1: zz_immunity_unregistered.json | 0 |
| 2665 | Thestalos the Firestorm Monarch | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 12 |
| 2667 | Toon Cannon Soldier | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: bdf_toon_five_presence.json | 11 |
| 2668 | Toon Cyber Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: batch_54_v_cyberend.json | 6 |
| 2669 | Toon Dark Magician Girl | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: bdf_toon_five_presence.json | 11 |
| 2670 | Toon Gemini Elf | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: bdf_toon_five_presence.json | 17 |
| 2671 | Toon Goblin Attack Force | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: bdf_toon_five_presence.json | 3 |
| 2672 | Toon Masked Sorcerer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: bdf_toon_five_presence.json | 8 |
| 2674 | True Exodia | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2675 | Tsukuyomi | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_2693_2675.json | 10 |
| 2676 | Tyrant Burst Dragon | fusion | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | 3: leg7_green_a.json | 0 |
| 2677 | Uria, Lord of Searing Flames | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 7: cancel_group23_cost.json | 0 |
| 2678 | Vampire Lord | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 20: choice_cases.json | 7 |
| 2681 | Winged Kuriboh | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: wk6_2683_hookrow.json | 0 |
| 2682 | Winged Kuriboh LV10 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2683 | Winged Kuriboh LV6 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: ss_menu_sweep_core_A.json | 0 |
| 2684 | Winged Kuriboh LV9 | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_monsters_1.gd | 1: lv9.json | 0 |
| 2685 | Winged Kuriboh Sabatiel LV10 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_2685_sabatiel.json | 0 |
| 2686 | X-Head Cannon | normal | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: batch_54_y_xycannon.json | 7 |
| 2687 | XY-Dragon Cannon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: batch_54_y_xycannon.json | 0 |
| 2688 | XYZ-Dragon Cannon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: zz_2688_contact_fusion.json | 0 |
| 2689 | XZ-Tank Cannon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_designation_2689_discard.json | 0 |
| 2690 | Y-Dragon Head | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 10: batch_54_y_xycannon.json | 2 |
| 2691 | YZ-Tank Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_2691_contact_fusion.json | 0 |
| 2692 | Z-Metal Tank | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: soul_crossing.json | 1 |
| 2693 | Zaborg the Thunder Monarch | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_2693_2675.json | 12 |
| 2694 | Black Skull Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: kaiba_fusion_2694.json | 0 |
| 2696 | Beast of Talwar | normal | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | - | 12 |
| 2699 | The Hunter with 7 Weapons | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | - | 0 |
| 2700 | Asura Priest | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 7 |
| 2701 | Great Long Nose | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 2 |
| 2702 | Marauding Captain | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: choice_cases.json | 3 |
| 2703 | Yata-Garasu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: batch_54_r_yata.json | 0 |
| 2705 | Woodland Sprite | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: zz_designation_static_a.json | 1 |
| 2706 | Gradius' Option | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: ss_menu_sweep_core_A.json | 0 |
| 2708 | Opticlops | normal | extra | NO CODE FOUND | - | - | 13: continuous_spells_5.json | 7 |
| 2709 | Skull Knight #2 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: ss_c16_a.json | 0 |
| 2710 | Lesser Fiend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 6 |
| 2711 | Luster Dragon #2 | normal | extra | NO CODE FOUND | - | - | 2: hero97_great_tornado.json | 10 |
| 2712 | Airknight Parshath | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 2 |
| 2713 | Patrician of Darkness | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: hero8_2713_patrician_battle.json | 7 |
| 2714 | Lizard Soldier | normal | extra | NO CODE FOUND | - | - | 2: hero97_dbl_noeffect.json | 10 |
| 2721 | Gray Wing | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 1 |
| 2723 | Spear Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 12 |
| 2728 | Shadow Tamer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 4: flip_2728_shadow_tamer.json | 0 |
| 2730 | Fushi No Tori | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 3 |
| 2731 | Frontier Wiseman | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 4 |
| 2732 | Otohime | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: optional_cancel_group1.json | 0 |
| 2733 | Susa Soldier | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | - | 5 |
| 2735 | Maharaghi | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: batch_54_r_yata.json | 3 |
| 2738 | Ryu-Kishin Clown | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 5: zz_2738_pos.json | 0 |
| 2739 | Twin-Headed Behemoth | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 1 |
| 2740 | Robotic Knight | normal | extra | NO CODE FOUND | - | - | - | 4 |
| 2741 | Ryu Senshi | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2742 | Possessed Dark Soul | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 3 |
| 2744 | Dark Ruler Ha Des | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_1.gd | - | 0 |
| 2746 | Troop Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: net_remote_2746.json | 0 |
| 2749 | Wolf Axwielder | normal | extra | NO CODE FOUND | - | - | - | 3 |
| 2754 | Dragon Manipulator | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 9: hero8_2754_flip.json | 0 |
| 2757 | Fiend Skull Dragon | fusion | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_1.gd | 2: choice_cases.json | 0 |
| 2758 | Spirit Ryu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, extra_card_effects.gd | - | 0 |
| 2761 | Thunder Nyan Nyan | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 12 |
| 2762 | Serpentine Princess | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 3 |
| 2763 | Hino-Kagu-Tsuchi | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: hero97_ashened.json | 0 |
| 2764 | Warrior Dai Grepher | normal | extra | UNMEASURED | - | mentioned only: extra_card_effects.gd | - | 7 |
| 2765 | Throwstone Unit | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: zz_2765_2886.json | 1 |
| 2767 | Yamata Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2768 | Inaba White Rabbit | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2770 | Fiber Jar | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: des_2770_all.json | 0 |
| 2771 | Injection Fairy Lily | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: battle_atk_survivors.json | 0 |
| 2772 | Dark Balter the Terrible | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: choice_cases.json | 0 |
| 2776 | The Illusory Gentleman | normal | extra | NO CODE FOUND | - | - | 1: wanghu_2878.json | 2 |
| 2777 | Twin-Headed Wolf | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 1 |
| 2778 | Winged Minion | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 1: p18_2778.json | 0 |
| 2782 | Cave Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 4 |
| 2783 | The Dragon Dwelling in the Cave | normal | extra | NO CODE FOUND | - | - | - | 1 |
| 2785 | Tyrant Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2790 | Lava Golem | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 3: ss_menu_sweep_core_A.json | 0 |
| 2794 | Des Lacooda | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2795 | Servant of Catabolism | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | - | 0 |
| 2800 | Dice Jar | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: flip_nofixture.json | 0 |
| 2801 | Shapesnatch | normal | extra | NO CODE FOUND | - | - | - | 3 |
| 2803 | Newdoria | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2805 | Jowls of Dark Demise | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: p20_flip_d.json | 0 |
| 2811 | 8-Claws Scorpion | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2812 | Swarm of Scarabs | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_2812_pickid.json | 0 |
| 2813 | Sasuke Samurai | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2814 | Royal Keeper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 3 |
| 2815 | Molten Behemoth | normal | extra | NO CODE FOUND | - | - | 2: hero97_fountain.json | 0 |
| 2816 | Maiden of the Aqua | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | - | 0 |
| 2817 | Byser Shock | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2818 | An Owl of Luck | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: p20_2818.json | 0 |
| 2819 | A Cat of Ill Omen | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_cat_of_ill_omen_2819.json | 0 |
| 2820 | Gravekeeper's Spy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 20: cancel_group23_cost.json | 5 |
| 2821 | Master Kyonshee | normal | extra | NO CODE FOUND | - | - | - | 13 |
| 2822 | Gravekeeper's Assailant | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: cancel_group23_cost.json | 5 |
| 2823 | Gravekeeper's Watcher | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: p20_flip_2820.json | 5 |
| 2825 | Souleater | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 2826 | Gravekeeper's Guard | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: p20_flip_b.json | 5 |
| 2833 | Fushioh Richie | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: ss_menu_sweep_core_A.json | 0 |
| 2835 | Guardian Sphinx | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2836 | Dark Scorpion Burglars | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2839 | Swarm of Locusts | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: zz_designation_2839_row.json | 0 |
| 2840 | Arsenal Bug | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 4 |
| 2841 | Wandering Mummy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2842 | Poison Mummy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 22: coin_call_2774.json | 0 |
| 2843 | Timeater | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2844 | Birdface | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2847 | Charm of Shabti | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2848 | Gravekeeper's Curse | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero97_dbl_repeat.json | 5 |
| 2849 | A Man with Wdjat | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2850 | Yomi Ship | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2851 | Kabazauls | normal | extra | NO CODE FOUND | - | - | - | 7 |
| 2854 | Nightmare Horse | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2855 | Gravekeeper's Chief | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 4 |
| 2857 | Gravekeeper's Spear Soldier | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 3 |
| 2861 | Mucus Yolk | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 0 |
| 2864 | Cobraman Sakuzy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: cobraman_2864.json | 0 |
| 2865 | Moisture Creature | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2866 | Helpoemer | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 4 |
| 2870 | Pyramid Turtle | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 7: bdf_2870.json | 0 |
| 2874 | Giant Axe Mummy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2876 | Gora Turtle | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 9 |
| 2877 | Kryuel | effect | extra | FIXED | FIXED (lane-coin2877-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: hero8_2726_stage3.json | 0 |
| 2878 | King Tiger Wanghu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: wanghu_2878.json | 7 |
| 2881 | Reaper on the Nightmare | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: p1_b27.json | 0 |
| 2882 | Cobra Jar | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: ss_c16_e.json | 0 |
| 2883 | Winged Sage Falcos | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: bdf_2883_falcos_deck.json | 6 |
| 2884 | Great Dezard | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: ss_tribute_field_effects.json | 1 |
| 2885 | Dark Dust Spirit | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: batch_54_q_darkdust.json | 15 |
| 2886 | Dark Jeroid | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: zz_2765_2886.json | 0 |
| 2888 | Inpachi | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 2889 | Mystical Knight of Jackal | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: bdf_2883_falcos_deck.json | 0 |
| 2890 | Gravekeeper's Vassal | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: cancel_pile_gates.json | 5 |
| 2891 | Gravekeeper's Cannonholder | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: cancel_group23_cost.json | 6 |
| 2894 | Dark Scorpion - Cliff the Trap Remover | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 1: optional_cancel_group1.json | 2 |
| 2895 | Armor Exe | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 8 |
| 2898 | Magical Plant Mandragola | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2899 | Magical Marionette | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: cancel_group23_cost.json | 2 |
| 2900 | Dark Cat with White Tail | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: des_2900_all.json | 0 |
| 2903 | Apprentice Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: kitab.json | 0 |
| 2905 | Decayed Commander | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2906 | Great Phantom Thief | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2907 | Amazoness Tiger | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | 27: coin_call_2774.json | 11 |
| 2908 | Neko Mane King | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2909 | Luster Dragon | normal | extra | NO CODE FOUND | - | - | - | 11 |
| 2910 | Dark Blade | normal | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd | - | 7 |
| 2911 | Union Rider | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: zz_designation_2911_union.json | 0 |
| 2912 | Great Angus | normal | extra | NO CODE FOUND | - | - | - | 4 |
| 2913 | People Running About | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 1: v1.json | 0 |
| 2914 | Des Dendle | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: core_regression.json | 0 |
| 2915 | Second Goblin | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2922 | Ultimate Obedient Fiend | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | - | 0 |
| 2923 | Magical Merchant | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: p20_flip_2923b.json | 0 |
| 2925 | Tribe-Infecting Virus | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2931 | Pixie Knight | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2933 | Old Vindictive Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 7: p20_flip.json | 0 |
| 2935 | Roulette Barrel | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_designation_2935_dice.json | 0 |
| 2936 | Skilled White Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: ss_tribute_field_effects.json | 5 |
| 2937 | Vampiric Orchis | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: core_regression.json | 1 |
| 2938 | Helping Robo for Combat | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2939 | Pitch-Dark Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 2940 | Amazoness Paladin | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2941 | Zombie Tiger | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 9: choice_cases.json | 2 |
| 2942 | D.D. Crazy Beast | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 3 |
| 2943 | Aitsu | normal | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd | - | 0 |
| 2945 | Amazoness Fighter | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 3: trap_six.json | 1 |
| 2946 | Oppressed People | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 1: v1.json | 0 |
| 2947 | Burning Beast | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2959 | Koitsu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2960 | Des Koala | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: p20_flip_b.json | 8 |
| 2962 | Royal Magical Library | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2965 | Chaos Command Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 6 |
| 2966 | Paladin of White Dragon | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 9: probe_ritual_tmp.json | 0 |
| 2967 | Dimension Jar | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2968 | Amazoness Blowpiper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 2 |
| 2969 | Giant Orc | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 15 |
| 2970 | Skilled Dark Magician | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: ss_tribute_field_effects.json | 8 |
| 2973 | Sonic Duck | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 2974 | Kiryu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2975 | Freezing Beast | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2976 | United Resistance | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 1: v1.json | 0 |
| 2981 | Amazoness Swords Woman | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 2: p1_b27.json | 0 |
| 2983 | Cat's Ear Tribe | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: battle_atk_survivors.json | 0 |
| 2986 | Goblin of Greed | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 0 |
| 2987 | Reflect Bounder | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2989 | Metallizing Parasite - Lunatite | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2990 | Infernalqueen Archfiend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: archfiend.json | 0 |
| 2991 | Maju Garzett | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 0 |
| 2992 | Shadowknight Archfiend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: archfiend.json | 0 |
| 2993 | Guardian Kay'est | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_monsters_1.gd +1 | 2: guardians.json | 0 |
| 2994 | Gyaku-Gire Panda | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2995 | Guardian Ceal | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_designation_static_a.json | 0 |
| 2996 | Outstanding Dog Marron | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2997 | Sasuke Samurai #2 | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 2998 | Nin-Ken Dog | normal | extra | NO CODE FOUND | - | - | - | 4 |
| 2999 | Ojama Green | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd | 14: ojama.json | 0 |
| 3000 | Dark Flare Knight | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3001 | Agido | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3002 | Zolga | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3019 | Thousand Needles | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3020 | Fear from the Dark | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3021 | Blindly Loyal Goblin | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 4 |
| 3022 | Darkbishop Archfiend | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 2: archfiend.json | 0 |
| 3023 | Terrorking Archfiend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 2: archfiend.json | 0 |
| 3025 | Cyber Raider | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 6 |
| 3026 | Guardian Tryce | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3027 | Mefist the Infernal General | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 4 |
| 3028 | Guardian Grarl | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: guardians.json | 0 |
| 3029 | Acrobat Monkey | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 3030 | Great Maju Garzett | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 0 |
| 3031 | Battle Footballer | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 3032 | Dark Scorpion - Gorg the Strong | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 1: p1_b27.json | 6 |
| 3033 | Gagagigo | normal | extra | NO CODE FOUND | - | - | 2: battle_atk_3202_inferno.json | 0 |
| 3034 | Mirage Knight | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, extra_card_effects.gd | 5: battle_atk_survivors.json | 0 |
| 3035 | Archfiend Soldier | normal | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 3: group_c_3078_pandemonium.json | 4 |
| 3036 | Different Dimension Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_engine_gap_src_cid.json | 0 |
| 3038 | Kaiser Glider | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: zz_3038_2738.json | 3 |
| 3039 | Kelbek | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: kb3039.json | 0 |
| 3046 | Legendary Flame Lord | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: ss_3046_3071.json | 0 |
| 3048 | Skull Archfiend of Lightning | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: archfiend.json | 0 |
| 3049 | Dark Scorpion - Chick the Yellow | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 5: chick.json | 2 |
| 3056 | Despair from the Dark | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: event_hooks.json | 0 |
| 3057 | Desrook Archfiend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: archfiend.json | 8 |
| 3058 | Vilepawn Archfiend | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | 4: archfiend.json | 0 |
| 3059 | Iron Blacksmith Kotetsu | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 14: flip_3059.json | 0 |
| 3060 | Guardian Baou | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3061 | Dark Scorpion - Meanae the Thorn | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 4: menae.json | 2 |
| 3062 | Guardian Elma | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 3063 | Pandemonium Watchbear | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: watchbear.json | 1 |
| 3064 | Keldo | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3065 | Des Feral Imp | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 14: flip_3065_own_gy.json | 0 |
| 3066 | Mudora | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3069 | Arsenal Summoner | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3070 | Berserk Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 4: ss_menu_sweep_core_A.json | 0 |
| 3071 | Shinato, King of a Higher Plane | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: ss_3046_3071.json | 0 |
| 3072 | D.D. Trainer | normal | extra | NO CODE FOUND | - | - | - | 1 |
| 3074 | Little-Winguard | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: ss_2535_2543_hopt.json | 2 |
| 3084 | Dark Master - Zorc | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: ss_menu_sweep_core_A.json | 0 |
| 3085 | Fenrir | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: ss_banish_cost3.json | 2 |
| 3086 | Chaos Necromancer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3087 | Hyper Hammerhead | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3088 | Don Turtle | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: heat3615.json | 7 |
| 3089 | Stealth Bird | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_stealth_bird_3089.json | 0 |
| 3090 | D.D. Scout Plane | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_dd_scout_plane.json | 1 |
| 3092 | Molten Zombie | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero3092_src_gy.json | 0 |
| 3093 | Spirit of the Pot of Greed | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3094 | Blazing Inpachi | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 3097 | Granadora | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 3098 | Crimson Ninja | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: onfield_side.json | 0 |
| 3099 | Soul Tiger | normal | extra | NO CODE FOUND | - | - | - | 0 |
| 3100 | Freed the Brave Wanderer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero_removal_1.json | 0 |
| 3101 | Neo Bug | normal | extra | NO CODE FOUND | - | - | - | 4 |
| 3109 | Getsu Fuhma | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: p9_3109.json | 0 |
| 3113 | Mataza the Zapper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 1 |
| 3115 | Pinch Hopper | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3116 | Sacred Crane | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero97_ss_hook.json | 0 |
| 3121 | Gren Maju Da Eiza | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3122 | Levia-Dragon - Daedalus | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: eh3202_expiry.json | 0 |
| 3123 | Insect Princess | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3124 | Black Tyranno | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3125 | Berserk Gorilla | effect | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_monsters_2.gd | - | 0 |
| 3126 | Balloon Lizard | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3127 | Lord Poison | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | - | 0 |
| 3128 | Chopman the Desperate Outlaw | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: chop3128.json | 4 |
| 3129 | Black Luster Soldier | ritual | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: bls_collision.json | 0 |
| 3133 | Red-Eyes Alternative Black Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: choice_cases.json | 5 |
| 3136 | Black Dragon's Chick | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 34: ar_3041_auto.json | 0 |
| 3138 | The Black Stone of Legend | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: drift_3138_3142_engine.json | 0 |
| 3139 | Red-Eyes Black Meteor Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: fd_optional_batch1.json | 7 |
| 3140 | Black Metal Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: joey_regression.json | 0 |
| 3141 | Red-Eyes Baby Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 8: choice_cases.json | 12 |
| 3142 | Red-Eyes Wyvern | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: choice_cases.json | 13 |
| 3145 | Elemental HERO Steam Healer | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: poly_hero_measure_a.json | 0 |
| 3146 | Elemental HERO Mudballman | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_2.gd | 6: poly_hero_measure_a.json | 0 |
| 3147 | Elemental HERO Mariner | fusion | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: choice_cases.json | 0 |
| 3148 | Elemental HERO Phoenix Enforcer | fusion | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 6: fusion_route_hero_b.json | 0 |
| 3149 | Elemental HERO Bladedge | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 6: ha3.json | 3 |
| 3150 | Elemental HERO Wildedge | fusion | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: ha3.json | 0 |
| 3151 | Elemental HERO Plasma Vice | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: zz_3151_2542.json | 0 |
| 3152 | Elemental HERO Heat | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: hero_dark.json | 5 |
| 3153 | Elemental HERO Lady Heat | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 3: probe_ep_busy_dialog.json | 2 |
| 3154 | Elemental HERO Woodsman | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: probe_pairs_red.json | 3 |
| 3157 | Elemental HERO Knospe | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 3: ha3.json | 0 |
| 3158 | Elemental HERO Ocean | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: probe_pairs_red.json | 3 |
| 3159 | Elemental HERO Stratos | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: probe_3174_fixed.json | 9 |
| 3166 | Elemental HERO Captain Gold | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: drift_3138_3142_engine.json | 11 |
| 3174 | Elemental HERO Blazeman | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: probe_3174_diag.json | 6 |
| 3175 | Elemental HERO Necroshade | effect | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_2.gd | 6: fusion_route_hero_a.json | 2 |
| 3177 | Ojama Yellow | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd | 22: ojama.json | 0 |
| 3178 | Ojama Black | normal | extra | UNMEASURED | - | id: custom_effects_spells.gd | 15: ojama.json | 0 |
| 3179 | Ojama King | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: ojama.json | 0 |
| 3180 | Ojama Knight | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 7: ojama.json | 0 |
| 3182 | Elemental HERO Sunrise | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero3182_cont_pair.json | 0 |
| 3183 | Wake Up Your Elemental HERO | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | - | 0 |
| 3184 | Elemental HERO Darkbright | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: probe_3184_pierce_stats.json | 0 |
| 3187 | Elemental HERO Shadow Mist | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero_3187_shadowmist.json | 3 |
| 3188 | Elemental HERO Rampart Blaster | fusion | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd, extra_card_effects.gd | 3: poly_hero_measure_b.json | 0 |
| 3200 | Elemental HERO Escuridao | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: fusion_route_hero_a.json | 0 |
| 3201 | Elemental HERO Voltic | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: swap_vl.json | 0 |
| 3202 | Elemental HERO Inferno | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: battle_atk_3202_inferno.json | 0 |
| 3203 | Elemental HERO Terra Firma | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 5: hero19_b.json | 0 |
| 3204 | Elemental HERO The Shining | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: fusion_route_hero_b.json | 0 |
| 3205 | Elemental HERO Wild Wingman | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 3: hero_ign.json | 0 |
| 3206 | Elemental HERO Neo Bubbleman | effect | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 4: hero19_c.json | 0 |
| 3209 | Destiny HERO - Dreadnought Servant | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero19_3209.json | 3 |
| 3210 | Elemental HERO Glow Neos | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 6: hero19_a.json | 0 |
| 3211 | Elemental HERO Magma Neos | fusion | extra | FIXED | FIXED (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 3: ctl_contact_fusion_pile.json | 0 |
| 3212 | Elemental HERO Spirit of Neos | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero19_b.json | 0 |
| 3213 | Elemental HERO Nova Master | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: hero19_b.json | 0 |
| 3214 | Elemental HERO Prisma | effect | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: hero19_b.json | 5 |
| 3215 | Elemental HERO Grandmerge | fusion | extra | UNMEASURED | UNMEASURED (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: hero19_b.json | 0 |
| 3216 | Elemental HERO Shining Phoenix Enforcer | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd | 4: fusion_route_hero_b.json | 0 |
| 3220 | Elemental HERO Shining Neos Wingman | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd | 2: probe_airneos.json | 0 |
| 3221 | Elemental HERO Storm Neos | fusion | extra | FIXED | FIXED (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: ctl_contact_fusion_pile.json | 0 |
| 3222 | Elemental HERO Aqua Neos | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: hero19_a.json | 0 |
| 3223 | Elemental HERO Dark Neos | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: hero19_a.json | 0 |
| 3224 | Elemental HERO Grand Neos | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: hero19_a.json | 0 |
| 3225 | Elemental HERO Chaos Neos | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero19_a.json | 0 |
| 3226 | Elemental HERO Flare Neos | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: ha_b2.json | 0 |
| 3227 | Elemental HERO Honest Neos | effect | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: hero19_b.json | 0 |
| 3228 | Elemental HERO Marine Neos | fusion | extra | WORKS | WORKS (lane-hero3545-2026-12-09.md) | id: custom_effects_monsters_2.gd | 4: hero19_a.json | 0 |
| 3229 | Heroic Challenger - Assault Halberd | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero19_3229.json | 0 |
| 3230 | Yubel | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 11: busy_3230_defer.json | 0 |
| 3231 | Yubel - Terror Incarnate | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: yubel_3231_battle.json | 0 |
| 3232 | Spirit of Yubel | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: yubel_3232_attack.json | 0 |
| 3233 | Yubel - The Loving Defender Forever | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: yubel_3233_battle.json | 0 |
| 3234 | Yubel - The Ultimate Nightmare | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: yubel_battle.json | 0 |
| 3235 | Elemental HERO Necroid Shaman | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: probe_clause_3235.json | 0 |
| 3239 | Heroic Challenger - Morning Star | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero19_3239.json | 1 |
| 3240 | Neo-Spacian Glow Moss | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 2: hero19_a.json | 0 |
| 3241 | Neo-Spacian Aqua Dolphin | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 6: ctl_contact_fusion_pile.json | 0 |
| 3242 | Neo-Spacian Air Hummingbird | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 6: ctl_contact_fusion_pile.json | 0 |
| 3243 | Neo-Spacian Dark Panther | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 1: hero19_a.json | 0 |
| 3244 | Neo-Spacian Grand Mole | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 5: ctl_contact_fusion_pile.json | 0 |
| 3245 | Neo-Spacian Flare Scarab | effect | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 3: ctl_contact_fusion_pile.json | 0 |
| 3246 | Neo-Spacian Marine Dolphin | fusion | extra | UNMEASURED | - | mentioned only: custom_effects_monsters_2.gd, extra_card_effects.gd | 1: hero19_a.json | 0 |
| 3247 | Hand of Nephthys | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd | 2: hand_of_nephthys.json | 0 |
| 3249 | Masked HERO Dusk Crow | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero19_3249.json | 1 |
| 3250 | Elemental HERO Great Tornado | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_great_tornado.json | 0 |
| 3251 | Elemental HERO Clay Guardian | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero3251_route.json | 0 |
| 3252 | Ojama Blue | effect | extra | UNMEASURED | - | name only: custom_ojama.gd | - | 0 |
| 3253 | Ojama Red | effect | extra | UNMEASURED | - | name only: custom_ojama.gd | - | 0 |
| 3256 | Masked HERO Furnace | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: hero19_3249.json | 16 |
| 3257 | Vision HERO Gravito | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero19_3257.json | 0 |
| 3258 | Destiny HERO - Dangerous | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero19_3258.json | 0 |
| 3259 | Subterror Behemoth Phospheroglacier | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero19_3259.json | 0 |
| 3260 | Elemental HERO Absolute Zero | fusion | extra | WORKS | WORKS (lane-hero-cells-13-24-2026-12-09.md) | id: custom_effects_monsters_2.gd | - | 0 |
| 3261 | Elemental HERO Air Neos | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 2: hero_cont.json | 0 |
| 3262 | Elemental HERO Brave Neos | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero3262_brave_neos.json | 0 |
| 3263 | Elemental HERO Core | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | - | 0 |
| 3264 | Elemental HERO Cosmo Neos | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: probe_airneos.json | 0 |
| 3265 | Elemental HERO Divine Neos | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: hero_ign.json | 0 |
| 3266 | Elemental HERO Electrum | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 3: hero_cont.json | 0 |
| 3267 | Elemental HERO Gaia | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero3267_gaia.json | 0 |
| 3268 | Elemental HERO Nebula Neos | fusion | extra | WORKS | WORKS (lane-hero2534-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: probe_airneos.json | 0 |
| 3269 | Elemental HERO Flash | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero_3269_flash.json | 6 |
| 3270 | Elemental HERO Ice Edge | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero_3270_iceedge.json | 0 |
| 3271 | Elemental HERO Liquid Soldier | effect | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_2.gd | 5: hero3_ss2_3273_3271.json | 4 |
| 3272 | Elemental HERO Poison Rose | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 4: pr3272.json | 3 |
| 3273 | Elemental HERO Solid Soldier | effect | extra | WORKS | WORKS (lane-heroes12-2026-12-09.md) | id: custom_effects_monsters_2.gd | 6: hero3_ss2_3273_3271.json | 1 |
| 3278 | Contrast HERO Chaos | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero3278_contrast.json | 0 |
| 3280 | Favorite HERO Flame Wingman | fusion | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: nocode_fusion.json | 0 |
| 3281 | Favorite HERO Shining Flare Wingman | fusion | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd | 1: nocode_fusion.json | 0 |
| 3293 | Neo Space Connector | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero3_ss.json | 0 |
| 3296 | Neos Wiseman | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero_inert8.json | 0 |
| 3310 | Rainbow Neos | fusion | extra | UNMEASURED | UNMEASURED (lane-deadcards-2026-12-09.md) | - | 1: nocode_fusion.json | 0 |
| 3315 | Wroughtweiler | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: probe_hero_ids.json | 0 |
| 3401 | Imsety, Glory of Horus | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | 3: horus_batch.json | 0 |
| 3402 | Hapi, Guidance of Horus | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | 6: horus_batch.json | 0 |
| 3403 | Duamutef, Blessing of Horus | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | 1: horus_batch.json | 0 |
| 3404 | Qebehsenuef, Protection of Horus | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | 1: horus_batch.json | 0 |
| 3406 | Ra's Disciple | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | 8: hero97_lock_probe.json | 3 |
| 3408 | Heart of the Blue-Eyes | effect | extra | UNMEASURED | - | id: custom_effects_horus.gd | - | 0 |
| 3500 | Legendary Knight Timaeus | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 12: leg7_green_c.json | 0 |
| 3501 | Legendary Knight Critias | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 12: leg7_green_c.json | 0 |
| 3502 | Legendary Knight Hermos | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 17: leg7_green_c.json | 0 |
| 3503 | Timaeus the Legendary Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: leg_all.json | 14 |
| 3504 | Critias the Trap Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: leg_all.json | 0 |
| 3505 | Hermos the Support Dragon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: leg_all.json | 0 |
| 3507 | Time Magic Hammer | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: leg7_green_b.json | 0 |
| 3508 | Rocket Hermos Cannon | fusion | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 4: leg7_green_b.json | 0 |
| 3509 | Red-Eyes Black Dragon Sword | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: leg7_green_a.json | 0 |
| 3510 | Goddess Bow | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: leg7_green_b.json | 0 |
| 3511 | Destruction Dragon | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: leg7_green_d.json | 0 |
| 3512 | Timaeus the Knight of Destiny | fusion | extra | UNMEASURED | - | id: custom_duel_ops.gd, custom_effects_monsters_2.gd | 7: leg7_green_c.json | 0 |
| 3612 | Vision HERO Vyon | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero19_vyon.json | 0 |
| 3613 | Destiny HERO - Drilldark | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: hero3687_a.json | 3 |
| 3614 | Hero Kid | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_hero_kid.json | 0 |
| 3617 | Evil HERO Toxic Bubble | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_toxic_bubble.json | 4 |
| 3618 | Evil HERO Vicious Claws | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero97_ashened.json | 0 |
| 3622 | Destiny HERO - Malicious | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 13: hero19_3258.json | 2 |
| 3625 | Masked HERO Dian | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_dian.json | 0 |
| 3626 | Destiny HERO - Captain Tenacious | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_captain_tenacious.json | 3 |
| 3627 | Destiny HERO - Departed | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_departed.json | 3 |
| 3628 | Destiny HERO - Disk Commander | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero3628_clause1.json | 2 |
| 3633 | Destiny HERO - Fear Monger | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_fear_monger.json | 3 |
| 3638 | Heroic Challenger - Double Lance | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 10: hero8_3185_gy_not_activatable.json | 0 |
| 3641 | Destiny HERO - Celestial | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero3641_celestial.json | 1 |
| 3643 | Destiny HERO - Dunker | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero3687_a.json | 3 |
| 3646 | Evil HERO Sinister Necrom | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_sinister_necrom.json | 4 |
| 3647 | Heroic Challenger - Swordshield | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_swordshield.json | 0 |
| 3653 | Evil HERO Inferno Wing | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: fusion_route_hero_a.json | 0 |
| 3654 | Evil HERO Malicious Edge | effect | extra | UNMEASURED | - | id: custom_card_effects.gd | 9: hero97_sinister_necrom.json | 3 |
| 3657 | Heroic Challenger - Spartan | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 3: hero97_thousand_blades.json | 2 |
| 3660 | Masked HERO Goka | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero_stats_battle_equip.json | 0 |
| 3662 | Vision HERO Adoration | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero_stats_battle_equip.json | 0 |
| 3666 | Evil HERO Lightning Golem | fusion | extra | UNMEASURED | - | id: custom_effects_hero_removal.gd, custom_effects_monsters_2.gd | 5: fusion_route_hero_a.json | 0 |
| 3670 | Heroic Challenger - Night Watchman | effect | extra | UNMEASURED | - | id: custom_effects_hero_removal.gd | 1: hero_removal_2.json | 3 |
| 3683 | Destiny HERO - Plasma | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: aa_reporter_kind_arm.json | 1 |
| 3685 | Masked HERO Divine Wind | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 6: erda_disc_cell.json | 0 |
| 3686 | Masked HERO Vapor | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 4: hero_prot.json | 0 |
| 3687 | Destiny HERO - Dreadnought Master | fusion | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 8: aa_reporter_kind_arm.json | 0 |
| 3688 | Destiny HERO - Dusktopia | fusion | extra | UNMEASURED | - | mentioned only: custom_duel_ops.gd, extra_card_effects.gd | - | 0 |
| 3689 | Destiny HERO - Defender | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero19_3689.json | 0 |
| 3694 | Destiny HERO - Dread Servant | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: dread_st_side.json | 2 |
| 3695 | Evil HERO Dead-End Prison | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_dead_end_prison.json | 3 |
| 3696 | Evil HERO Infernal Prodigy | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_infernal_gainer.json | 4 |
| 3701 | Disguise, the Copycat Hero | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_copycat.json | 0 |
| 3703 | Heroic Challenger - Knuckle Sword | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: hero97_knuckle_ai_branch.json | 3 |
| 3704 | Destiny HERO - Double Dude | effect | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd | 2: hero97_double_dude.json | 2 |
| 3705 | Evil HERO Infernal Gainer | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_infernal_gainer.json | 3 |
| 3706 | Hero of the Ashened City | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_ashened.json | 0 |
| 3707 | Masked HERO Fountain | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_drawhand.json | 1 |
| 3708 | Heroic Challenger - Thousand Blades | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 1: hero97_thousand_blades.json | 3 |
| 3709 | Destiny HERO - Drawhand | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 2: hero97_bol_battle2.json | 1 |
| 3903 | Valkyrie Sechste | effect | extra | WORKS | WORKS (lane-valkyrie-2026-12-09.md) | - | 2: brunhilde_cells.json | 0 |
| 3904 | Valkyrie Sigrun | effect | extra | WORKS | WORKS (lane-valkyrie-2026-12-09.md) | - | 1: brunhilde_cells.json | 11 |
| 3905 | Valkyrie Erste | effect | extra | WORKS | WORKS (lane-valkyrie-2026-12-09.md) | - | - | 2 |
| 3906 | Valkyrie Brunhilde | effect | extra | WORKS | WORKS (lane-valkyrie-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd | 3: bifrost_cells.json | 0 |
| 3907 | Valkyrie Zweite | effect | extra | WORKS | WORKS (lane-valkyrie-2026-12-09.md) | id: custom_effects_monsters_2.gd | 1: zweite_cells.json | 2 |
| 3908 | Valkyrie Erda | effect | extra | NO HANDLER | NO HANDLER (lane-valkyrie-2026-12-09.md) | - | 5: erda_disc_cell.json | 2 |
| 3916 | Destiny HERO - Dreadmaster | effect | extra | UNMEASURED | - | id: custom_effects_monsters_2.gd | 5: aa_reporter_kind_arm.json | 0 |

### Spells (404)

| id | card | subtype | src | status | lane verdict (doc) | code | cells | ladder decks |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 300 | Legendary Sword | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | mentioned only: custom_card_effects.gd, custom_duel_ops.gd +20 | - | 0 |
| 301 | Sword of Dark Destruction | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | mentioned only: duel_port_o.gd, joey_port_zd.gd | - | 0 |
| 302 | Dark Energy | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 303 | Axe of Despair | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 2: core_regression.json | 0 |
| 304 | Laser Cannon Armor | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 305 | Insect Armor with Laser Cannon | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 306 | Elf's Light | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 1: audit_half_a.json | 0 |
| 307 | Beast Fangs | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 308 | Steel Shell | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 2: audit_half_a.json | 0 |
| 309 | Vile Germs | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 1: chop3128.json | 0 |
| 310 | Black Pendant | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 4: ar_3041_auto.json | 0 |
| 311 | Silver Bow and Arrow | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 312 | Horn of Light | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 313 | Horn of the Unicorn | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 314 | Dragon Treasure | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 315 | Electro-Whip | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 316 | Cyber Shield | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 6 |
| 317 | Elegant Egotist | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 1: chop3128.json | 0 |
| 318 | Mystical Moon | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 319 | Stop Defense | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 320 | Malevolent Nuzzler | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 321 | Violet Crystal | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 322 | Book of Secret Arts | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 2: kitab_menu_core.json | 0 |
| 323 | Invigoration | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 324 | Machine Conversion Factory | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 325 | Raise Body Heat | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 3 |
| 326 | Follow Wind | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 327 | Power of Kaishin | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 1: audit_half_a.json | 0 |
| 329 | Forest | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 330 | Wasteland | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 331 | Mountain | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 332 | Sogen | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 333 | Umi | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd | - | 0 |
| 334 | Yami | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 335 | Dark Hole | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 22: brunhilde_cells.json | 46 |
| 336 | Raigeki | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 10: cancel_pile_gates.json | 0 |
| 337 | Mooyan Curry | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 338 | Red Medicine | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 339 | Goblin's Secret Remedy | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 340 | Soul of the Pure | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 341 | Dian Keto the Cure Master | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 342 | Sparks | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 343 | Hinotama | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 344 | Final Flame | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 346 | Tremendous Fire | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 347 | Swords of Revealing Light | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 2: flip_blanks.json | 0 |
| 349 | Dark-Piercing Light | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 651 | Magical Labyrinth | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 652 | Warrior Elimination | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 653 | Salamandra | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 655 | Eternal Rest | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 656 | Megamorph | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 659 | Stain Storm | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 661 | Eradicating Aerosol | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 662 | Breath of Light | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 663 | Eternal Draught | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 667 | Bright Castle | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 669 | Black Luster Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 5: alias_ritual_deck_search.json | 0 |
| 670 | Zera Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 2: alias_ritual_deck_search.json | 0 |
| 671 | Harpie's Feather Duster | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 1: zz_immunity_st_zone_gate.json | 0 |
| 672 | War-Lion Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 2: alias_ritual_deck_search.json | 0 |
| 673 | Beastly Mirror Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 3: alias_ritual_deck_search.json | 0 |
| 675 | Commencement Dance | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 676 | Hamburger Recipe | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 678 | Novox's Prayer | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 691 | Turtle Oath | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 693 | Resurrection of Chakra | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 695 | Javelin Beetle Pact | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 696 | Garma Sword Oath | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 698 | Revival of Dokurorider | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 699 | Fortress Whale's Oath | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 720 | Dark Magic Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 4: ritual_dark_magic_720.json | 0 |
| 954 | Toon World | continuous | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_monsters_1.gd | 3: bdf_toon_five_presence.json | 7 |
| 958 | Black Illusion Ritual | ritual | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 3: alias_ritual_deck_search.json | 0 |
| 962 | 7 Completed | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 966 | The Flute of Summoning Dragon | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: joey_flute.gd | 2: joey_flute4.json | 0 |
| 967 | Shield & Sword | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 968 | Graceful Charity | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: custom_card_effects.gd | - | 96 |
| 970 | Mesmeric Control | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1001 | Fissure | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1003 | Polymerization | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_monsters_2.gd | 65: aa_reporter_kind_arm.json | 0 |
| 1004 | Remove Trap | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1006 | Blue Medicine | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1007 | Raimei | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1008 | Monster Reborn | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd, custom_effects_traps.gd | 25: dtribe_2796.json | 0 |
| 1009 | De-Spell | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1010 | Pot of Greed | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | name only: custom_effects_monsters_2.gd | 3: hero_rule2.json | 96 |
| 1011 | Gravedigger Ghoul | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1012 | Burning Spear | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 1: audit_half_a.json | 0 |
| 1013 | Gust Fan | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | 1: audit_half_a.json | 0 |
| 1014 | The Inexperienced Spy | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1018 | Ancient Telescope | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1023 | Tribute to The Doomed | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1024 | Soul Release | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1025 | The Cheerful Coffin | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: custom_card_effects.gd | - | 0 |
| 1027 | Change of Heart | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 8: god_phoenix_unaffected.json | 96 |
| 1036 | Last Day of Witch | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1037 | Exile of the Wicked | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 1: zz_monster_reincarnation.json | 0 |
| 1039 | Restructer Revolution | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1040 | Fusion Sage | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1042 | Sword of Deep-Seated | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1043 | Block Attack | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1046 | Germ Infection | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1047 | Paralyzing Potion | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1054 | Last Will | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1058 | Ring of Magnetism | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 38 |
| 1059 | Share the Pain | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 8: leg_all.json | 6 |
| 1060 | Stim-Pack | equip | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1061 | Heavy Storm | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 1: zz_immunity_st_zone_gate.json | 0 |
| 1063 | Gravekeeper's Servant | continuous | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 5 |
| 1064 | Curse of Fiend | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1065 | Upstart Goblin | normal | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1066 | Toll | continuous | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1067 | Final Destiny | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1068 | Snatch Steal | equip | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd | - | 0 |
| 1069 | Chorus of Sanctuary | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1070 | Confiscation | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1071 | Delinquent Duo | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 7: leg_all.json | 0 |
| 1072 | Darkness Approaches | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1074 | Tailor of the Fickle | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 1: qp_draw_window.json | 0 |
| 1075 | Rush Recklessly | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 1: qp_draw_window.json | 0 |
| 1076 | The Reliable Guardian | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd | 1: qp_draw_window.json | 0 |
| 1077 | The Forceful Sentry | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1078 | Chain Energy | continuous | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1079 | Mystical Space Typhoon | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | 2: qp_draw_window.json | 0 |
| 1080 | Giant Trunade | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1081 | Painful Choice | normal | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md) | - | 7: leg_all.json | 0 |
| 1125 | Gaia Power | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1126 | Umiiruka | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd | - | 0 |
| 1127 | Molten Destruction | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1128 | Rising Air Current | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1129 | Luminous Spark | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1130 | Mystic Plasma Zone | field | base | WORKS | WORKS (lane-spells-1-2026-12-09.md) | - | - | 0 |
| 1131 | Messenger of Peace | continuous | base | UNMEASURED | UNMEASURED (lane-spells-1-2026-12-09.md); UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1157 | Nobleman of Crossout | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1158 | Nobleman of Extermination | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 42 |
| 1159 | The Shallow Grave | normal | base | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1160 | Premature Burial | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | 1: necrovalley_c3_pb.json | 0 |
| 1161 | Inspection | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1162 | Prohibition | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1179 | Sebek's Blessing | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 1: qp_draw_window.json | 0 |
| 1181 | Riryoku | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 1: zz_lv6_riryoku.json | 0 |
| 1182 | Sword of Dragon's Soul | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1183 | Seal of the Ancients | normal | base | WORKS | WORKS (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1203 | Graceful Dice | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 1: qp_draw_window.json | 0 |
| 1205 | Exchange | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1211 | Thousand Knives | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | 1: probe_1201_diag.json | 0 |
| 1212 | Dark Magic Curtain | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1213 | Mystic Box | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1220 | Soul Exchange | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1221 | Card Destruction | normal | base | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | mentioned only: custom_card_effects.gd | - | 0 |
| 1230 | Nightmare's Steelcage | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1232 | Multiply | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 1: qp_draw_window.json | 0 |
| 1248 | Makiu | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1258 | The Mask of Remnants | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1311 | Burning Land | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1312 | Cold Wave | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1313 | Fairy Meteor Crush | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1314 | Limiter Removal | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | 1: nm_limiter.json | 0 |
| 1315 | Rain of Mercy | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1316 | Monster Recovery | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1318 | Insect Imitation | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1319 | Dimensionhole | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 23 |
| 1320 | Ground Collapse | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 67 |
| 1352 | Insect Barrier | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1414 | Chosen One | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | 2: oc_1414_mon.json | 0 |
| 1416 | Curse of the Masked Beast | ritual | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1417 | Mask of Dispel | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1419 | Mask of the Accursed | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1420 | Mask of Brutality | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1421 | Return of the Doomed | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1422 | Lightning Blade | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1426 | Jam Breeding Machine | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 1: jam.json | 0 |
| 1427 | Infinite Cards | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1429 | Card of Safe Return | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1448 | Scroll of Bewitchment | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1449 | United We Stand | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1450 | Mage Power | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1451 | Offerings to the Doomed | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | 1: qp_draw_window.json | 0 |
| 1538 | The Dark Door | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1539 | Spiritualism | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1540 | Cyclon Laser | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1541 | Spirit Message "I" | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | mentioned only: custom_duel_ops.gd | 11: dark_sanctuary.json | 0 |
| 1542 | Spirit Message "N" | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 6: dark_sanctuary.json | 0 |
| 1543 | Spirit Message "A" | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 5: dark_sanctuary.json | 0 |
| 1544 | Spirit Message "L" | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | 5: dark_sanctuary.json | 0 |
| 1545 | Bait Doll | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1546 | De-Fusion | quickplay | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1547 | Fusion Gate | field | base | WORKS | WORKS (lane-spells-2-2026-12-09.md) | name only: custom_duel_ops.gd, custom_fusion_n.gd | 15: ctl_contact_fusion_pile.json | 0 |
| 1548 | Ekibyo Drakmord | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1549 | Miracle Dig | normal | base | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1550 | Dragonic Attack | equip | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1551 | Spirit Elimination | normal | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1552 | Vengeful Bog Spirit | continuous | base | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | - | - | 0 |
| 1902 | Scapegoat | quickplay | base | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | mentioned only: duel_port_f.gd | - | 0 |
| 2507 | Ancient Chant | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd, custom_effects_spells.gd | 4: lv9.json | 0 |
| 2517 | Blaze Cannon | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd, custom_effects_spells.gd | 3: lv9.json | 0 |
| 2520 | Book of Moon | quickplay | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 24: fiend_skull.json | 96 |
| 2522 | Brain Control | normal | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_spells.gd | 35: arm_menu_probe.json | 0 |
| 2530 | Contract with Exodia | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 7: des_2770_all.json | 0 |
| 2547 | Dimension Fusion | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: hero97_ss_hook.json | 0 |
| 2548 | Dimension Fusion Destruction | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 0 |
| 2549 | Boss Evolution | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 15 |
| 2571 | Enemy Controller | quickplay | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: hero97_copycat.json | 0 |
| 2576 | Fallen Paradise | field | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 14: field_2576_2514.json | 0 |
| 2577 | Fallen Paradise of the Sacred Beasts | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 14: field_2577_a.json | 0 |
| 2579 | Fist of Fate | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 0 |
| 2597 | Level Limit - Area B | continuous | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 0 |
| 2598 | Lightning Vortex | normal | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: dark_sanctuary.json | 0 |
| 2599 | Magical Mallet | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: soul_crossing.json | 0 |
| 2604 | Marshmallon Glasses | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: continuous_spells_5.json | 0 |
| 2607 | Metamorphosis | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 10: choice_cases.json | 0 |
| 2608 | Millennium Ankh | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 6: horus_batch.json | 0 |
| 2610 | Millennium Revelation | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_horus.gd, custom_effects_spells.gd | 7: mr2610_gate.json | 0 |
| 2615 | Miracle Fusion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd, custom_effects_spells.gd | 5: deck_proof_cells.json | 0 |
| 2619 | Mound of the Bound Creator | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 11: fd_optional_batch1.json | 0 |
| 2622 | Obliterate!!! Blaze | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 0 |
| 2645 | Skyscraper | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_2.gd, custom_effects_spells.gd | 5: skyscraper_2645_bonus.json | 0 |
| 2646 | Skyscraper 2 - Hero City | field | extra | FIXED | FIXED (lane-spells-2-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md) | id: custom_effects_spells.gd | 8: group_c_2646_skyscraper2.json | 0 |
| 2647 | Smashing Ground | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_st_all.json | 0 |
| 2649 | Soul Crossing | quickplay | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_effects_spells.gd | 3: soul_crossing.json | 0 |
| 2653 | The Breaking Ruin Boss | quickplay | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: brg.json | 0 |
| 2654 | The Claw of Hermos | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 7: leg7_green_a.json | 0 |
| 2655 | The Eye of Timaeus | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 9: leg_all.json | 0 |
| 2656 | The Fang of Critias | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 13: leg7_green_a.json | 0 |
| 2659 | The True Name | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 8: choice_cases.json | 0 |
| 2666 | Thunderforce Attack | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_resume.json | 0 |
| 2673 | Toon Table of Contents | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: probe_three_families.json | 7 |
| 2679 | Wave-Motion Cannon | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 7: kitab_cells10.json | 0 |
| 2680 | Wedju Temple | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 14: fd_optional_batch1.json | 0 |
| 2695 | Ookazi | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 5: hero8_2798_2875_window.json | 0 |
| 2697 | A Legendary Ocean | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_monsters_2.gd +1 | 8: field_terrain.json | 0 |
| 2698 | The A. Forces | continuous | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_resume.json | 0 |
| 2704 | Double Snare | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 7: choice_cases.json | 0 |
| 2716 | After the Struggle | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_resume.json | 0 |
| 2717 | Super Rejuvenation | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: qp7_setup_clear.json | 0 |
| 2719 | A Wingbeat of Giant Dragon | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_resume.json | 39 |
| 2722 | Creature Swap | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_resume.json | 0 |
| 2725 | Reinforcement of the Army | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: probe_three_families.json | 4 |
| 2726 | Second Coin Toss | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 7: hero8_2726_stage1.json | 0 |
| 2727 | Fengsheng Mirror | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_resume.json | 0 |
| 2729 | Fusion Sword Murasame Blade | equip | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 6: flip_3059.json | 0 |
| 2736 | The Puppet Magic of Dark Ruler | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_resume.json | 38 |
| 2743 | Emergency Provisions | quickplay | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_resume.json | 0 |
| 2748 | Dragon's Gunfire | normal | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_resume.json | 0 |
| 2752 | Magic Reflector | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 2: sweep_resume.json | 0 |
| 2753 | Convulsion of Nature | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 2: sweep_resume.json | 0 |
| 2755 | Smoke Grenade of the Thief | equip | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2756 | Heart of Clear Water | equip | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2760 | Array of Revealing Light | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 5: group_c_recorded.json | 0 |
| 2775 | Stamping Destruction | normal | extra | WORKS | UNMEASURED (lane-spells-2-2026-12-09.md); WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2784 | Spring of Rebirth | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2786 | The Warrior Returning Alive | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2788 | Spiritual Energy Settle Machine | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_monsters_1.gd, custom_effects_monsters_2.gd, custom_effects_spells.gd | 5: continuous_spells_5.json | 0 |
| 2789 | The Secret of the Bandit | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2793 | Book of Life | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 15: kitab.json | 0 |
| 2804 | Call of the Mummy | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2806 | Reversal Quiz | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: dh.json | 0 |
| 2807 | Banner of Courage | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 4: banner2807.json | 0 |
| 2808 | Hieroglyph Lithograph | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2809 | Different Dimension Capsule | normal | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2810 | Card Shuffle | continuous | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2830 | Book of Taiyou | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 16: kitab.json | 0 |
| 2831 | Question | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2834 | Timidity | normal | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2838 | Mirage of Nightmare | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 4: continuous_spells_5.json | 0 |
| 2845 | Dark Snake Syndrome | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-2-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2846 | Necrovalley | field | extra | WORKS | WORKS (lane-spells-2-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 16: field_terrain.json | 0 |
| 2853 | Reasoning | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2862 | Royal Tribute | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2863 | Terraforming | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2868 | Pyramid Energy | quickplay | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: probe_horus_immunity_routes.json | 0 |
| 2872 | Secret Pass to the Treasures | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2873 | Dark Designator | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2879 | Buster Rancher | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: probe_horus_immunity_routes.json | 0 |
| 2880 | Dark Room of Nightmare | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2892 | Tribute Doll | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2893 | Emblem of Dragon Destroyer | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2896 | Gather Your Mind | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2897 | Raregold Armor | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2901 | Poison of the Old Man | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 27: flip_3065_own_gy.json | 0 |
| 2902 | Combination Attack | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 10: c16_2902_noatk.json | 0 |
| 2904 | White Dragon Ritual | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 10: alias_ritual_deck_search.json | 45 |
| 2918 | Double Spell | normal | extra | FAILS | FAILS (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: p18_2918.json | 0 |
| 2921 | Mega Ton Magical Cannon | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2924 | Metalsilver Armor | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2926 | Jar Robber | quickplay | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: negate_gates_5.json | 0 |
| 2928 | Ante | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2929 | Mass Driver | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: p9_2629.json | 0 |
| 2930 | Kaiser Colosseum | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2934 | Frontline Base | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2948 | Senri Eye | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: continuous_spells_5.json | 0 |
| 2949 | Kishido Spirit | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2950 | Big Bang Shot | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2956 | Continuous Destruction Punch | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2958 | My Body as a Shield | quickplay | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: negate_chain_entry_1.json | 0 |
| 2961 | Dark Core | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: p1_b27.json | 0 |
| 2963 | Autonomous Action Unit | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2964 | Demotion | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 0 |
| 2972 | Amazoness Spellcaster | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: sweep_2754.json | 2 |
| 2977 | Diffusion Wave-Motion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 2984 | Spellbook Organization | quickplay | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 15: c3013.json | 0 |
| 2988 | A Deal with Dark Ruler | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3003 | Dragged Down into the Grave | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3004 | Non-Spellcasting Area | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 6: fuhma3096.json | 0 |
| 3005 | Fairy of the Spring | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3008 | Twin Swords of Flashing Light - Tryce | equip | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 8: eq_beh1.json | 0 |
| 3009 | Archfiend's Oath | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3010 | Cost Down | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3011 | Cestus of Dagla | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: sw2_equips.json | 0 |
| 3013 | Spell Reproduction | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: c3013.json | 0 |
| 3016 | Gravity Axe - Grarl | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 7: c3013.json | 0 |
| 3017 | Falling Down | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 8: falling_down_3017.json | 0 |
| 3018 | Incandescent Ordeal | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 6: alias_ritual_deck_search.json | 0 |
| 3043 | Different Dimension Gate | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3045 | Token Thanksgiving | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3047 | Shinato's Ark | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 6: alias_ritual_deck_search.json | 0 |
| 3050 | Mustering of the Dark Scorpions | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: mustering.json | 0 |
| 3051 | Precious Cards from Beyond | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_1.gd, custom_effects_spells.gd | 5: sweep_2754.json | 0 |
| 3052 | Wicked-Breaking Flamberge - Baou | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 7: probe_2592_baou_immune.json | 0 |
| 3053 | Contract with the Abyss | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 7: alias_ritual_deck_search.json | 0 |
| 3054 | Butterfly Dagger - Elma | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 8: probe_horus_immunity_routes.json | 35 |
| 3055 | Checkmate | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3076 | Morale Boost | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_duel_ops.gd, custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3078 | Pandemonium | field | extra | WORKS-PLACE | UNMEASURED (lane-spells-3-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_monsters_2.gd, custom_effects_spells.gd | 10: bounceprobe.json | 0 |
| 3079 | Rod of the Mind's Eye | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: sw2_equips.json | 0 |
| 3080 | Final Countdown | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3081 | Rod of Silence - Kay'est | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 7: chop3128.json | 0 |
| 3082 | Shooting Star Bow - Ceal | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 6: eq_beh1.json | 0 |
| 3083 | Contract with the Dark Master | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 5: alias_ritual_deck_search.json | 0 |
| 3091 | Yellow Luster Shield | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 6: field_terrain.json | 0 |
| 3095 | Ojama Delta Hurricane!! | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: ojama.json | 0 |
| 3096 | Fuhma Shuriken | equip | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 6: fuhma3096.json | 0 |
| 3110 | Ultra Evolution Pill | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3111 | Multiplication of Ants | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3112 | Reload | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 5: qp7_setup_clear.json | 0 |
| 3114 | Primal Seed | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3117 | D.D. Designator | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 1 |
| 3118 | Gryphon's Feather Duster | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: gryphons_feather_duster_3118.json | 0 |
| 3119 | Stumbling | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3120 | Heart of the Underdog | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_spells.gd | 6: hero8_3120_ask.json | 0 |
| 3130 | Level Up! | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 7: core_regression.json | 0 |
| 3132 | Red-Eyes Insight | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 9: choice_cases.json | 12 |
| 3134 | Cards of the Red Stone | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3135 | Inferno Fire Blast | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3137 | Return of the Dragon Lords | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 5: rtdl3137_replace.json | 0 |
| 3143 | Dark Factory of Mass Production | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 8: dark_factory_3143.json | 0 |
| 3144 | Double Summon | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: hero97_dbl_noeffect.json | 0 |
| 3155 | E - Emergency Call | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 9: hero8_3285_red.json | 0 |
| 3156 | A Hero Lives | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3160 | Hero Heart | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3161 | Burst Return | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3162 | Fake Hero | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 0 |
| 3170 | Fifth Hope | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 64 |
| 3171 | HERO's Bond | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: sweep_2754.json | 27 |
| 3176 | Red-Eyes Fusion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_monsters_2.gd, custom_effects_spells.gd | 6: nv2_cost_b.json | 12 |
| 3181 | Ojama Match | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 9: ojama_joey2.json | 0 |
| 3185 | Heroic Envoy | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: hero19_3229.json | 6 |
| 3186 | Double Hero Attack | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: ha_b2.json | 0 |
| 3217 | Favorite Hero | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: probe_3217_act.json | 0 |
| 3236 | Skydive Scorcher | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md); UNMEASURED (lane-hero3545-2026-12-09.md) | id: custom_effects_spells.gd | 2: hero19_b.json | 2 |
| 3237 | Hero Mask | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: ha_b2.json | 0 |
| 3254 | Ojama Country | field | extra | WORKS | UNMEASURED (lane-spells-3-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_effects_spells.gd | 1: ojama_3254_3255.json | 0 |
| 3255 | Ojamagic | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: ojama_3254_3255.json | 0 |
| 3274 | Rose Bud | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: rose_bud_3274.json | 0 |
| 3275 | Bubble Blaster | equip | extra | FIXED | NO HANDLER (lane-spells-3-2026-12-09.md); FIXED (lane-spells-3-2026-12-09.md) | - | - | 0 |
| 3276 | Bubble Illusion | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: ha_b3.json | 0 |
| 3277 | Bubble Shuffle | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: ha_b2.json | 0 |
| 3279 | Cyclone Boomerang | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero_sp_equips.json | 0 |
| 3282 | Feather Shot | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: hero3212_search.json | 0 |
| 3284 | Generation Next | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero8_3284_red.json | 0 |
| 3285 | Hero Flash!! | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero8_3285_red.json | 0 |
| 3287 | Instant Neo Space | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero_sp_equips.json | 0 |
| 3290 | Miracle Contact | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero8_3290_red.json | 0 |
| 3292 | Neo Space | field | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero_sp_equips.json | 0 |
| 3294 | Neos Force | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: eq3294_damage.json | 0 |
| 3295 | Neos Fusion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_spells.gd | 2: hero97_neos_fusion.json | 0 |
| 3298 | O - Oversoul | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 6: ha_b1.json | 0 |
| 3299 | Parallel World Fusion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero8_3299_red.json | 0 |
| 3309 | R - Righteous Justice | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: ha_b1.json | 0 |
| 3311 | Reverse of Neos | quickplay | extra | NO HANDLER | NO HANDLER (lane-spells-3-2026-12-09.md); UNMEASURED (lane-deadcards-2026-12-09.md) | - | - | 0 |
| 3312 | Spark Blaster | equip | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero_sp_equips.json | 0 |
| 3314 | Wrath of Neos | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: ha_b1.json | 0 |
| 3400 | King's Sarcophagus | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_horus.gd | 8: lock3406.json | 0 |
| 3407 | The True Sun God | continuous | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 3506 | Legend of Heart | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 4: leg_loh.json | 0 |
| 3610 | Dark Sanctuary | field | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md); WORKS-PLACE (lane-fieldzone-2026-12-09.md); WORKS (lane-coin2877-2026-12-09.md) | id: custom_effects_spells.gd | 10: dark_sanctuary.json | 22 |
| 3611 | Rebirth of Nephthys | ritual | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd, extra_card_effects.gd | 2: alias_ritual_deck_search.json | 0 |
| 3615 | H - Heated Heart | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: heat3615.json | 0 |
| 3659 | Heroic Chance | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: hero97_heroic_envoy.json | 3 |
| 3691 | Legacy of a HERO | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero19_3691.json | 0 |
| 3697 | Mask Change | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 3: hero19_3256.json | 87 |
| 3698 | Mask Change II | quickplay | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 2: erda_disc_cell.json | 75 |
| 3699 | Dark Calling | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero97_dark_calling.json | 0 |
| 3700 | Dark Fusion | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: hero97_dark_fusion.json | 1 |
| 3900 | Monster Reincarnation | normal | extra | UNMEASURED | UNMEASURED (lane-spells-3-2026-12-09.md) | id: custom_effects_spells.gd | 1: zz_monster_reincarnation.json | 0 |
| 3901 | Ride of the Valkyries | normal | extra | NO HANDLER | NO HANDLER (lane-spells-3-2026-12-09.md); NO HANDLER (lane-valkyrie-2026-12-09.md) | - | - | 0 |
| 3902 | Rainbow Bridge Bifrost | normal | extra | WORKS | UNMEASURED (lane-spells-3-2026-12-09.md); WORKS (lane-valkyrie-2026-12-09.md) | id: custom_effects_spells.gd | 1: bifrost_cells.json | 0 |
| 3909 | Valkyrie's Embrace | normal | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | - | - | 2 |
| 3910 | Mischief of the Time Goddess | quickplay | extra | NO HANDLER | NO HANDLER (lane-spells-3-2026-12-09.md); NO HANDLER (lane-valkyrie-2026-12-09.md) | - | - | 0 |
| 3911 | Final Light | normal | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | - | - | 0 |
| 3912 | Nibelung's Treasure | normal | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | - | - | 0 |
| 3913 | Nibelung's Ring | equip | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md) | - | - | 0 |
| 3915 | The Seal of Orichalcos | field | extra | WORKS | WORKS (lane-spells-3-2026-12-09.md); WORKS (lane-fieldzone-2026-12-09.md) | id: custom_effects_spells.gd | 4: zz_immunity_st_zone_gate.json | 0 |

### Traps (224)

| id | card | subtype | src | status | lane verdict (doc) | code | cells | ladder decks |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 328 | Dragon Capture Jar |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | 6: ctl_0022_answer_now.json | 0 |
| 348 | Spellbinding Circle |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 650 | Kunai with Chain |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 12: st_650_apply.json | 2 |
| 657 | Metalmorph |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 2: st_657_metal.json | 0 |
| 660 | Crush Card |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | mentioned only: custom_card_effects.gd, custom_duel_ops.gd | 1: leg7_green_f.json | 0 |
| 680 | House of Adhesive Tape |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 681 | Eatgaboon |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 684 | Acid Trap Hole |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 685 | Widespread Ruin |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 686 | Goblin Fan |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 1: st_native_kaiba.json | 0 |
| 688 | Reverse Trap |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 689 | Fake Trap |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 939 | Ring of Destruction |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 4: leg7_green_d.json | 0 |
| 945 | Magical Hats |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 950 | Time Machine |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 2: st_attack_950.json | 0 |
| 960 | Negate Attack |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | name only: custom_effects_traps.gd | - | 0 |
| 964 | Lightforce Sword |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 969 | Chain Destruction |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 990 | Magic-Arm Shield |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1002 | Trap Hole |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 8: bth_core_probe.json | 0 |
| 1005 | Two-Pronged Attack |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 26 |
| 1015 | Reinforcements |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1016 | Castle Walls |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1017 | Ultimate Offering |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1019 | White Hole |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1021 | Call of the Grave |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1022 | Anti Raigeki |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 6 |
| 1026 | Call of the Dark |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 1: st_native.json | 0 |
| 1028 | Solemn Judgment |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 2: god_joey_event_gate.json | 0 |
| 1029 | Magic Jammer |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1030 | Seven Tools of the Bandit |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1031 | Horn of Heaven |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 1: god_joey_event_gate.json | 0 |
| 1032 | Just Desserts |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1033 | Royal Decree |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | mentioned only: custom_duel_ops.gd | 1: snare2704.json | 0 |
| 1038 | Magic Thorn |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1045 | Robbin' Goblin |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 3: zz_2688_discard_destroy.json | 0 |
| 1055 | Waboku |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 23 |
| 1056 | Mirror Force |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 7: flows.json | 23 |
| 1062 | Gryphon Wing |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1073 | Fairy's Hand Mirror |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1082 | Snake Fang |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1090 | Time Seal |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1091 | Graverobber |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1092 | Gift of The Mystical Elf |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1093 | The Eye of Truth |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1094 | Dust Tornado |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1095 | Call Of The Haunted |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1096 | Solomon's Lawbook |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 5: kitab_1096_core.json | 0 |
| 1097 | Earthshaker |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | mentioned only: custom_card_effects.gd | - | 0 |
| 1098 | Enchanted Javelin |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | 2: st_attack_traps.json | 0 |
| 1099 | Mirror Wall |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1134 | Gust |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1135 | Driving Snow |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1136 | Armored Glass |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1137 | World Suppression |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1138 | Mystic Probe |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1139 | Metal Detector |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1140 | Numinous Healer |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 1: audit_half_a.json | 0 |
| 1141 | Appropriate |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | name only: custom_effects_traps.gd | - | 0 |
| 1142 | Forced Requisition |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1145 | DNA Surgery |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 1: dna1.json | 0 |
| 1146 | The Regulation of Tribe |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1147 | Backup Soldier |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1149 | Major Riot |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1150 | Ceasefire |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1151 | Light of Intervention |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1152 | Respect Play |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1154 | Imperial Order |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1177 | Windstorm of Etaqua |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1178 | Aqua Chorus |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 2: zz_designation_2689_discard.json | 0 |
| 1180 | Anti-Spell Fragrance |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1204 | Skull Dice |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1214 | Magic Cylinder |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | 1: st_attack_traps.json | 0 |
| 1244 | Shadow Spell |  | base | FAILS | FAILS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1247 | Mystical Refpanel |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1301 | Michizure |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1302 | Minor Goblin Official |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1303 | Gamble |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1304 | Attack and Receive |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1305 | Solemn Wishes |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1306 | Skull Invitation |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 2: st_characterization.json | 0 |
| 1317 | Shift |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1321 | Magic Drain |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1322 | Infinite Dismissal |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | mentioned only: custom_card_effects.gd | - | 0 |
| 1323 | Gravity Bind |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 18 |
| 1324 | Type Zero Magic Crusher |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1325 | Shadow of Eyes |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1415 | Mask of Weakness |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | 1: st_attack_traps.json | 0 |
| 1418 | Mask of Restrict |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1423 | Tornado Wall |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1424 | Fairy Box |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1425 | Torrential Tribute |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 16 |
| 1428 | Jam Defender |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1447 | Jar of Greed |  | base | WORKS | WORKS (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1527 | Collected Power |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 31 |
| 1528 | Destiny Board |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | 6: dark_sanctuary.json | 0 |
| 1529 | Dark Spirit of the Silent |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1530 | Royal Command |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1531 | Riryoku Field |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1532 | Skull Lair |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_horus.gd, custom_effects_spells.gd | 2: skull_lair_1532.json | 0 |
| 1533 | Graverobber's Retribution |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1534 | Deal of Phantom |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 1535 | Destruction Punch |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1536 | Blind Destruction |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | id: custom_effects_horus.gd | - | 0 |
| 1537 | The Emperor's Holiday |  | base | UNMEASURED | UNMEASURED (lane-traps-1-2026-12-09.md) | - | - | 0 |
| 2521 | Bottomless Trap Hole | normal | extra | WORKS | WORKS (lane-traps-1-2026-12-09.md) | id: custom_effects_traps.gd | 122: ar_3041_auto.json | 0 |
| 2529 | Compulsory Evacuation Device | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 8: archfiend.json | 0 |
| 2553 | Draining Shield | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 4: cpu_trap_b.json | 0 |
| 2605 | Mayakashi Metamorphosis | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 2: sweep_st_all.json | 0 |
| 2606 | Metal Reflect Slime | continuous | extra | UNMEASURED | - | id: custom_effects_monsters_1.gd, custom_effects_traps.gd | 6: probe_2626_zone_menu.json | 0 |
| 2621 | Obliterate!!! | continuous | extra | UNMEASURED | - | id: custom_card_effects.gd, custom_effects_traps.gd | 5: hero8_2621_gy.json | 0 |
| 2629 | Return from the Different Dimension | normal | extra | UNMEASURED | - | id: custom_effects_traps.gd | 3: p9_2629.json | 0 |
| 2631 | Sakuretsu Armor | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: cpu_sample39.json | 0 |
| 2644 | Skill Drain | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_traps.gd | 7: hero_3206_neobubbleman.json | 0 |
| 2650 | Soul Energy MAX!!! | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: sweep_st_all.json | 0 |
| 2652 | Sun Boss Unification | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_horus.gd, custom_effects_traps.gd | 3: arm_menu_probe.json | 0 |
| 2658 | The Revived Sky Boss | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: kitab_cells10.json | 0 |
| 2707 | Life Absorbing Machine | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_resume.json | 2 |
| 2715 | Disappear | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: pick_2715_disappear.json | 0 |
| 2718 | Last Turn | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: kitab_cells10.json | 0 |
| 2720 | Nutrient Z | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: kitab_cells10.json | 0 |
| 2724 | Ready for Intercepting | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: kitab_cells10.json | 0 |
| 2734 | Bad Reaction to Simochi | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_traps.gd | 2: sweep_resume.json | 0 |
| 2737 | Bark of Dark Ruler | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: menu32_census_1.json | 0 |
| 2745 | Dragon's Rage | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 2: sweep_resume.json | 0 |
| 2747 | Drop Off | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: kitab_cells10.json | 0 |
| 2750 | Ominous Fortunetelling | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: sweep_resume.json | 0 |
| 2751 | Bubble Crash | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: dh.json | 0 |
| 2759 | A Feint Plan | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2766 | Soul Demolition | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: pick_2766_soul_demolition.json | 0 |
| 2769 | Fatal Abacus | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: ab2769.json | 0 |
| 2773 | Burst Breath | normal | extra | FIXED | FIXED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2774 | Fiend Comedian | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md); UNMEASURED (lane-coin2877-2026-12-09.md) | id: custom_effects_traps.gd | 5: coin_call_2774.json | 51 |
| 2779 | Spirit's Invitation | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md); UNMEASURED (lane-choose-sacrifice-field-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2780 | The Dragon's Bead | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 15: bead_persist.json | 0 |
| 2781 | Royal Oppression | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: menu32_census_1.json | 0 |
| 2787 | Blast with Chain | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 47 |
| 2791 | Pyro Clock of Destiny | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: hero19_3690.json | 0 |
| 2792 | Dark Coffin | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2796 | D. Tribe | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2797 | Curse of Royal | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 8: menu32_census_1.json | 0 |
| 2798 | Trap of Board Eraser | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: hero8_2798_2875_window.json | 0 |
| 2799 | Tutan Mask | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 8: menu32_census_1.json | 1 |
| 2802 | Raigeki Break | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: jrb4.json | 0 |
| 2824 | Rite of Spirit | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2827 | Reckless Greed | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2828 | Needle Wall | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2829 | Needle Ceiling | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2832 | Ordeal of a Traveler | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: cpu_sample39.json | 0 |
| 2837 | Curse of Aging | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2852 | Nightmare Wheel | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2856 | Pharaoh's Treasure | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 4: choice_cases.json | 0 |
| 2858 | Trap Dustshoot | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2859 | Statue of the Wicked | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 11: flip_1048_1521.json | 0 |
| 2860 | Coffin Seller | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2867 | Bottomless Shifting Sand | continuous | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 4 |
| 2869 | Non Aggression Area | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2871 | Disturbance Strategy | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2875 | Barrel Behind the Door | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: hero8_2798_2875_window.json | 0 |
| 2887 | Rope of Life | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 8: dh.json | 0 |
| 2916 | Disarmament | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2917 | Hidden Spellbook | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 15: choice_cases.json | 0 |
| 2919 | Formation Union | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md); UNMEASURED (lane-choose-sacrifice-field-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2920 | Secret Barrel | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2927 | Pitch-Black Power Stone | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2932 | Spell Shield Type-8 | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 15: cancel_pile_gates.json | 0 |
| 2944 | Anti-Spell | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: menu32_census_1.json | 0 |
| 2951 | Adhesion Trap Hole | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: menu32_census_1.json | 0 |
| 2952 | Physical Double | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: ss_c16_c.json | 19 |
| 2953 | Meteorain | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2954 | Huge Revolution | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: dh.json | 0 |
| 2955 | Amazoness Archers | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 2 |
| 2957 | Miracle Restoring | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 3: sweep_2754.json | 0 |
| 2971 | Dramatic Rescue | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 31: core_link.json | 0 |
| 2978 | Pineapple Blast | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: menu32_census_1.json | 0 |
| 2979 | Rivalry of Warlords | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 2980 | Thunder of Ruler | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 2982 | Exhausting Spell | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 2985 | The Spell Absorbing Life | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3006 | Dark Scorpion Combination | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 2 |
| 3007 | Altar for Tribute | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3012 | Really Eternal Rest | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3014 | Spell Vanishing | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: menu32_census_1.json | 0 |
| 3015 | Ojama Trio | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 11: ojama_joey.json | 0 |
| 3024 | Interdimensional Matter Transporter | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3037 | Final Attack Orders | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 82 |
| 3040 | Judgment of Anubis | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: menu32_census_1.json | 0 |
| 3041 | Arsenal Robber | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: ar_3041_auto.json | 0 |
| 3042 | Archfiend's Roar | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3044 | Frozen Soul | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3067 | Ray of Hope | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: choice_cases.json | 0 |
| 3068 | Dice Re-Roll | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3073 | Blast Held by a Tribute | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: bth_probe_1.json | 0 |
| 3075 | Staunch Defender | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: sweep_2754.json | 0 |
| 3077 | Battle-Scarred | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_monsters_2.gd, custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3102 | Trap Jammer | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: menu32_census_1.json | 0 |
| 3103 | Begone, Knave! | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3104 | Dark Mirror Force | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: cpu_sample39.json | 0 |
| 3105 | Spatial Collapse | continuous | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3106 | Destruction Ring | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3107 | Blasting the Ruins | normal | extra | WORKS | WORKS (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3108 | A Hero Emerges | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 8: cpu_sample39.json | 0 |
| 3131 | Red-Eyes Spirit | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 5: sweep_2754.json | 12 |
| 3163 | Hero Barrier | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 9: ab7.json | 0 |
| 3164 | Hero Signal | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: jb5.json | 0 |
| 3165 | Hero Blast | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 0 |
| 3167 | Elemental Recharge | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: cpu_sample39.json | 0 |
| 3168 | Edge Hammer | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 4: sweep_2754.json | 1 |
| 3169 | Clay Charge | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 6: ab7.json | 0 |
| 3172 | Hero Counterattack | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: jb7.json | 0 |
| 3173 | Change of Hero - Reflector Ray | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 7: jb7.json | 44 |
| 3283 | Feather Wind | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: menu32_census_1.json | 0 |
| 3286 | Hero Spirit | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: menu32_census_1.json | 0 |
| 3288 | Kid Guard | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: menu32_census_1.json | 0 |
| 3289 | Magistery Alchemist | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: traps_hero_ids.json | 0 |
| 3291 | Mirror Gate | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: menu32_census_1.json | 0 |
| 3297 | NEXT | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: onfield_side.json | 0 |
| 3313 | Terra Firma Gravity | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 2: menu32_census_1.json | 0 |
| 3405 | Exxod Fires of Rage | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_horus.gd | 1: horus_batch.json | 0 |
| 3513 | Tyrant Wing | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_duel_ops.gd, custom_effects_traps.gd | 6: leg7_green_a.json | 0 |
| 3675 | Treacherous Trap Hole | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_hero_removal.gd | 1: hero_removal_1.json | 0 |
| 3684 | Hero's Rule 2 | counter | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_effects_traps.gd | 1: hero_rule2.json | 0 |
| 3690 | Hero Medal | normal | extra | UNMEASURED | UNMEASURED (lane-traps-2-2026-12-09.md) | id: custom_card_effects.gd, custom_effects_traps.gd | 1: hero19_3690.json | 9 |
| 3914 | Wotan's Judgment | counter | extra | WORKS | UNMEASURED (lane-traps-2-2026-12-09.md); WORKS (lane-valkyrie-2026-12-09.md) | id: custom_effects_traps.gd | 1: wotan_cells.json | 0 |

## 5. Counts

### By status

| status | all | monster | spell | trap | extra | base |
| --- | --- | --- | --- | --- | --- | --- |
| FIXED | 9 | 6 | 2 | 1 | 6 | 3 |
| WORKS | 213 | 53 | 123 | 37 | 118 | 95 |
| WORKS-PLACE | 1 | 0 | 1 | 0 | 1 | 0 |
| FAILS | 2 | 0 | 1 | 1 | 1 | 1 |
| NO HANDLER | 4 | 1 | 3 | 0 | 4 | 0 |
| UNMEASURED | 1229 | 770 | 274 | 185 | 729 | 500 |
| NO CODE FOUND | 24 | 24 | 0 | 0 | 24 | 0 |
| ENGINE-ONLY | 500 | 500 | 0 | 0 | 0 | 500 |
| **total** | **1982** | **1354** | **404** | **224** | **883** | **1099** |

Measured in some form (a green, a green on placement, or a red that names the card): **225 of 1982, 11.4%**.
Of those, 9 are cards a lane fixed and proved. 2 are cards a lane measured doing nothing or the wrong thing.

Read the split by source before reading anything else into these numbers: the custom pool
(`extra_cards.json`, 883 rows) is where the lanes did their work, and it is also where "no handler" is a
real defect rather than a note about the engine.

| custom pool (883) | |
| --- | --- |
| FIXED | 6 |
| WORKS | 118 |
| WORKS-PLACE | 1 |
| FAILS | 1 |
| NO HANDLER | 4 |
| UNMEASURED | 729 |
| NO CODE FOUND | 24 |

### What each lane contributed

Every lane doc on origin was read. The count is the number of distinct card ids that doc gives a verdict for.

| doc | verdicts | fixed | works | works-place | fails | no handler | unmeasured |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `lane-deadcards-2026-12-09.md` | 34 | 3 | 4 | 0 | 0 | 0 | 27 |
| `lane-spells-1-2026-12-09.md` | 134 | 0 | 68 | 0 | 0 | 0 | 66 |
| `lane-traps-1-2026-12-09.md` | 106 | 0 | 18 | 0 | 1 | 0 | 87 |
| `lane-spells-2-2026-12-09.md` | 135 | 1 | 40 | 0 | 0 | 0 | 108 |
| `lane-choose-sacrifice-field-2026-12-09.md` | 4 | 0 | 1 | 0 | 0 | 0 | 3 |
| `lane-heroes12-2026-12-09.md` | 14 | 0 | 12 | 0 | 0 | 0 | 2 |
| `lane-fieldzone-2026-12-09.md` | 15 | 0 | 8 | 7 | 0 | 0 | 0 |
| `lane-traps-2-2026-12-09.md` | 112 | 1 | 18 | 0 | 0 | 0 | 93 |
| `lane-coin2877-2026-12-09.md` | 3 | 1 | 1 | 0 | 0 | 0 | 1 |
| `lane-spells-3-2026-12-09.md` | 136 | 1 | 13 | 0 | 1 | 4 | 118 |
| `lane-hero-cells-13-24-2026-12-09.md` | 12 | 0 | 12 | 0 | 0 | 0 | 0 |
| `lane-hero2534-2026-12-09.md` | 10 | 0 | 10 | 0 | 0 | 0 | 0 |
| `lane-hero3545-2026-12-09.md` | 13 | 2 | 9 | 0 | 0 | 0 | 2 |
| `lane-valkyrie-2026-12-09.md` | 10 | 0 | 7 | 0 | 0 | 3 | 0 |

`lane-net-audit-2026-12-09.md` carries no card verdicts at all: it audits the online branches against
`build-135`. It is read and reported here as "read, no card rows", which is why it does not appear above.

## 6. Where two lanes disagree about the same card

Both verdicts are listed, both docs named, and no choice is made. Several of these are clause-scoped
rather than contradictory - one lane measured the placement, another measured a different clause - and the
row says which is which where the docs let it.

| id | card | verdict A | verdict B | note |
| --- | --- | --- | --- | --- |
| 2576 | Fallen Paradise | WORKS (`lane-spells-2-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | sp2_f2576.json mutation pair: Hamon survives with 2576, dies without it |
| 2577 | Fallen Paradise of the Sacred Beasts | WORKS (`lane-spells-2-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | sp2_b5..b7: send-3 and Special Summon GREEN after the cell claim was corrected |
| 2619 | Mound of the Bound Creator | WORKS (`lane-spells-2-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | existing field_2619.json: 6 GREEN (survival, battle burn, destroy-to-search) + 2 UNMEASURED static-flag cells |
| 2646 | Skyscraper 2 - Hero City | FIXED (`lane-spells-2-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | sp2_field: RED on the unpatched tree (can_activate=false with an empty GY), GREEN with the loc guard in custom |
| 2649 | Soul Crossing | UNMEASURED (`lane-spells-2-2026-12-09.md`) | WORKS (`lane-fieldzone-2026-12-09.md`) | no cell exercises this card yet |
| 2760 | Array of Revealing Light | WORKS (`lane-spells-2-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | sp2_b2: lands in the field zone (GREEN); the Type-declare window was auto-answered by the engine |
| 2779 | Spirit's Invitation | WORKS (`lane-traps-2-2026-12-09.md`) | UNMEASURED (`lane-choose-sacrifice-field-2026-12-09.md`) | r5: standby_tick pays 500; control RED |
| 3078 | Pandemonium | UNMEASURED (`lane-spells-3-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`) | UNMEASURED: bounceprobe/watchbear/terrain_sweep: only "bounce_zone can return a Field Spell to the hand" is GR |
| 3254 | Ojama Country | UNMEASURED (`lane-spells-3-2026-12-09.md`) | WORKS (`lane-fieldzone-2026-12-09.md`) | UNMEASURED: in IDS; no effect-level cell run in this window |
| 3311 | Reverse of Neos | NO HANDLER (`lane-spells-3-2026-12-09.md`) | UNMEASURED (`lane-deadcards-2026-12-09.md`) | NO HANDLER: no reference to 3311 anywhere in duel/core |
| 3610 | Dark Sanctuary | WORKS (`lane-spells-3-2026-12-09.md`) | WORKS-PLACE (`lane-fieldzone-2026-12-09.md`); WORKS (`lane-coin2877-2026-12-09.md`) | WORKS: dark_sanctuary.json: 9 GREEN (Destiny Board placement replaced, cannot be targeted for attacks, unaffec |
| 3902 | Rainbow Bridge Bifrost | UNMEASURED (`lane-spells-3-2026-12-09.md`) | WORKS (`lane-valkyrie-2026-12-09.md`) | UNMEASURED: in IDS; no effect-level cell run in this window |
| 3914 | Wotan's Judgment | UNMEASURED (`lane-traps-2-2026-12-09.md`) | WORKS (`lane-valkyrie-2026-12-09.md`) | not run in this session |

13 cards carry more than one lane verdict with a different status.

## 7. What is left, in the order a player hits it

"Played" is grounded in the game's own ladder: `game/assets/decks/new_ladder.json` holds the character progression, 96 decks of 40 cards each, 536 distinct cards across them. A card in that file is a card a player meets in a duel; a card outside it is one they have to go looking for.

### 7.1 Played, and measured broken or with no handler at all (1)

These are the cards in the ladder that a lane found doing nothing or doing the wrong thing. They are
first because a player meets them in a duel, not because they are the biggest number.

| id | card | status | decks | what the lane said |
| --- | --- | --- | --- | --- |
| 3908 | Valkyrie Erda | NO HANDLER | 2 | not routed by any IDS and no hook arm: the card does nothing when played |

### 7.1b Played, and no code names them (15, of which 15 are vanilla Normal monsters)

Nothing in `game/duel/` names these ids. For a **vanilla Normal monster** that is correct and expected:
it has no effect to route, and the engine reads its stats from card data. They are listed so nobody reads
"no code" as "broken", and so nobody writes a handler they do not need. Any card in this table that is
*not* vanilla is a genuine hole and should be treated as one:

| id | card | type | decks |
| --- | --- | --- | --- |
| 2821 | Master Kyonshee | monster/normal | 13 |
| 2909 | Luster Dragon | monster/normal | 11 |
| 2711 | Luster Dragon #2 | monster/normal | 10 |
| 2714 | Lizard Soldier | monster/normal | 10 |
| 2708 | Opticlops | monster/normal | 7 |
| 2851 | Kabazauls | monster/normal | 7 |
| 2740 | Robotic Knight | monster/normal | 4 |
| 2912 | Great Angus | monster/normal | 4 |
| 2998 | Nin-Ken Dog | monster/normal | 4 |
| 3101 | Neo Bug | monster/normal | 4 |
| 2749 | Wolf Axwielder | monster/normal | 3 |
| 2801 | Shapesnatch | monster/normal | 3 |
| 2776 | The Illusory Gentleman | monster/normal | 2 |
| 2783 | The Dragon Dwelling in the Cave | monster/normal | 1 |
| 3072 | D.D. Trainer | monster/normal | 1 |

### 7.2 Played, unmeasured (334, top 60 by decks)

| id | card | type | decks | custom route in game/duel | why it is unmeasured |
| --- | --- | --- | --- | --- | --- |
| 47 | Sangan | monster | 96 | no | no lane verdict |
| 968 | Graceful Charity | spell/normal | 96 | no | spell normal; no cell written in this pass |
| 1027 | Change of Heart | spell/normal | 96 | no | spell normal; no cell written in this pass |
| 3697 | Mask Change | spell/quickplay | 87 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 3037 | Final Attack Orders | trap/continuous | 82 | yes | not run in this session |
| 3698 | Mask Change II | spell/quickplay | 75 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 1320 | Ground Collapse | spell/continuous | 67 | no | no cell exercises this card yet |
| 3170 | Fifth Hope | spell/normal | 64 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 2774 | Fiend Comedian | trap/normal | 51 | yes | counts measured but not discriminating on this board |
| 2787 | Blast with Chain | trap/normal | 47 | yes | not run in this session |
| 2904 | White Dragon Ritual | spell/ritual | 45 | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |
| 3173 | Change of Hero - Reflector Ray | trap/normal | 44 | yes | not run in this session |
| 1158 | Nobleman of Extermination | spell/normal | 42 | yes | no cell exercises this card yet |
| 2736 | The Puppet Magic of Dark Ruler | spell/normal | 38 | yes | no cell exercises this card yet |
| 3054 | Butterfly Dagger - Elma | spell/equip | 35 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 1527 | Collected Power | trap | 31 | yes | not measured in this lane; section 5 names the reason |
| 3171 | HERO's Bond | spell/normal | 27 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 1005 | Two-Pronged Attack | trap | 26 | yes | not measured in this lane; section 5 names the reason |
| 1319 | Dimensionhole | spell/normal | 23 | no | no cell exercises this card yet |
| 2543 | Dark Magician Girl the Magician's Apprentice | monster/effect | 21 | yes | no lane verdict |
| 2952 | Physical Double | trap/normal | 19 | yes | not run in this session |
| 1323 | Gravity Bind | trap | 18 | no | restriction enforced but the harness has no "Battle Phase refused" key |
| 2670 | Toon Gemini Elf | monster/effect | 17 | yes | no lane verdict |
| 2536 | Cyber Dragon Vier | monster/effect | 16 | yes | no lane verdict |
| 3256 | Masked HERO Furnace | monster/effect | 16 | yes | no lane verdict |
| 2533 | Cyber Dragon Drei | monster/effect | 15 | yes | no lane verdict |
| 2549 | Boss Evolution | spell/normal | 15 | yes | no cell exercises this card yet |
| 2627 | Red-Eyes Darkness Dragon | monster/effect | 15 | yes | no lane verdict |
| 2885 | Dark Dust Spirit | monster/effect | 15 | yes | no lane verdict |
| 2969 | Giant Orc | monster/effect | 15 | yes | no lane verdict |
| 2566 | Elemental HERO Sparkman | monster/normal | 14 | yes | no lane verdict |
| 2586 | Golem that Guards the Millennium Treasures | monster/effect | 14 | yes | no lane verdict |
| 3503 | Timaeus the Legendary Dragon | monster/effect | 14 | yes | no lane verdict |
| 2591 | Horus the Black Flame Dragon LV4 | monster/effect | 13 | yes | no lane verdict |
| 3142 | Red-Eyes Wyvern | monster/effect | 13 | yes | no lane verdict |
| 81 | Red-Eyes B. Dragon | monster | 12 | no | no lane verdict |
| 2511 | Armed Dragon LV5 | monster/effect | 12 | yes | no lane verdict |
| 2524 | Breaker the Magical Warrior | monster/effect | 12 | yes | no lane verdict |
| 2587 | Granmarg the Rock Monarch | monster/effect | 12 | yes | no lane verdict |
| 2617 | Mobius the Frost Monarch | monster/effect | 12 | yes | no lane verdict |
| 2630 | Sacred Phoenix of Nephthys | monster/effect | 12 | yes | no lane verdict |
| 2665 | Thestalos the Firestorm Monarch | monster/effect | 12 | yes | no lane verdict |
| 2693 | Zaborg the Thunder Monarch | monster/effect | 12 | yes | no lane verdict |
| 2696 | Beast of Talwar | monster/normal | 12 | no | no lane verdict |
| 2723 | Spear Dragon | monster/effect | 12 | yes | no lane verdict |
| 2761 | Thunder Nyan Nyan | monster/effect | 12 | yes | no lane verdict |
| 3131 | Red-Eyes Spirit | trap/normal | 12 | yes | not run in this session |
| 3132 | Red-Eyes Insight | spell/normal | 12 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 3141 | Red-Eyes Baby Dragon | monster/effect | 12 | yes | no lane verdict |
| 3176 | Red-Eyes Fusion | spell/normal | 12 | yes | UNMEASURED: in IDS; no effect-level cell run in this window |
| 3 | Baby Dragon | monster | 11 | no | no lane verdict |
| 2667 | Toon Cannon Soldier | monster/effect | 11 | yes | no lane verdict |
| 2669 | Toon Dark Magician Girl | monster/effect | 11 | yes | no lane verdict |
| 2907 | Amazoness Tiger | monster/effect | 11 | yes | no lane verdict |
| 38 | Curse of Dragon | monster | 10 | no | no lane verdict |
| 2623 | Proto-Cyber Dragon | monster/effect | 10 | yes | no lane verdict |
| 2635 | Silent Magician | monster/effect | 10 | yes | no lane verdict |
| 2636 | Silent Magician LV4 | monster/effect | 10 | yes | no lane verdict |
| 2638 | Silent Magician Zero | monster/effect | 10 | yes | no lane verdict |
| 2639 | Silent Swordsman | monster/effect | 10 | yes | no lane verdict |

### 7.3 Played, no custom reference at all (154)

These are base-pack cards. The native engine is their handler; what is missing is a cell, not code. They
are ranked by decks but they are the least likely to be broken:

`Witch of the Black Forest (96), Mystic Tomato (17), Fairy's Gift (8), Giant Rat (8), UFO Turtle (8), Shining Angel (8), Mother Grizzly (8), Cyber Soldier of Darkworld (7), Red Archery Girl (7), Three-Headed Geedo (7), Terra the Terrible (6), Beautiful Headhuntress (6), Three-Legged Zombies (6), Ryu-Kishin Powered (6), Corroding Shark (6), Lady of Faith (6), Flying Kamakiri #1 (6), Rigras Leever (6), Overdrive (6), Skull Mariner (6), Shining Abyss (6), Fiend Reflection #2 (5), Water Omotics (5), Masaki the Legendary Swordsman (5), Machine King (5)`

### 7.4 A code route and no cell at all (125, top 40 by decks)

A "route" here is the narrow one: the id sits in an `_IDS` / `NATIVE_OVERRIDES` constant, in a `match` arm on
`cid` / `raw_id` / `id`, or in a call that takes a card id. No fixture at `cd955421` names the card. That is a
card with something to exercise and nothing exercising it. It is not proof that the code works: the code column
is a pointer to where the next cell should aim.

Cards that are only named in a candidate list (`NATIVE_TARGET_REMOVERS`, `MONSTERS`, a predicate array) are not
in this table: an entry in one of those is not a handler for the card, and the traps-1 lane measured why a base
id cannot reach the custom layer at all (section 8).

| id | card | type | decks | code |
| --- | --- | --- | --- | --- |
| 2969 | Giant Orc | monster/effect | 15 | id: custom_effects_monsters_2.gd |
| 2665 | Thestalos the Firestorm Monarch | monster/effect | 12 | id: custom_effects_monsters_1.gd |
| 2723 | Spear Dragon | monster/effect | 12 | id: custom_effects_monsters_1.gd |
| 2761 | Thunder Nyan Nyan | monster/effect | 12 | id: custom_effects_monsters_1.gd |
| 2623 | Proto-Cyber Dragon | monster/effect | 10 | id: custom_effects_monsters_1.gd |
| 2876 | Gora Turtle | monster/effect | 9 | id: custom_effects_monsters_2.gd |
| 2895 | Armor Exe | monster/effect | 8 | id: custom_effects_monsters_2.gd |
| 2611 | Millennium Scorpion | monster/effect | 7 | id: custom_effects_monsters_1.gd |
| 2700 | Asura Priest | monster/effect | 7 | id: custom_effects_monsters_1.gd |
| 2710 | Lesser Fiend | monster/effect | 6 | id: custom_effects_monsters_1.gd |
| 2965 | Chaos Command Magician | monster/effect | 6 | id: custom_effects_monsters_2.gd |
| 3025 | Cyber Raider | monster/effect | 6 | id: custom_effects_monsters_2.gd |
| 1339 | Gradius | monster | 5 | name only: custom_effects_monsters_1.gd |
| 2733 | Susa Soldier | monster/effect | 5 | id: custom_duel_ops.gd, custom_effects_monsters_1.gd |
| 2731 | Frontier Wiseman | monster/effect | 4 | id: custom_effects_monsters_1.gd |
| 2782 | Cave Dragon | monster/effect | 4 | id: custom_effects_monsters_1.gd |
| 2840 | Arsenal Bug | monster/effect | 4 | id: custom_effects_monsters_2.gd |
| 2855 | Gravekeeper's Chief | monster/effect | 4 | id: custom_effects_monsters_2.gd |
| 2866 | Helpoemer | monster/effect | 4 | id: custom_card_effects.gd, custom_effects_monsters_2.gd |
| 3021 | Blindly Loyal Goblin | monster/effect | 4 | id: custom_effects_monsters_2.gd |
| 3027 | Mefist the Infernal General | monster/effect | 4 | id: custom_effects_monsters_2.gd |
| 2730 | Fushi No Tori | monster/effect | 3 | id: custom_effects_monsters_1.gd |
| 2742 | Possessed Dark Soul | monster/effect | 3 | id: custom_effects_monsters_1.gd |
| 2762 | Serpentine Princess | monster/effect | 3 | id: custom_effects_monsters_1.gd |
| 2814 | Royal Keeper | monster/effect | 3 | id: custom_effects_monsters_2.gd |
| 2857 | Gravekeeper's Spear Soldier | monster/effect | 3 | id: custom_effects_monsters_2.gd |
| 2942 | D.D. Crazy Beast | monster/effect | 3 | id: custom_effects_monsters_2.gd |
| 0 | Blue-Eyes White Dragon | monster | 2 | id: custom_duel_ops.gd, custom_effects_monsters_1.gd, custom_effects_monsters_2.gd +4 |
| 2701 | Great Long Nose | monster/effect | 2 | id: custom_effects_monsters_1.gd |
| 2712 | Airknight Parshath | monster/effect | 2 | id: custom_effects_monsters_1.gd |
| 2836 | Dark Scorpion Burglars | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2843 | Timeater | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2844 | Birdface | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2849 | A Man with Wdjat | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2940 | Amazoness Paladin | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2968 | Amazoness Blowpiper | monster/effect | 2 | id: custom_effects_monsters_2.gd |
| 2721 | Gray Wing | monster/effect | 1 | id: custom_effects_monsters_1.gd |
| 2739 | Twin-Headed Behemoth | monster/effect | 1 | id: custom_effects_monsters_1.gd |
| 2777 | Twin-Headed Wolf | monster/effect | 1 | id: custom_effects_monsters_1.gd |
| 2803 | Newdoria | monster/effect | 1 | id: custom_effects_monsters_2.gd |

### 7.5 The no-handler pile (28)

4 of these are lane verdicts (`NO HANDLER`: a lane looked and found no route); 24 are this census's own static read (`NO CODE FOUND`: no lane verdict, and nothing in `game/duel/` names the card by id or by name).

24 of the 28 are **vanilla Normal monsters** (`monster_kind: normal` in their own row): they have no effect to implement, and doing nothing is the correct behaviour. They are listed so nobody "fixes" them:

`Opticlops (2708), Luster Dragon #2 (2711), Lizard Soldier (2714), Robotic Knight (2740), Wolf Axwielder (2749), The Illusory Gentleman (2776), The Dragon Dwelling in the Cave (2783), Shapesnatch (2801), Molten Behemoth (2815), Master Kyonshee (2821), Souleater (2825), Kabazauls (2851), Inpachi (2888), Luster Dragon (2909), Great Angus (2912), Sonic Duck (2973), Nin-Ken Dog (2998), Acrobat Monkey (3029), Battle Footballer (3031), Gagagigo (3033), D.D. Trainer (3072), Blazing Inpachi (3094), Soul Tiger (3099), Neo Bug (3101)`

The other **4** are effect cards that nothing in `game/duel/` references. Playing one does nothing:

| id | card | type | decks |
| --- | --- | --- | --- |
| 3908 | Valkyrie Erda | monster/effect | 2 |
| 3311 | Reverse of Neos | spell/quickplay | 0 |
| 3901 | Ride of the Valkyries | spell/normal | 0 |
| 3910 | Mischief of the Time Goddess | spell/quickplay | 0 |

## 8. Gaps, and the caveats that belong with these numbers

**Lane docs.** All fifteen are on origin and all were read. `hero-cells-13-24`, `heroes12`, `spells-2` and
`traps-2` keep their doc under `Yu-Gi-Oh-Power-of-Chaos-Remake-main/docs/` rather than the top-level `docs/`;
both trees are in the census. None was missing or unreadable.

**A harness fact that touches one live verdict.** Main relayed a finding from the 13-24 lane on 2026-12-09:
`Duel.answer_dialog` treats a custom Yes/No dialog as `value == 1` -> Yes and anything else -> No, and the
harness passes `answers` straight through. So `answers: [0]` on a Yes/No question measures the decline.
Checking the lane branches for new cells that declare `answers: [0]`:

- `hero_audit_3159_stratos.json` (13-24 lane) declares it, and that cell is the case that proves the rule:
  with `answers: [0]` the dialog opened, the player declined, and the lane read a dead card. The lane's later
  section withdraws that red and measures 3159 GREEN three ways with `answers: [1]` (hook, control, and a real
  Normal Summon), so the census row for 3159 is WORKS, not FAILS, and the earlier red is recorded as the
  `[0]` pattern rather than a card defect.
- `lane_choose_field_2594.json` (choose-field lane) declares it; that lane already reports the cell cannot
  run at all (`BOARD NOT LOADED`), so nothing in the census depends on it.
- No other lane branch adds a cell with `answers: [0]`. In the corpus at `cd955421`, 16 of the 922 fixtures
  declare it, naming 13 distinct cards; no lane verdict above is taken from one of those files.

**The lane docs moved while this census was being written.** Thirteen of the seventeen lane docs changed on
origin between the first read and the second (22:00-22:10 EET), so every verdict above was re-derived from the
branch tips, not from the earlier copies. What that changed: 309/311/312/313 to WORKS (spells-1),
1183/2507/2806/2809 to WORKS (spells-2), 969 to WORKS and 1244 left as the only traps-1 FAILS, 3154/3158/3159
to WORKS (13-24, which now reports 12 of 12 green), 3909 and 3911 to WORKS (spells-3 implemented them), 2516
to WORKS (choose-field), and 3204/3183/3263/3265/3268 plus 3210/3223 to WORKS with fuller clauses (hero2534 and
hero3545). Net: FAILS fell from 5 to 3, NO HANDLER from 11 to 9, WORKS rose from 151 to 166. A second heroes12
doc, `lane-heroes12-hook-map-2026-12-09.md`, was added; it maps every hook arm an Elemental HERO id reaches and
agrees with that lane's verdicts.

**A structural finding that limits what a cell can prove.** The traps-1 lane measured the chain:
`duel_port_h.gd` `f551a40` computes the engine's own effect row and enters the custom layer only when that row
is negative, and `CustomCardEffects.handles()` returns false for every base id that is not one of the five
`NATIVE_OVERRIDES` (1532, 489, 540, 1048, 1521). So a **base-pack** card's response window never reaches
`CustomEffectsTraps` at all; adding it to that `IDS` list is dead code. The path that works is an opt-in choke
point, which is how 969 was fixed and measured. This is why section 9 excludes the cards whose only appearance is
a candidate list, and why a bucket of base ids needs the choke point before a cell.

**One lane doc is unreadable at its tip.** `lane-spells-2-2026-12-09.md` on `lane/spells-2-2026-12-09` at
`0a12b959` (22:17 EET) is committed one character per line: the blob itself is mangled, not the extraction.
The spells-2 rows in this census therefore come from the last readable copy of that doc (the 22:01 state), and
whatever that lane measured after 22:01 - its own commit message names 1160 Premature Burial as green - is not
reflected here. Its table rows are otherwise the ones it wrote at 22:01.

**Two updates I was told about but could not find in any doc.** 2832 Ordeal of a Traveler is reported as fixed
and measured, and 3103/3105 as settled; the traps-2 doc at its tip still lists 2832 as UNMEASURED with "no hook
reads it", and no other lane doc mentions a 2832 fix. The row stays UNMEASURED rather than taking a verdict
from a message instead of a doc. The same applies to anything else a lane has measured since 22:25: this is a
snapshot, not a live view.

**One count this census could not reconcile.** The deadcards doc's tally line reads "5 measured engine-handled
(§2, §2b)", but §2 names four (367, 761, 1252, 627) and there is no §2b section in the doc. The census records
the four it can name; the fifth is not identifiable from the doc as written.

**What can put a card in front of a player, in this tree.** One file: `game/assets/decks/new_ladder.json`,
96 decks of 40 cards. There is no shop, starter or booster pool JSON anywhere under `game/assets`, and no
other deck file, so a card outside the ladder reaches a player only through an effect that creates or tutors
it - the Tokens are the clear case (1921 Kuriboh Token is in `KURIBOH_IDS`, `custom_duel_ops.gd:94`). That is
why section 7 ranks by ladder decks: it is the only reachability evidence the repository holds.

**A data gap worth recording separately from coverage.** `game/translations/arabic-cards.json` (1,804 rows)
has no empty `english_name` and exactly five empty `description`: 1903 Glory of the King's Hand, 1920 Insect
Monster Token, 1921 Kuriboh Token, 1922 Sheep Token, 1923 Slime Token. Four are Tokens, where an empty
description is correct; 1903 is the one real blank text in that file, and nothing in `game/duel/` references
it. The pack's own `common/db/cards.json` is not in this tree, so the same question cannot be answered for the
base pack here - the instrument lane found id 1258 with both `names.eng` and `descriptions.eng` empty, and that
count has to be run on a box with the pack extracted.

**Instrument gaps the lanes named, and which this census therefore cannot cover:**

- The native Equip / designate window (`msg 101` and friends): 12 native Equip Spells plus 5 more cards
  cannot be measured at all. Labelled UNMEASURED by the spells-2 lane, not FAILS.
- No direct-attack op: 396, 397, 421, 634, 744 and 796 stay unmeasured.
- No "Battle Phase refused" reader: 1323 Gravity Bind is enforced and unassertable.
- No real turn advance: 392, 393, 398, 615 are blocked.
- No forced-destroy / zone-flag reader: 2619 and 2577's immunity clause.
- `pN.counter.Z` only reads the `spell` kind: 2752 Magic Reflector has no reader.
- The standby pump answers nothing: 3154 and 3158 cannot be measured.

**What this census did not do.** It did not re-run a single cell, so every number here is either a lane's
own verdict or a static read of this tree. It did not audit the base pack's 15 unrecoverable rows. It did
not check whether a green from one lane still holds on another lane's tip: several lanes fixed code on their
own branches, and those fixes are not in `cd955421`, so a card this census calls FIXED is fixed **on its
lane branch**, not on the base commit and not in a build.

## 9. Work split: the cards that have a route and no cell

Source of every row below: a card with no lane verdict, no fixture at `cd955421` naming it, and an id in an
`_IDS` / `NATIVE_OVERRIDES` constant, a `match` arm on `cid` / `raw_id` / `id`, or a card-id call. That is
118 cards. They are grouped by the file that holds the route, then split so no bucket is much over 25, then
ordered by the number of ladder decks the bucket's cards appear in, so the first bucket is the one a player
meets soonest.

| # | file | cards | ladder decks in the bucket | ids |
| --- | --- | --- | --- | --- |
| 1 | `custom_effects_monsters_1.gd` | 17 | 90 | 2665, 2723, 2761, 2623, 2611, 2700, 2710, 2731, 2782, 2730, 2742, 2762, 2701, 2712, 2721, 2739, 2777 |
| 2 | `custom_effects_monsters_2.gd` | 24 | 87 | 2969, 2876, 2895, 2965, 3025, 2840, 2855, 3021, 3027, 2814, 2857, 2942, 2836, 2843, 2844, 2849, 2940, 2968, 2803, 2835, 2841, 2874, 2931, 2939 |
| 3 | `custom_duel_ops.gd` | 4 | 5 | 2733, 2744, 2816, 2922 |
| 4 | `custom_card_effects.gd` | 6 | 4 | 2866, 2861, 2986, 2991, 3030, 3125 |
| 5 | `custom_effects_monsters_2.gd` | 24 | 3 | 3062, 3097, 3113, 2811, 2813, 2817, 2847, 2850, 2854, 2865, 2898, 2905, 2906, 2908, 2915, 2925, 2938, 2947, 2959, 2962, 2967, 2974, 2975, 2987 |
| 6 | `custom_effects_horus.gd` | 2 | 0 | 3407, 3408 |
| 7 | `custom_effects_monsters_1.gd` | 17 | 0 | 2538, 2546, 2552, 2583, 2584, 2600, 2613, 2651, 2674, 2699, 2741, 2758, 2767, 2768, 2785, 2794, 2795 |
| 8 | `custom_effects_monsters_2.gd` | 23 | 0 | 2989, 2994, 2996, 2997, 3000, 3001, 3002, 3019, 3020, 3026, 3060, 3064, 3066, 3069, 3086, 3087, 3093, 3115, 3121, 3123, 3124, 3126, 3127 |

8 buckets. Every bucket is one file, so two agents never edit the same module by accident.

**One id was removed from the split: 0, Blue-Eyes White Dragon.** It appeared because `custom_duel_ops.gd:68`
and `:152` list it in `BLUE_EYES_IDS` / `NATIVE_BLUE_EYES`, which are name-archetype membership lists, not a
handler for the card - Blue-Eyes is a vanilla Normal monster with no clause to implement. Any `*_IDS` array of
that shape will put a clause-less card into a work bucket, so the split reads the arm, not just the array.

**Bucket 1 - `custom_effects_monsters_1.gd`, 17 cards** (`game/duel/core/custom_effects_monsters_1.gd`)

- ids: 2665 Thestalos the Firestorm Monarch [12 decks], 2723 Spear Dragon [12 decks], 2761 Thunder Nyan Nyan [12 decks], 2623 Proto-Cyber Dragon [10 decks], 2611 Millennium Scorpion [7 decks], 2700 Asura Priest [7 decks], 2710 Lesser Fiend [6 decks], 2731 Frontier Wiseman [4 decks], 2782 Cave Dragon [4 decks], 2730 Fushi No Tori [3 decks], 2742 Possessed Dark Soul [3 decks], 2762 Serpentine Princess [3 decks], 2701 Great Long Nose [2 decks], 2712 Airknight Parshath [2 decks], 2721 Gray Wing [1 deck], 2739 Twin-Headed Behemoth [1 deck], 2777 Twin-Headed Wolf [1 deck]
- cells will need: the same summon-trigger chain plus the continuous modifier readers (`p0.atk.Z` / `p0.def.Z`) and, where the card asks, a `prompt_pick` + `prompt_picks` target window rather than `answers`/`list_picks`.
- harder than average: mixed families in one file; a bucket can span a summon trigger and a continuous modifier, which need different cells.

**Bucket 2 - `custom_effects_monsters_2.gd`, 24 cards** (`game/duel/core/custom_effects_monsters_2.gd`)

- ids: 2969 Giant Orc [15 decks], 2876 Gora Turtle [9 decks], 2895 Armor Exe [8 decks], 2965 Chaos Command Magician [6 decks], 3025 Cyber Raider [6 decks], 2840 Arsenal Bug [4 decks], 2855 Gravekeeper's Chief [4 decks], 3021 Blindly Loyal Goblin [4 decks], 3027 Mefist the Infernal General [4 decks], 2814 Royal Keeper [3 decks], 2857 Gravekeeper's Spear Soldier [3 decks], 2942 D.D. Crazy Beast [3 decks], 2836 Dark Scorpion Burglars [2 decks], 2843 Timeater [2 decks], 2844 Birdface [2 decks], 2849 A Man with Wdjat [2 decks], 2940 Amazoness Paladin [2 decks], 2968 Amazoness Blowpiper [2 decks], 2803 Newdoria [1 deck], 2835 Guardian Sphinx [1 deck], 2841 Wandering Mummy [1 deck], 2874 Giant Axe Mummy [1 deck], 2931 Pixie Knight [1 deck], 2939 Pitch-Dark Dragon [1 deck]
- cells will need: the summon-trigger chain (`on_summon_or_flip` with how=normal/flip/special), the Battle-Phase-end tick, and a real Fusion Summon where the clause is gated on "Fusion Summoned"; declare `answers: [1]` for Yes on any dialog and two answers for a standby claim.
- harder than average: several of these are gated on a real Fusion Summon (3183-class) and the harness has no op that places a card through a Fusion Summon it did not perform, so those stay unmeasurable until that op exists.

**Bucket 3 - `custom_duel_ops.gd`, 4 cards** (`game/duel/core/custom_duel_ops.gd`)

- ids: 2733 Susa Soldier [5 decks], 2744 Dark Ruler Ha Des, 2816 Maiden of the Aqua, 2922 Ultimate Obedient Fiend
- cells will need: these four have their clause maths in `custom_duel_ops.gd` (2733 the damage halving at :2444 and :3236, 2744 the destroyed-monster negate at :6337, 2816 the no-Field-Spell check at :6699, 2922 the field-size condition at :6351) but their dispatch is the monster's own `IDS` entry in `custom_effects_monsters_1.gd` (:22-23) or `custom_effects_monsters_2.gd` (:28, :34) - so a cell enters through the monster, not through duel_ops.
- harder than average: the logic is split across two files, so a cell that fails cannot say which half is wrong without a print in both.

**Bucket 4 - `custom_card_effects.gd`, 6 cards** (`game/duel/core/custom_card_effects.gd`)

- ids: 2866 Helpoemer [4 decks], 2861 Mucus Yolk, 2986 Goblin of Greed, 2991 Maju Garzett, 3030 Great Maju Garzett, 3125 Berserk Gorilla
- cells will need: the central dispatch tables; a cell has to reach the card through the same entry the engine uses, so check `handles()` first.
- harder than average: these are dispatch tables, so the id may be a flag rather than a handler.

**Bucket 5 - `custom_effects_monsters_2.gd`, 24 cards** (`game/duel/core/custom_effects_monsters_2.gd`)

- ids: 3062 Guardian Elma [1 deck], 3097 Granadora [1 deck], 3113 Mataza the Zapper [1 deck], 2811 8-Claws Scorpion, 2813 Sasuke Samurai, 2817 Byser Shock, 2847 Charm of Shabti, 2850 Yomi Ship, 2854 Nightmare Horse, 2865 Moisture Creature, 2898 Magical Plant Mandragola, 2905 Decayed Commander, 2906 Great Phantom Thief, 2908 Neko Mane King, 2915 Second Goblin, 2925 Tribe-Infecting Virus, 2938 Helping Robo for Combat, 2947 Burning Beast, 2959 Koitsu, 2962 Royal Magical Library, 2967 Dimension Jar, 2974 Kiryu, 2975 Freezing Beast, 2987 Reflect Bounder
- cells will need: the summon-trigger chain (`on_summon_or_flip` with how=normal/flip/special), the Battle-Phase-end tick, and a real Fusion Summon where the clause is gated on "Fusion Summoned"; declare `answers: [1]` for Yes on any dialog and two answers for a standby claim.
- harder than average: several of these are gated on a real Fusion Summon (3183-class) and the harness has no op that places a card through a Fusion Summon it did not perform, so those stay unmeasurable until that op exists.

**Bucket 6 - `custom_effects_horus.gd`, 2 cards** (`game/duel/core/custom_effects_horus.gd`)

- ids: 3407 The True Sun God, 3408 Heart of the Blue-Eyes
- cells will need: removal predicates shared by several cards; these are base ids, so confirm the engine does not already own the effect before writing anything.
- harder than average: not a base-id problem after all: 3407 and 3408 are extra-pool ids in this file's own `IDS` (:15), dispatched by `cid == SUN_GOD` / `cid == HEART_BE` (:80, :87, :122, :154), so the custom layer is reached normally. The file is a mixed batch (Horus 3400-3404, Sun God 3407, Heart of the Blue-Eyes 3408) with shared continuous-enforcement arms, so a cell here has to be careful which arm it is in.

**Bucket 7 - `custom_effects_monsters_1.gd`, 17 cards** (`game/duel/core/custom_effects_monsters_1.gd`)

- ids: 2538 Cyber End Dragon, 2546 Dark Paladin - Wave-Motion, 2552 Dragon Master Knight, 2583 Gandora-X the Blackmetal Rampaging Dragon, 2584 Gandora-X the Dragon of Demolition, 2600 Magical Scientist, 2613 Millennium-Eyes Illusionist, 2651 Spirit Reaper, 2674 True Exodia, 2699 The Hunter with 7 Weapons, 2741 Ryu Senshi, 2758 Spirit Ryu, 2767 Yamata Dragon, 2768 Inaba White Rabbit, 2785 Tyrant Dragon, 2794 Des Lacooda, 2795 Servant of Catabolism
- cells will need: the same summon-trigger chain plus the continuous modifier readers (`p0.atk.Z` / `p0.def.Z`) and, where the card asks, a `prompt_pick` + `prompt_picks` target window rather than `answers`/`list_picks`.
- harder than average: mixed families in one file; a bucket can span a summon trigger and a continuous modifier, which need different cells.

**Bucket 8 - `custom_effects_monsters_2.gd`, 23 cards** (`game/duel/core/custom_effects_monsters_2.gd`)

- ids: 2989 Metallizing Parasite - Lunatite, 2994 Gyaku-Gire Panda, 2996 Outstanding Dog Marron, 2997 Sasuke Samurai #2, 3000 Dark Flare Knight, 3001 Agido, 3002 Zolga, 3019 Thousand Needles, 3020 Fear from the Dark, 3026 Guardian Tryce, 3060 Guardian Baou, 3064 Keldo, 3066 Mudora, 3069 Arsenal Summoner, 3086 Chaos Necromancer, 3087 Hyper Hammerhead, 3093 Spirit of the Pot of Greed, 3115 Pinch Hopper, 3121 Gren Maju Da Eiza, 3123 Insect Princess, 3124 Black Tyranno, 3126 Balloon Lizard, 3127 Lord Poison
- cells will need: the summon-trigger chain (`on_summon_or_flip` with how=normal/flip/special), the Battle-Phase-end tick, and a real Fusion Summon where the clause is gated on "Fusion Summoned"; declare `answers: [1]` for Yes on any dialog and two answers for a standby claim.
- harder than average: several of these are gated on a real Fusion Summon (3183-class) and the harness has no op that places a card through a Fusion Summon it did not perform, so those stay unmeasurable until that op exists.

Two things this split does **not** include. First, the 78 cards whose only appearance in `game/duel/` is a
candidate list rather than a route: an entry in `NATIVE_TARGET_REMOVERS` or a `MONSTERS` predicate is not a
handler for that card, and handing them out would produce cells that measure the predicate instead of the card.
Second, the cards a lane already measured: 213 WORKS, 9 FIXED, 2 FAILS, 1 WORKS-PLACE. Those are verdicts,
not work items, except the FAILS (section 7.1) and the 9 lane-verdict `NO HANDLER` cards, which need code before
a cell is worth writing.

