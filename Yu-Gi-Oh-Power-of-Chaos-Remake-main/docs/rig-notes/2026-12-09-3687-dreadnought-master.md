# 3687 Destiny HERO - Dreadnought Master: where the clauses stand

Card text (English, from docs/rig-notes/card-text-dump.tsv):

"2 Level 5 or higher 'Destiny HERO' monsters. Must be either Fusion Summoned, or Special Summoned (from your
Extra Deck) by Tributing 1 'Destiny HERO - Dreadmaster'. You can only Special Summon 'Destiny HERO -
Dreadnought Master' once per turn this way, no matter which method you use. If this card is Special
Summoned: You can add 2 cards from your Deck to your hand, that are 'Destiny HERO' monsters and/or mention
a 'Destiny HERO' monster by name. This card's ATK becomes the total original ATK of other 'Destiny HERO'
monsters in your field and GY."

## (a) the Fusion route: LANDED

`EXTRA_FUSION_RECIPES` row `3687: [SPEC_DESTINY_HERO_LV5, SPEC_DESTINY_HERO_LV5]`, spec `9051` (9050 is
already SPEC_MASKED_HERO). Cell `tests/duel_harness/hero3687_a.json`: DHR-A green with the route and red
with the row removed; DHR-B is a level-floor guard (two Level 4 Destiny HEROes must be refused) and is
green in both arms, so it is a guard and not a measurement of the route.

## (b) the tribute route: NOT WRITTEN, blocked on a merge

The cost is 1 face-up "Destiny HERO - Dreadmaster" (password 40591390). At `a9689479` that card is not in
the tree, measured rather than assumed:

- `game/assets/cards/extra_cards.json` (the pack the harness loads, folded with `common/db/cards.json` by
  `autoload/card_db.gd:56`) runs internal_id 1924..3915 in 867 entries; 3915 is The Seal of Orichalcos and
  3905..3914 are free.
- No entry with password 40591390, and no entry whose English name contains "Dreadmaster". The Dread* cards
  present are 2662 The Wicked Dreadroot, 3209 Destiny HERO - Dreadnought Servant, 3687 itself and
  3694 Destiny HERO - Dread Servant.
- **3209 is a different card and is not a stand-in for the tribute target.**
- 3916 was a plan note at that commit, not a card. It is the row the card lane added in
  `rows_15_v4_64661add.patch` (md5 d3f1e96c2776179db304333067ee3a43, art ad_40591390.webp inside the zip).

**CORRECTION, 2026-12-09 later the same day.** That last sentence is stale: the row LANDED. Measured on the
tip that carries it, `game/assets/cards/extra_cards.json` has index 1939, internal_id 3916, password
40591390, "Destiny HERO - Dreadmaster", level 8, ATK 0 / DEF 0, and the pool runs internal_id 1924..3916 in
883 rows. So (b) is no longer blocked on a merge; what is left in front of it is the handler and its cells.

Two things the landed row changes about this note:

1. 3916 also belongs in `ExtraCardEffects.DESTINY_HERO_IDS`, which was one row short of the pool. That list
   carries six distinct claims across seven reader sites, so it is enumerated and celled one claim at a time
   in the commit that adds it, not tidied up.
2. Route (a) and route (b) are TWO SENTENCES. (a) is "2 Level 5 or higher 'Destiny HERO' monsters" and a
   Level 8 monster named Destiny HERO satisfies it as material; (b) is the tribute of a Dreadmaster. Reading
   the tribute sentence as a constraint on (a) is a mistake that has already been made once on this card.

So (b) is blocked on that merge, not on the card never existing. Do not write the branch before the row
lands: a route whose cost can never be on the field is the 3706/Obsidim shape, a refusal that reads as a
measurement and a cell that can only ever be red.

Two things (b) will need when it does land, recorded so they are not re-derived:

1. The once-per-turn key is shared with route (a). The card says "once per turn this way, no matter which
   method you use", so one key covers both routes and it is marked where the summon LANDS
   (`CustomCardEffects.on_summon_or_flip`), not inside either route's own gate. Marking it inside
   `can_special_summon` is the mistake 3695 Dead-End Prison already documents: the engine asks that gate
   again before placing the card, and the second call refuses the summon the first one just allowed.
2. The route needs a `can_special_summon` branch (loc `LOC_FUSION`, a face-up 3916 on the field) plus a
   `special_summon` arm that tributes it and places 3687 from the Fusion pile. 2508 Armed Dragon LV10
   (`custom_effects_monsters_1.gd:339`) is the precedent shape.

## (c) the two-card Deck search: LANDED

`CustomEffectsMonsters2.on_summon_or_flip`, `cid == 3687 and kind == "special"`, behind the Skill Drain and
net-remote guards the neighbouring HERO clauses use. The predicate is the card's "and/or":

- a Destiny HERO MONSTER: `raw_id in ExtraCardEffects.DESTINY_HERO_IDS`, the same list `spec_match` reads;
- or any card, monster or not, whose printed text names one in the "Destiny HERO - <name>" form:
  `CardDB.names_a_destiny_hero`, via the `_names_a_destiny_hero` helper in the same file. That accessor
  matches the ENGLISH text, so the match does not move with the UI language, and it answers false for a
  card that only says "a 'Destiny HERO' monster" generically.

"Add 2" is up to 2: the second window opens only while a legal card is still in the Deck after the first
pick, and the Deck is shuffled once, after both.

Cell `tests/duel_harness/hero3687_c.json`, three cells, each measured twice (with and without the effect
block) on harness md5 `b64b2e23e6aa4fe1f55d9fe905be70a2` at `a9689479`:

