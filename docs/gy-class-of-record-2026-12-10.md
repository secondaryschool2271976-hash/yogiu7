# The class of cards that activate from the Graveyard, derived from their own text

Written 2026-12-10 on tree `7f78eb5e`. This supersedes the "55-card sentence heuristic" count. The 55
cannot be audited: nobody holds its pattern or its list, and a count nobody can re-run is not a class.

## Method, so anyone can re-run it

Source: `/downloads/card_pool_dump-634cc24d.jsonl`, 1997 cards (the base pack plus `extra_cards.json`),
fields `id, name, type, text`. Every card whose English text mentions the GY or Graveyard (425 cards) was
tested against four patterns, then every match was read in full:

1. `banish this card from your GY`
2. `send this card from your GY`
3. `you can activate this card/effect from your GY`
4. `while this card is in your GY ... you can` / `in your GY ...: you can` / `from your GY: you can`

A card is **in the class** when its own text gives the Graveyard as the ORIGIN of an activation: the card
sits in the GY and the player activates an effect from there. A card is **not in the class** when the GY is
only a destination for a cost, a search source, a count, or the place a replacement effect is applied from.

## The class: 24 candidates, 21 in, 3 out

| id | name | verdict | the sentence that decides it |
| --- | --- | --- | --- |
| 2507 | Ancient Chant | IN | "You can banish this card from your GY: If you Tribute Summon 'The Winged Dragon of Ra' this turn..." |
| 2532 | Cyber Dragon Core | IN | "If only your opponent controls a monster: You can banish this card from your GY; Special Summon 1 'Cyber Dragon' monster from your Deck." |
| 2620 | Neo Blue-Eyes Ultimate Dragon | IN | "When a card or effect is activated that targets a 'Blue-Eyes' monster(s) you control (Quick Effect): You can banish this card from your GY; negate the activation..." |
| 2625 | Raviel, Lord of Phantasms - Shimmering Scraper | IN | "If this card is in your GY: You can Tribute 1 monster; add this card to your hand." |
| 2650 | Soul Energy MAX!!! | IN | "During the Main or Battle Phase: You can banish this card from your GY; add 1 'Obelisk the Tormentor'..." |
| 2653 | The Breaking Ruin Boss (row calls it God) | IN | "If you Tribute 2 or more monsters you control at the same time ... You can banish this card from your GY; banish all monsters in your opponent's GY..." |
| 2658 | The Revived Sky Boss (row calls it God) | IN | "You can banish this card from your GY; place 1 'Monster Reborn' from your Deck or GY on top of your Deck..." |
| 3138 | The Black Stone of Legend | IN | "If this card is in your Graveyard: You can target 1 Level 7 or lower 'Red-Eyes' monster in your Graveyard; shuffle it into the Deck..." |
| 3139 | Red-Eyes Black Meteor Dragon | IN | "During your Main Phase, except the turn this card was sent to the GY: You can banish this card from your GY; add 1 'Red-Eyes Fusion'..." |
| 3142 | Red-Eyes Wyvern | IN | "Once per turn, during your End Phase: You can banish this card from your GY, then target 1 'Red-Eyes' monster in your GY..." |
| 3181 | Ojama Match | **OUT** | "Send 1 'Ojama' card from your hand or face-up from your field to the GY; add 1 ... from your Deck and/or GY to your hand" - the GY is the cost's destination and a search source, the card is never activated from it |
| 3185 | Heroic Envoy | IN | "If your LP are 500 or less: You can banish this card from your GY, then target 1 'Heroic' card in your GY..." |
| 3209 | Destiny HERO - Dreadnought Servant | IN | "If you Special Summon a Level 8 'Destiny HERO' monster(s): You can banish this card from your GY, then target 1 card your opponent controls..." |
| 3239 | Heroic Challenger - Morning Star | IN | "If this card is in your GY and your LP are 500 or less: You can Special Summon this card, but negate its effects." |
| 3295 | Neos Fusion | **OUT** | "you can banish this card from your GY instead" - a replacement effect, applied while the card is in the GY, never an activation from it |
| 3405 | Exxod Fires of Rage | IN | "If this card is in your GY, except the turn it was sent there: You can banish it, then activate 1 of these effects..." |
| 3408 | Heart of the Blue-Eyes | IN | "If your opponent Normal or Special Summons a monster(s) that is Level 8 or higher ... while this card is in your GY: You can send that monster(s) to the GY, and if you do, Special Summon this card." |
| 3504 | Critias the Trap Dragon | IN | "You can banish this card from your GY; add 1 Normal Trap from your Deck to your hand" |
| 3618 | Evil HERO Vicious Claws | IN | "If a monster(s) you control is destroyed by battle or card effect, while this card is in your GY: You can Special Summon this card..." |
| 3622 | Destiny HERO - Malicious | IN | "You can banish this card from your GY; Special Summon 1 'Destiny HERO - Malicious' from your Deck." |
| 3646 | Evil HERO Sinister Necrom | IN | "You can banish this card from your GY; Special Summon 1 'Evil HERO' monster from your hand or Deck..." |
| 3708 | Heroic Challenger - Thousand Blades | IN | "When you take damage while this card is in your Graveyard: You can Special Summon this card in Attack Position." |
| 3901 | Ride of the Valkyries | IN | "You can banish this card from your GY; ..." |

