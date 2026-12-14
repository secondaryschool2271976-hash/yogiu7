# Custom cards that cannot be done as written

Every card below was checked against its printed text. The parts listed as missing cannot be implemented
from the custom-effect layer in its current shape; the rest of each card works. Card ids are internal ids
from `game/assets/cards/extra_cards.json`.

## Blocked by the engine (the engine decides, the custom layer is only consulted for its own cards)

| Id | Card | What is missing | Why |
|---|---|---|---|
| 2790 | Lava Golem | "You cannot Normal Summon/Set the turn you Special Summon this card" | the summon gate only covers cards the custom layer owns |
| 2608 | Millennium Ankh | the no-Summon restriction | same |
| 2869 | Non Aggression Area | "your opponent cannot Summon or Set during their next turn" | same |
| 2507 | Ancient Chant | the second Tribute Summon | same |
| 2908 | Neko Mane King | ending the turn immediately | the turn structure belongs to the engine |
| 2843 | Timeater | skipping the opponent's next Main Phase 1 | same |
| 2666 | Thunderforce Attack | limiting how many monsters may attack | same |
| 2955 | Amazoness Archers | forcing the opponent's monsters to attack | same |
| 2626 | Reactor Slime | activating the Set card that turn | same |
| 2608 | Millennium Ankh | shuffling itself back into the Deck instead of the GY | where a resolved Spell goes is decided by the engine |
| 2930 | Kaiser Colosseum | the monster-count ceiling | the engine places monsters without asking |
| 3105 | Spatial Collapse | the five-card ceiling | same |
| 3051 | Precious Cards from Beyond | "using 2 or more Tributes" | the summon arrives as one event without a Tribute count |
| 2589 | Hamon, Lord of Striking Thunder | "only this monster can be attacked" | attack declaration has no hook for this |
| 2702 | Marauding Captain | Warriors cannot be attacked | same |
| 2993 | Guardian Kay'est | cannot be targeted for attacks | same |
| 2897 | Raregold Armor | redirecting the opponent's attacks | same |
| 2832 | Ordeal of a Traveler | the whole effect (it triggers on attack declaration) | same |
| 2610 | Millennium Revelation | Special Summoning Ra with Monster Reborn | Monster Reborn is a native card, its resolution never reaches the custom layer |

## Blocked by missing information or missing presentation

| Id | Card | What is missing | Why |
|---|---|---|---|
| 2603 | Marshmallon | the 1000 damage when attacked face-down | nothing records how a monster was positioned when the Damage Step began |
| 2651 | Spirit Reaper | destroying itself after being targeted | the state marks that something was targeted, not which card |
| 2753 | Convulsion of Nature | flipping the Decks face-up | presentation only, no hook |
| 2755 | Smoke Grenade of the Thief | the discard when it is destroyed while equipped | destruction of Spells and Traps is not reported to the custom layer |
| 2649 | Soul Crossing | one activation per turn | no per-turn activation counter exists |
| 2622 | Obliterate!!! Blaze | no other effects for the rest of the turn | same |
| 2577 | Fallen Paradise of the Sacred Beasts | the thrice-per-turn send-and-summon | needs a card-type choice plus three cards from two places |

## Blocked by missing player choice

| Id | Card | What is chosen for the player | Why |
|---|---|---|---|
| 2750 | Ominous Fortunetelling | the Monster/Spell/Trap call is rolled at random | there is no multi-option prompt |
| 2984 | Spellbook Organization | nothing, the top 3 stay in order | there is no way to reorder cards |

## Approximation worth knowing

| Id | Card | What is approximate |
|---|---|---|
| 2543 | Dark Magician Girl the Magician's Apprentice | it counts as "Dark Magician Girl" even when it was not Special Summoned by its own effect, because its id sits in the Dark Magician list unconditionally |

Everything else in the set of 643 custom cards matches its text. The full audit, including what was fixed
and how, is in `docs/custom-cards-audit.md`.

## The add16 package: documented as explicitly unsupported

This package adds the sixteen cards 3934-3949 (remapped: the three that collided with public main now sit at
3950-3952) plus the three Knights 3947-3949 that are Arcana Knight Joker's materials. Everything below is
**explicitly unsupported in this package**: the named clause is not implemented, and no cell here claims it is.
What is implemented for each card is measured in `RELEASE-CHECKLIST-19.md` at the lane root.