| cell | with the effect | with the block reverted |
| --- | --- | --- |
| C1 two legal cards and one non-matching card in the Deck | GREEN, asserted 6 | RED, 6 failures: nothing added |
| C2 one legal card only | GREEN, asserted 4 | RED, 3 failures |
| C3 the optional prompt answered No | GREEN, asserted 6 | RED, 1 failure: the prompt never opened, so the declared answer was never used |

The engine's own prompt is in the log: `dialog 1: Activate the effect of Destiny HERO - Dreadnought
Master?`, and C1's trace shows both windows opening and the Deck going 40 -> 38.

Declared limit: this pool has no card that is not a Destiny HERO and whose text names one, so the second
arm of the and/or is implemented and reachable but NOT exercised by these cells.

## (d) the continuous ATK: LANDED

"This card's ATK becomes the total original ATK of other 'Destiny HERO' monsters in your field and GY."

`CustomEffectsMonsters2.modify_continuous`, arm `3687`, and **3687 must be in the module's `IDS` list**: the arm
is dead code without it, because `modify_post_stats` only consults `modify_continuous` for a card `handles()`
accepts. Measured: with the arm in place and no `IDS` entry the card still read its printed 0.

- A SET (`out["atk_set"]`), not a delta: the printed ATK is 0 and the clause replaces the value, so an outside
  boost is not added on top of the total.
- ORIGINAL ATK comes from `orig_stat` (the card's own prop word), never `eff_atk`, so a boosted Destiny HERO
  contributes its printed number and the total cannot feed on itself.
- "Other" is the exclusion of this card's own zone.
- The field arm counts FACE-UP monsters only. That is the declared reading: every other "monsters you control"
  sum in this file counts face-up ones (3152, 3260, 2907), and it is what a continuous hook reads. The GY arm
  counts every Destiny HERO there, since a card in the GY has no position.

Cell `tests/duel_harness/hero3687_d.json`, three cells, each measured twice on harness md5
`b64b2e23e6aa4fe1f55d9fe905be70a2` at the tip:

| cell | with the clause | with it reverted |
| --- | --- | --- |
| D1 face-up 3613 on the field (1600) plus the two GY materials (800 + 1900), face-up non-Destiny-HERO 2555 not counted | GREEN 4300 | RED, reads 0 |
| D2 a face-down Destiny HERO (c=11, 1200) is not counted | GREEN 2700 | RED, reads 0 |
| D3 a non-Destiny-HERO in the GY is not counted | GREEN 2700 | RED, reads 0 |

Harness fact worth keeping: `c` in a fixture's field entry is 0 face-up attack, 1 face-up defense (face-down
for S/T), 11 face-down defense. The first draft of D2 used `c: 1` and read 3900, which was correct for a
face-up monster and is what identified `c: 11` as the face-down case.

## Two rules this card taught, stated as rules

1. **A continuous clause on a card missing from `IDS` is dead code that reads as an unmodified printed
   value.** `modify_post_stats` only consults `modify_continuous` for a card `handles()` accepts, and
   `handles()` is `cid in IDS or CONTACT_FUSION_RECIPES.has(cid)`. Before measuring any continuous clause,
   confirm the card is in `IDS`: the failure mode is silence, and silence reads like a correct zero. This is
   the second time in this file (3266 Electrum is the first), so it is a rule and not an anecdote.
2. **`c: 1` is face-up defense, not face-down.** Face-down defense is `c: 11`. A face-up monster read as
   face-down is a wrong number that looks like a measurement, and the only reason it was caught here is that
   3900 is a plausible total.

## 3212 Elemental HERO Spirit of Neos clause 2: the second arm, LANDED

"If this card is Special Summoned: You can add from your Deck to your hand 1 'Polymerization' or 1 Spell/Trap
that mentions an 'Elemental HERO' monster's card name."

The Polymerization half was already there (1003 and 1034). The second half was recorded as a NAMED GAP on "the
tree has no card-text lookup". That lookup now exists, so the arm is decided from the card's own text:
`CardDB.mentions_an_elemental_hero_name` (new, next to `names_a_destiny_hero`) matches the printed English card
NAME. Elemental HERO names carry no dash ("Elemental HERO Burstinatrix"), so unlike the Destiny HERO accessor
this one searches the text for each Elemental HERO name in the pool rather than one prefix string. A card that
only says 'an "Elemental HERO" monster' generically names nothing and answers false. The pick between a
Polymerization and such a Spell/Trap is the player's, through the list window.

Reachable, measured: 18 Spell/Traps in this pool name a specific Elemental HERO (Burst Return 3161, Edge Hammer
3168, Clay Charge 3169, Double Hero Attack 3186, Rose Bud 3274, Bubble Shuffle 3277, Cyclone Boomerang 3279,
Feather Shot 3282, Feather Wind 3283, Instant Neo Space 3287, Miracle Contact 3290, Neo Space 3292, Neos Force
3294, Neos Fusion 3295, NEXT 3297, and three more).

Cell `tests/duel_harness/hero3212_search.json`, two cells, measured twice on harness md5
`b64b2e23e6aa4fe1f55d9fe905be70a2`:

| cell | with the arm | with both files reverted |
| --- | --- | --- |
| E1 Monster Reborn revives 3212, Deck holds only Feather Shot 3282 | GREEN | RED, 3 failures: nothing added and the declared answer was never used |
| E2 the same with Heroic Envoy 3185, a Spell that names no Elemental HERO | GREEN | GREEN (control: the arm is not any Spell/Trap) |