**21 in the class, 3 out.** The three out are out for two reasons, not three: a cost paid from the hand or
field (3181), and a replacement effect written as "banish this card from your GY instead" (3137, 3295).

## The count that matters: GY_ACT_IDS holds 10 of the 21

`GY_ACT_IDS` in Core (`duel_port_f.gd:83`, 15 ids, copied byte-identically into `joey_port_w.gd`) is
`[2507, 2625, 2650, 2653, 2658, 3138, 3139, 3181, 3185, 3401, 3402, 3403, 3404, 3405, 3504]`. Ten of the
21 cards of the class are in it: 2507, 2625, 2650, 2653, 2658, 3138, 3139, 3185, 3405, 3504. The list's
other five entries are 3181 (the false positive above, which is not in the class) and 3401-3404, the four
Horus monsters, which the list covers through their built-in "you can Special Summon this card (from your
GY)" procedure rather than through an activated effect, so the class's definition leaves them out.

A card can be in the id list and outside the class, and that is not a defect in either. The list answers "what
does the GY-act path offer"; the class answers "what activates from the Graveyard". 3401-3404 satisfy the
first and not the second, 2532 and the other ten below satisfy the second and not the first, and neither
answer makes the other wrong.

So the id list covers **10 cards of a 21-card class**, and eleven are outside it: 2532, 2620, 3142, 3209,
3239, 3408, 3618, 3622, 3646, 3708, 3901.

That is the finding, and it runs opposite to the one the count was expected to produce: the text heuristic
did not invent rows that will never be measured. It under-included by eleven, and every one of those eleven
sits inside the "45 outside GY_ACT_IDS are a different job" deferral.

## Route check on the eleven outside the list

Read from the code at 7f78eb5e, one question per card: does a `can_activate` branch for `LOC_GRAVE` exist at
all.

| id | name | can_activate GRAVE branch | where |
| --- | --- | --- | --- |
| 2532 | Cyber Dragon Core | yes | `custom_effects_monsters_1.gd:840` (`loc == LOC_GRAVE`, HOPT, opponent-only monster) |
| 2620 | Neo Blue-Eyes Ultimate Dragon | no | no `can_activate` site for 2620 at all; the GY negate has no branch |
| 3142 | Red-Eyes Wyvern | no | the effect is implemented on the End Phase hook instead (`custom_effects_monsters_2.gd:4788-4807`), so the card is not dead, it just does not go through the GY-act path |
| 3209 | Destiny HERO - Dreadnought Servant | no | `can_activate` has only the hand clause (`monsters_2.gd:1303`) |
| 3239 | Heroic Challenger - Morning Star | no | `can_special_summon` covers the hand clause only (`monsters_2.gd:807`, `:824`) |
| 3408 | Heart of the Blue-Eyes | no | no `can_activate` site, but the clause IS implemented: `custom_effects_horus.gd:702` (`on_opponent_summon`), keyed on the constant `HEART_BE`, which a search for the literal 3408 does not find |
| 3618 | Evil HERO Vicious Claws | no | `can_special_summon` covers the hand clause only (`monsters_2.gd:780`) |
| 3622 | Destiny HERO - Malicious | yes | `monsters_2.gd:1155` (`if loc != LOC_GRAVE: return false`) |
| 3646 | Evil HERO Sinister Necrom | yes | `monsters_2.gd:1094` (`loc != LOC_GRAVE or not can_hopt`) |
| 3708 | Heroic Challenger - Thousand Blades | no | `can_activate` has only the field clause (`monsters_2.gd:1313`) |
| 3901 | Ride of the Valkyries | no | `can_activate` handles the hand clause only (`custom_effects_spells.gd:925`); the GY banish clause has no branch |