| Id | Card | Missing in this package |
|---|---|---|
| 3943 | Berserker Soul | the offer path for a Quick-Play from hand at the damage-step window, the discard-entire-hand cost, and the excavation loop. Only the committed-damage recorder (the gate's input) is in. |
| 3952 | Red-Eyes Dark Dragoon | everything except the fusion recipe: the ignition destroy-and-burn, "cannot be destroyed by card effects", "cannot be targeted", and the discard-to-negate. |
| 3935 | Phantom of Yubel | the contact Special Summon (parked candidate, not landed), the hand/GY source rules, the battle protection and the replacement effect. It is deliberately absent from the fusion table: its summon is contact, not Fusion. |
| 3944 | Arcana Knight Joker | the negation (discard a card of the same type). Only the three-material recipe is in. |
| 3934 | The Dark Magicians | the draw-and-Set clause. The destruction-triggered pair summon IS implemented and measured. |
| 3937 | Nightmare Pain | the two continuous sentences, and clause 3's damage redirect cannot be isolated in this card pool because the printed Yubel texts already redirect it. |
| 3938 | Opening of the Spirit Gates | the "monster that lists them" half of clause 1, and clause 3 (Level 10 -> Continuous Spell from the GY). |
| 3940 | Eternal Favorite | the summon-response lock. It cannot be measured at this layer: the harness defers the resolution, so no cell can read the window. |
| 3951 | Dark Cavalry | the negate-on-targeting. The ATK bonus and piercing ARE implemented and measured. |
| 3946 | Spell Canceller | the whole card. It was removed from the package: the only art available is the English face, which is not approved to ship, and a reachable half-card is worse than an absent one. **THE ART HALF OF THIS LINE IS STALE (2026-12-14):** the owner sent the Arabic face himself (DUDE-EN032, 84636823) in the 19-card Telegram batch, so `ad_84636823.webp` in arabic_cards.zip is now that face. What is still missing is the CODE: the continuous "neither player can activate Spell Cards" gate at every Spell choke point, and the "negate all Spell effects on the field" half, which needs the effects-negated reader below. |

### Two facts a reader needs for accuracy

**3951's HOOK_ONLY_IDS gap is older than the remap.** `tools/audit_custom_effects_ids.py` failed at the tip with
`MISSING [3934, 3951]`. Dark Cavalry's entry never existed under its old id either (3932): the miss predates the
3950-3952 remap and the remap only moved it to a new id. The fix is the hand-kept list, not the card code.

**The response lock is a named no-op, not a wired feature.** `CustomDuelOps.response_locked` is read at every
activation choke point, but nothing in the tree writes `response_lock_turn`. It is landed as a primitive so the
choke points are in place, and it is measured as a no-op: the activation cells behave exactly as before. Any card
that needs a real response lock still needs an engine-side window announcement.

### Two measures, side by side

The peer's project check (`tools/audit_custom_effects_ids.py` plus its own sweep) and this lane's 24 gameplay
fixtures measure different things. The fixtures need Godot and the data pack; the project check does not. A run
where the 24 are green and the project check is red is not a contradiction: it means a hand-kept list or a
documentation rule is out of date while the gameplay cells still measure what they claim.


## The 19-card staple batch (2026-12-14): what is built and what each unbuilt card is waiting for

Six cards are BUILT and measured only as far as a box without Godot allows (rows, handlers, art, cells written;
verdicts pending a run): 3970 Ash Blossom, 3972 Ghost Belle, 3973 Called by the Grave, 3974 Crossout Designator,
3975 Lightning Storm, 3976 Effect Veiler, 3977 Infinite Impermanence. The rest of the batch is here with the exact
facility each one needs, in engine terms.

| Card | What is missing | Why |
|---|---|---|
| 59438930 Ghost Ogre & Snow Rabbit | EXCLUDED BY THE OWNER'S DECISION (2026-12-14, «سيبها برا») - do not re-propose it | it is a PSYCHIC monster and this engine's race table is the classic 20 (`CardDB.TYPE_NAMES` / `TYPE_NAMES_AR` / `TYPE_NAMES_EN`, ids 1-20 plus 24). There is no race id a Psychic card can carry, printing it as another race is the same defect as the two wrong races of 2026-12-14, and he declined a 21st race. No art ships for it. |
| 24224830 Called by the Grave (the negation half) | "its effects are negated" for the BANISHED card | the effects-negated reader below answers for a monster in a ZONE. A banished card is in no zone, so the state needs a (player, pile, id) key, and a cid-only key would over-restrict other copies of the same name. The name lock IS implemented. |
| 10045474 Infinite Impermanence (the Set-before-activation half) | "also negate the effects of all other face-up Spell/Traps in the same column" | a Spell/Trap's effects being negated is a different reader from a monster's: the tree has per-card `spell_stat_blocked` / `trap_immune_at` tests and no general state. The monster half IS implemented. |
| 97268402 Effect Veiler (its window) | an engine offer for a hand card in a QUIET Main Phase | the engine's hand window is the chain window, so a Quick Effect whose timing is "during your opponent's Main Phase" is never offered by the engine. `CustomEffectsStaples.on_main_phase` opens that window itself from the phase tick, once per phase per player. That is an approximation worth knowing: the card is offered at the START of the Main Phase, not at any moment inside it. |
| 64599569 Chimeratech Overdragon | VARIABLE-MATERIAL fusion ("1 or more Machine monsters") plus ATK = 800 x materials and that many attacks | every recipe in `custom_fusion_*` takes a fixed material list; the only multi-attack precedent is Feather Shot (3282). Cyber Dragon 2531 IS in the pool, so the material exists. |
| 87116928 Chimeratech Megafleet Dragon | THE BOARD, not a recipe | its material is "1 or more monsters in the Extra Monster Zones", and this game has no Extra Monster Zone anywhere: the board is five zones and nothing in the tree models an EMZ. It is not fusion work and must not be scoped as fusion work. |
| 15693423 Evenly Matched | an own window at the end of the Battle Phase for a Trap in the HAND | the pattern exists (`CustomEffectsTraps.open_base_summon_window` opens its own), plus face-down banish across the opponent's whole board. Held rather than shipped as a Trap that is never offered. |
| 26984177 Walls of the Imperial Tomb | "this card's name becomes King's Sarcophagus while in the Field Zone" | no store for a card's name changing; `name_matches` reads ids and copy bindings. That clause is what its own support turns on. |
| 25311006 Triple Tactics Talent | "if your opponent activated a monster effect during your Main Phase this turn" | `note_activation` (duel_port_b.gd:219) counts activations but stores neither the phase nor the owner; both would have to be added there and read in the card's gate. |

### The effects-negated reader, and the one instrument gap it leaves

`CustomEffectsStaples.effects_negated_at(duel, p, z)` answers "are this monster's effects negated right now" from two
sources: the `effects_negated` zone flag that NEXT (3297) already writes and that nothing read, and a turn-stamped
`effects_negated_until` a card with an expiry writes. It is consulted at three sites - `CustomCardEffects.can_activate`
(every extra-pool card, both engines) and both port validators (`duel_port_h.gd` f551a40, `joey_port_y.gd` f59dd90)
so a base-set monster answers the same question as an extra-pool one.

The cell that would go RED if that reader were removed has to START with the flag already written, and this fixture
format had no scenario-level zone-flag setter: `zone_state` is a `panel_cpu` key and `set_pflags` covers player flags
only. THAT GAP IS CLOSED (2026-12-14): `set_zflags` now takes a list of `{p, z, flags}` entries, applies the adapter
flip like `set_pflags`, prints each mapping, and CHARGES A FAILURE on a malformed entry rather than dropping it
silently - the PF28 lesson. The red-when-removed twin and its control are the last two cells of
`zz_staples_negation.json`: a monster whose zone carries `effects_negated_until` is not offered its ignition, and the
same board without the flag is.


### The fixture shape that looks exactly like a dead card (2026-12-14, fourth time tonight)

A cell whose ctx names a responding card MUST carry `chain_cid`. Without it the card's own gate reads id 0, 0 is in
no curated list, and `can_activate` refuses before anything else is asked - so Ash Blossom and Ghost Belle read as
broken cards on a board that was correct. Both cells in `zz_staples_handtraps.json` now declare it, and both controls
declare the CLAIM's expectation with `expect_fail` rather than the card's correct answer with `expect_fail`: a control
that asserts the right answer and then demands the assertion fail is reported as "a control that PASSES proves
nothing", which is what happened to the first cuts of the Called by the Grave and Lightning Storm cells.

Two more of the same family, both fixed: a cell that opens a list or declare window (Called's target pick, Lightning
Storm's choose-one, Crossout's declaration) must answer it with `list_picks`, or the pump answers it and the run
refuses the cell R-AA; and Effect Veiler's red was its BOARD - the target test is `is_effect_monster` and the cell
had put a Normal monster (81) opposite it, so the card was never offered.


### A silent early return on a wrong index space reads exactly like a missing facility (2026-12-14)

The nastiest of the five fixture/code shapes this batch produced, because every other one produced a refusal the
harness named and this one produced nothing at all.

`CustomDuelOps.choose_pile_card` and `CustomDuelOps.find_pile_index_by_id` both answer a PILE index. `raw_id` takes a
CARD index. Called by the Grave's first cut passed the pile index to `raw_id`, read 0, and hit an `if gid2 <= 0:
return` before the banish - so the card was offered, activated, paid its cost, opened no window and did nothing, with
no guard and no refusal anywhere. The only signal in the whole run was "81 still in the Graveyard" in an after line,
which reads identically to a card whose effect the engine cannot express.

**Two index spaces one line apart is the defect; an early return that hides it is what makes it invisible.** Any card
that picks from a pile and then keys anything by card id has to convert once, in one place, and say so in a comment.