Three have the branch, one is implemented elsewhere, seven have no branch. No cell was written for any of
these eleven. The table does not claim the seven are dead at runtime; it says the GY-activation path has no
branch that could reach their GY clause.

## The seven: is the clause implemented anywhere

The route table above answers a narrow question. This one answers the question that decides a card's fate:
does the clause have an implementation anywhere in the tree, a hook, a trigger, a continuous effect, or a
note that never fires. 3142 is the reason it has to be asked separately: no branch, and the card works.

| id | name | outcome | site or absence |
| --- | --- | --- | --- |
| 2620 | Neo Blue-Eyes Ultimate Dragon | NOT IMPLEMENTED | the only sites are the module's id list (`monsters_1.gd:18`), the name list `BLUE_EYES_IDS` (`custom_duel_ops.gd:68`, read only by the name matcher at `:1544`) and the fusion recipe (`extra_card_effects.gd:43`). The GY negate has no code at all |
| 3209 | Destiny HERO - Dreadnought Servant | NOT IMPLEMENTED | hand ignition only (`monsters_2.gd:1303`, `:1451`). The GY clause is a trigger on Special Summoning a Level 8 "Destiny HERO" and no hook reads 3209 |
| 3239 | Heroic Challenger - Morning Star | NOT IMPLEMENTED, named gap with a stated reason | `monsters_2.gd:825-829` says clause 3 needs a per-card negated-effects state the tree does not carry, the same missing primitive as 3251's Extra Deck restriction. The hand clause is all that exists (`:824`, `:872`, `:2363`) |
| 3408 | Heart of the Blue-Eyes | IMPLEMENTED AND REACHABLE | `custom_effects_horus.gd:702-730` (`on_opponent_summon`): Level 8+ or 3000+ ATK, card in GY, once per Duel, the Ankh flag. Wired for every summon at `custom_card_effects.gd:826`; the flag is set when 2608 resolves (`custom_card_effects.gd:513`, `custom_effects_spells.gd:790`, `:1671`). No cell covers clause 3: `bucket6_3408_heart.json` says "Clause (2) only" |
| 3618 | Evil HERO Vicious Claws | NOT IMPLEMENTED | hand clause only (`monsters_2.gd:780`, `:930`, `:2565`). No destroy hook reads 3618. The 3618 cells in `tests/card_text_cells.gd` are Arabic text cells, not effect cells |
| 3708 | Heroic Challenger - Thousand Blades | NOT IMPLEMENTED | field ignition only (`monsters_2.gd:1313`, `:1380`). No damage hook reads 3708 |
| 3901 | Ride of the Valkyries | NOT IMPLEMENTED | hand clause only (`custom_effects_spells.gd:925`, `:1034`). The GY banish clause has no site |

One implemented and reachable, six not implemented, none implemented-but-unreachable. The six are cards to
write, and 3239's is a primitive to build once for it and 3251 rather than a per-card patch. None of the
seven was run; this table is read from the code, and 3408 is the row that shows why a literal-id search is
not enough: its clause lives under the constant `HEART_BE`.

A stale fixture to settle before anyone quotes a cell: `_lane3_nohandler.json` carries a NOHANDLER 3901 cell
asserting the card has no code path, and `lane3_3901_ride_of_the_valkyries.json` measures it summoning from
the hand. One of the two is out of date. Neither was run here.

## 3181 propagated: a false positive became an id and a code branch

3181 Ojama Match is in `GY_ACT_IDS` and has a `CustomOjama` GRAVE branch, so a sentence heuristic's false
positive entered both the id list and a code branch. The branch is dead code that any presence scan reads as
"handled", which is the same defect the dead-card derivation exists to catch, one layer up: the scan proves
a site exists, the site proves nothing because the card cannot reach it.

## What this document does not claim

- No cell was written for any of these cards, and nothing has been measured against this class.
- Being in the class does not mean the engine lacks a handler. 3239, 3138, 3622 and 3646 are monsters whose
  GY clauses live in the monster modules, not in the spell/trap GY path; several are certainly handled.
- The two names in the row and the names in the pool dump disagree for 2653 and 2658 ("Boss" in the dump,
  "God" in the row). The ids are the identity; a name-based search misses these.
