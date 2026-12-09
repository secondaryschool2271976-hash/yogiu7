# Lane: spells, last third (2026-12-09)

## Scope and the exact range

Every spell card in the game = the original rows of the data pack (`common/db/cards.json`, `category == "spell"`) plus the
extra rows of `game/assets/cards/extra_cards.json` (`category == "spell"`). That is **197 original + 209 extra = 406 spell
cards**. Sorted by `internal_id` ascending and cut into thirds, the last third is index 270..405 of that list:

**range 2853 - 3915, 136 cards** (135 from `extra_cards.json` plus nothing from the base rows: the base spells stop at
1902, so the whole tail is extra-card territory).

Subtype per card is read from the card's own flag, not from its name: extras carry `subcategory`; base rows get
`(card_prop.bin[index] >> 17) & 7` (the same table `CardDB._fill_native_subcategory` uses). In this range:
normal 68, equip 23, quickplay 17, continuous 17, ritual 6, field 5.

## Environment (every number below belongs to this line)

- Godot `4.7.2.stable.official.ed1daf0bf` (github godotengine/godot-builds), run under `xvfb-run -a`, `--rendering-driver opengl3 --audio-driver Dummy`.
- Data pack `YU_GI_OH_DATA.pck`, 307,552,788 bytes; extracted 8,336 files; `common/bin/card_id.bin` md5 **00129527721aa4f71e1d8e5e519029f9** (the pack the README calls correct), `common/duel/yugi_image.bin` md5 e7c4a51257d1382cf6342e4c1aae3e8d.
- Harness md5 **3f29005bb0963558b7c32c1699f9b813**, 15,614 lines (the version NOTES section 11.10 measured).
- Tree: `notes/coin-call-hero-audit` @ `cd955421`, branch `lane-spells-3` cut from it.
- Run line: `xvfb-run -a GODOT --rendering-driver opengl3 --audio-driver Dummy --path game res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data --scenarios=res://tests/duel_harness/FILE.json --game=yugi`

## Handler census (code read, not a measurement)

| what | count |
|---|---|
| cards in range | 136 |
| in `CustomEffectsSpells.IDS` (so `handles()` returns true) | 126 |
| of those, with their own `can_activate`/`resolve` guard in `custom_effects_spells.gd` | 89 |
| of those, no guard there because the effect lives in a shared module (equip auras, field auras, ritual support) | 37 |
| **no reference to the id anywhere in `duel/core/*.gd`** | **8** |

The eight with no code at all: **3275 Bubble Blaster (equip), 3311 Reverse of Neos, 3901 Ride of the Valkyries,
3909 Valkyrie's Embrace, 3910 Mischief of the Time Goddess, 3911 Final Light, 3912 Nibelung's Treasure, 3913 Nibelung's Ring (equip)**.
3909-3913 are the Valkyrie rows NOTES section 4 already calls paper rows; 3275, 3311 and 3901 are new to this list.
A row with no handler is a card that does nothing when played; it is not "unmeasured".

Two shared paths worth naming, because a reader who greps the spells file will not see them: the six ritual spells of this
range (2904, 3018, 3047, 3053, 3083, 3611) are `ExtraCardEffects.EXTRA_RITUAL_SPELLS` and resolve through the shared ritual
machinery, and 17 of the equips are auras applied by `custom_duel_ops.gd` / `custom_card_effects.gd` / `extra_card_effects.gd`
(2879, 2897, 2924, 2950, 2964, 3011, 3016, 3052, 3079, 3081, 3082, 3096, 3217, 3279, 3287, 3294, 3312).

## What actually ran, and what a green here means

66 of the 136 cards have a cell that names them as `act.card` somewhere in the corpus, but **the four `sweep_*` files cover
88 of them and none of those cells activates anything** (README: "set-then-activate, and NONE of them activates anything").
Counting a sweep as coverage would be the exact mistake section 5 of NOTES warns about, so sweeps are excluded here.

In this session 47 cells were run across 5 files (2 batches of existing cells plus `dark_sanctuary.json` and the
field/equip batch). Verdicts below are the harness's own lines, not my reading of them.

| cell file | cells | result |
|---|---|---|
| batch 00 (existing cells for 2868, 2901, 2902, 2904, 2918, 2926) | 10 | 4 GREEN, 3 RED, 1 UNMEASURED, 2 RECORD |
| batch 01 (2926, 2958, 2984, 3096-adjacent, 3008) | 10 | 7 GREEN, 3 UNMEASURED |
| `dark_sanctuary.json` (3610) | 17 | 9 GREEN, 4 UNMEASURED, 3 RECORD, 0 RED |
| field/equip batch (3078, 3292, 3915) | 10 | 4 GREEN, 3 UNMEASURED, 1 RED (fixture), 1 RED (control doing its job) |

## Result table (136 cards)

WORKS = a green cell that asserts the card's own effect (or a clause of it) and, where the cell carries one, its control.
FAILS = a red that names the card. UNMEASURED = has a handler and no effect-level cell was run in this window (say why).
NO HANDLER = the id appears in no code path at all.

| internal_id | card | sub | in IDS | verdict | |
|---|---|---|---|---|---|
| 2853 | Reasoning | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2862 | Royal Tribute | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2863 | Terraforming | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2868 | Pyramid Energy | quickplay | yes | FAILS: probe_horus_immunity_routes.json: the +200 aura is missing on one monster - expected p0.atk.1 1200, got 1000. Cause not triaged |  |
| 2872 | Secret Pass to the Treasures | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2873 | Dark Designator | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2879 | Buster Rancher | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2880 | Dark Room of Nightmare | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2892 | Tribute Doll | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2893 | Emblem of Dragon Destroyer | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2896 | Gather Your Mind | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2897 | Raregold Armor | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2901 | Poison of the Old Man | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2902 | Combination Attack | quickplay | yes | UNMEASURED: c16_2902_*: PROMPT LEFT OPEN, the cells never answer the union prompt; the harness calls it unmeasured, not red |  |
| 2904 | White Dragon Ritual | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2918 | Double Spell | normal | yes | FAILS: p18_2918.json: the copied Field Spell did not draw 2 - expected p0.hand.count 7, got 6. Cause not triaged (cell vs card) |  |
| 2921 | Mega Ton Magical Cannon | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2924 | Metalsilver Armor | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2926 | Jar Robber | quickplay | yes | WORKS: negate_gates_5.json: negates a real chain link and draws 1; control GREEN |  |
| 2928 | Ante | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2929 | Mass Driver | continuous | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2930 | Kaiser Colosseum | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2934 | Frontline Base | continuous | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2948 | Senri Eye | continuous | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2949 | Kishido Spirit | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2950 | Big Bang Shot | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2956 | Continuous Destruction Punch | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2958 | My Body as a Shield | quickplay | yes | WORKS: negate_gates_4.json + negate_chain_entry_1.json: pays 1500 LP, negate destroys the named monster (2 arms GREEN) |  |
| 2961 | Dark Core | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2963 | Autonomous Action Unit | equip | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2964 | Demotion | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 2972 | Amazoness Spellcaster | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2977 | Diffusion Wave-Motion | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 2984 | Spellbook Organization | quickplay | yes | WORKS: kitab.json: the card the player names as top lands on top (GREEN); the auto-order arm is UNMEASURED |  |
| 2988 | A Deal with Dark Ruler | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3003 | Dragged Down into the Grave | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3004 | Non-Spellcasting Area | continuous | yes | UNMEASURED: fuhma3096.json uses 3004 only as the no-burn control for 3096; that proves it is not 3096, not that its own effect works |  |
| 3005 | Fairy of the Spring | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3008 | Twin Swords of Flashing Light - Tryce | equip | yes | WORKS: sw2_equips.json: equip -500 ATK and second attack (2 arms GREEN) |  |
| 3009 | Archfiend's Oath | continuous | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3010 | Cost Down | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3011 | Cestus of Dagla | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3013 | Spell Reproduction | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3016 | Gravity Axe - Grarl | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3017 | Falling Down | equip | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3018 | Incandescent Ordeal | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3043 | Different Dimension Gate | continuous | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3045 | Token Thanksgiving | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3047 | Shinato's Ark | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3050 | Mustering of the Dark Scorpions | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3051 | Precious Cards from Beyond | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3052 | Wicked-Breaking Flamberge - Baou | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3053 | Contract with the Abyss | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3054 | Butterfly Dagger - Elma | equip | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3055 | Checkmate | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3076 | Morale Boost | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3078 | Pandemonium | field | yes | UNMEASURED: bounceprobe/watchbear/terrain_sweep: only "bounce_zone can return a Field Spell to the hand" is GREEN, which is not its own effect; the terrain-13 claim is UNMEASURED |  |
| 3079 | Rod of the Mind's Eye | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3080 | Final Countdown | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3081 | Rod of Silence - Kay'est | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3082 | Shooting Star Bow - Ceal | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3083 | Contract with the Dark Master | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3091 | Yellow Luster Shield | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3095 | Ojama Delta Hurricane!! | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3096 | Fuhma Shuriken | equip | yes | WORKS: fuhma3096.json: destroyed face-up -> 700 to the opponent, other spell no burn, p1-owned -> p0 takes it (3 GREEN) |  |
| 3110 | Ultra Evolution Pill | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3111 | Multiplication of Ants | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3112 | Reload | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3114 | Primal Seed | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3117 | D.D. Designator | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3118 | Gryphon's Feather Duster | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3119 | Stumbling | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3120 | Heart of the Underdog | continuous | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3130 | Level Up! | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3132 | Red-Eyes Insight | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3134 | Cards of the Red Stone | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3135 | Inferno Fire Blast | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3137 | Return of the Dragon Lords | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3143 | Dark Factory of Mass Production | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3144 | Double Summon | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3155 | E - Emergency Call | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3156 | A Hero Lives | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3160 | Hero Heart | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3161 | Burst Return | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3162 | Fake Hero | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3170 | Fifth Hope | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3171 | HERO's Bond | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3176 | Red-Eyes Fusion | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3181 | Ojama Match | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3185 | Heroic Envoy | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3186 | Double Hero Attack | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3217 | Favorite Hero | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3236 | Skydive Scorcher | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3237 | Hero Mask | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3254 | Ojama Country | field | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3255 | Ojamagic | normal | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3274 | Rose Bud | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3275 | Bubble Blaster | equip | no | NO HANDLER: no reference to 3275 anywhere in duel/core |  |
| 3276 | Bubble Illusion | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3277 | Bubble Shuffle | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3279 | Cyclone Boomerang | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3282 | Feather Shot | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3284 | Generation Next | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3285 | Hero Flash!! | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3287 | Instant Neo Space | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3290 | Miracle Contact | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3292 | Neo Space | field | yes | WORKS: hero_sp_equips.json: lands in the Field Zone and gives Neos +500 (GREEN); its control is UNMEASURED |  |
| 3294 | Neos Force | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3295 | Neos Fusion | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3298 | O - Oversoul | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3299 | Parallel World Fusion | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3309 | R - Righteous Justice | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3311 | Reverse of Neos | quickplay | no | NO HANDLER: no reference to 3311 anywhere in duel/core |  |
| 3312 | Spark Blaster | equip | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3314 | Wrath of Neos | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3400 | King's Sarcophagus | continuous | no | UNMEASURED: handled outside the spells router (custom_effects_horus.gd, custom_duel_ops.gd, custom_card_effects.gd); no effect-level cell run |  |
| 3407 | The True Sun God | continuous | no | UNMEASURED: handled outside the spells router (custom_effects_horus.gd, custom_card_effects.gd); no effect-level cell run |  |
| 3506 | Legend of Heart | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3610 | Dark Sanctuary | field | yes | WORKS: dark_sanctuary.json: 9 GREEN (Destiny Board placement replaced, cannot be targeted for attacks, unaffected by custom effect and by native destroy, coin heads negates and halves), 4 arms UNMEASURED |  |
| 3611 | Rebirth of Nephthys | ritual | yes | UNMEASURED: in IDS (effect lives in a shared module); no effect-level cell run in this window |  |
| 3615 | H - Heated Heart | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3659 | Heroic Chance | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3691 | Legacy of a HERO | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3697 | Mask Change | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3698 | Mask Change II | quickplay | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3699 | Dark Calling | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3700 | Dark Fusion | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3900 | Monster Reincarnation | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3901 | Ride of the Valkyries | normal | no | NO HANDLER: no reference to 3901 anywhere in duel/core |  |
| 3902 | Rainbow Bridge Bifrost | normal | yes | UNMEASURED: in IDS; no effect-level cell run in this window |  |
| 3909 | Valkyrie's Embrace | normal | no | NO HANDLER: no reference to 3909 anywhere in duel/core |  |
| 3910 | Mischief of the Time Goddess | quickplay | no | NO HANDLER: no reference to 3910 anywhere in duel/core |  |
| 3911 | Final Light | normal | no | NO HANDLER: no reference to 3911 anywhere in duel/core |  |
| 3912 | Nibelung's Treasure | normal | **yes, added this window** | IMPLEMENTED; the condition clause is MEASURED GREEN (refuses with cards in hand), the equip+draw arm is UNMEASURED - no cell shape leaves one card alone in the hand | `lane3_3912_nibelungs_treasure.json` |
| 3913 | Nibelung's Ring | equip | no | NO HANDLER: no reference to 3913 anywhere in duel/core |  |
| 3915 | The Seal of Orichalcos | field | yes | WORKS: zz_orichalcos_once_per_duel.json: clause 4 destroys the Special-Summoned monsters and keeps the Normal Summoned one (GREEN + its red control GREEN) |  |

Counts: **WORKS 8, FAILS 2, UNMEASURED 118, NO HANDLER 8**.

## The reds, and which of them name a card

- **2918 Double Spell - RED.** `p18_2918.json`: `expected p0.hand.count == 7.0, got 6`. The copied Field Spell did not
  draw 2. Not triaged: the cell copies Fallen Paradise, and the draw is that card's, so the red can belong to either side.
  Do not read it as "Double Spell is broken" until the arm is split.
- **2868 Pyramid Energy - RED.** `probe_horus_immunity_routes.json`: `expected p0.atk.1 == 1200.0, got 1000`. The +200 aura
  did not reach one of the controller's monsters. The cell's subject is Horus immunity (2868 must NOT reach Horus LV6), so
  this red is at least as likely to be the aura's scope as the card's; not triaged.
- **3915 The Seal of Orichalcos, once-per-Duel arm - RED, and the red names the CELL.** The log says
  `UNKNOWN SCENARIO KEY 'opd_seed' ... no code reads it`, so the "use already spent" state was never set and the activation
  it claims should be refused was offered for a board that never had the flag. The card is not measured by that arm; the
  clause-4 arm on the same card is GREEN with a GREEN red-control.
- **2902 Combination Attack - UNMEASURED, not red.** Both cells end `PROMPT LEFT OPEN` on the union prompt (msg 196); the
  cells never declare the answer, so nothing after the prompt ran. The harness itself calls this unmeasured.

No card in this range produced a red whose cause I could pin to the card's own code in the time available. **No FAILS were
fixed**, because none was established as a card defect; "fixing" one of the two untriaged reds now would be guessing.

## Field and equip, the two categories asked for first

- Field (5): 3610 Dark Sanctuary **WORKS** on nine clauses (Destiny Board placement replaced, cannot be targeted for
  attacks, unaffected by a custom card effect, unaffected by native destroy, coin heads negates the attack and halves the
  damage); 3292 Neo Space **WORKS** (+500 to Neos); 3915 Seal of Orichalcos **WORKS** on clause 4, once-per-Duel clause
  unmeasured; 3078 Pandemonium **UNMEASURED** for its own effect (the only green is `bounce_zone` returning it to the hand,
  which is not its effect, and the terrain-13 claim is unmeasured); 3254 Ojama Country **UNMEASURED** (no effect-level cell;
  its aura is in `custom_duel_ops.gd:1128`).
- Equip (23): **3008 Tryce WORKS** (-500 ATK, second attack); **3096 Fuhma Shuriken WORKS** (destroyed face-up -> 700 to the
  opponent, three arms). The other 21 are **UNMEASURED**: 2879, 2897, 2924, 2950, 2963, 2964, 3275, 3279, 3287, 3294, 3312,
  3011, 3016, 3052, 3054, 3079, 3081, 3082, 3217, 3287, 3913. Note 3275 and 3913 are in the NO HANDLER list, so for them
  "unmeasured" would be too kind.

## What is left, in the order that pays

1. **Author cells for the 8 NO HANDLER cards** (one file, `can_activate` must come back false / the card must stay in hand
   and do nothing). That converts a code read into a measurement and is the cheapest win in this lane.
2. **The 21 unmeasured equips**: they are all one shape (equip, read the equipped monster's ATK/DEF or a flag), so one
   parameterised file of ~25 cells covers them; every cell needs its no-equip control in the same file.
3. **3254 Ojama Country and 3078 Pandemonium** - the two field spells with no effect-level cell.
4. **Triage 2918 and 2868** by splitting each arm, then either fix the card or fix the cell.
5. **The remaining ~90 normal/quickplay/continuous spells** need per-card boards; the sweep files must not be counted as
   coverage for any of them.

## Rule this lane followed

No card is called fixed or broken without a green (or red) cell produced in this environment, and a green without a control
is reported as a green, not as proof. Everything in the handler census is labelled a code read.

## Attempt to measure the eight NO HANDLER cards, and why it could not be scored

I wrote `_lane3_nohandler.json` (not committed: it produces no scorable verdict): eight cells, one per no-handler card,
`act {kind: activate, loc: hand}` with `expect_can: false` and the card still in hand, plus positive controls on the same
board shape.

Measured: the **2984 Spellbook Organization control is GREEN** (`can_activate: true`, the card leaves the hand), so the board
shape is valid and the hand slot is not the problem. The eight cells came back **UNMEASURED**, not GREEN: this harness will
not score an act it refused, so "the card cannot be activated" has no green form in the `activate` act. A first control
(2863 Terraforming) was RED for a different reason - `can_activate: false` on that board - which is the trap the rule about
controls exists for: without it the eight UNMEASURED cells would have read as proof.

So the eight stay a **code read**: no reference to the id in `duel/core/*.gd`. Turning that into a measurement needs either
an act that reports `can_activate` without attempting the activation, or `ids_census` extended to the extra-card router.
The second is cheaper: `ids_census` already reads the four effect files and their `IDS` arrays, and the eight ids are absent
from both, which is a code read it can print as a count.

## The eight NO HANDLER cards, one at a time

### 3275 Bubble Blaster (equip) - IMPLEMENTED AND MEASURED GREEN

Text in the pack: *"You can only equip this card to 'Elemental Hero Bubbleman'. Increase the ATK of the equipped monster by
800 points. If the equipped monster would be destroyed as a result of battle, destroy this card instead, and make the Battle
Damage to the controller of the equipped monster 0."*

Implemented, and only the clauses the text names: the id added to `CustomEffectsSpells.IDS` and to the equip arm of
`can_activate`/`resolve` (the same list 3279 and 3294 ride), the "only Bubbleman" restriction as a `_equip_target_pred` case
(`name_matches(..., "elemental hero bubbleman")`), and the +800 in both stat tables of `extra_card_effects.gd` (Core and Joey),
gated on the same name so the bonus cannot land on a monster the equip is not allowed to sit on. **Not implemented:** the
battle-destruction replacement and the 0 battle damage clause. They are a destruction-replacement hook and this card does not
have one; the doc says so rather than the card pretending to have it.

Cell `lane3_3275_bubble_blaster.json`, 2 cells, `EXIT code=0`:
- `GREEN` - Bubbleman (2556, 800) equipped from the hand reads **1600**, and the equip is in the S/T zone the run printed.
- `GREEN` - the control: same board, no Bubble Blaster, the same claim, `expect_fail` - it fails, so the +800 is the card's.

Still open on this card: the two clauses above, and the restriction arm has no green form (a refused activation is
UNMEASURED by this instrument, the same wall the negative-control file hit).

### 3275 re-measured on the trusted route (the one spells-1 trusts)

The hand-activation cell above leaves the target window unanswered, so the same card was run again on the route
`st_650_pair.json` uses: **Set from the hand, `next_turn n:2`, then activate on zone 5 with the cursor pick
(`pick_loc 0`, `pick_i 0`)**. Cell file `lane3_3275_setroute.json`, 2 cells, `EXIT code=0`. The harness's own lines:

```
ST_EQ eq0=0 link0=0 atk0=800 base0=800 gy_n=0        <- before the activation
ST_EQ eq0=1 link0=500 atk0=1600 base0=800 gy_n=0     <- after it: the equip is linked and the +800 is applied
ST_EQ eq0=0 link0=0 atk0=800 base0=800 gy_n=0        <- the control, same Set and same turn, no activation
```

- `GREEN` - Bubbleman 2556 reads **1600** with `eq0=1`, base still 800, and the equip sits in zone 5.
- `GREEN` - the control: the card is Set and the turn passes exactly as above, but the activation never happens, so the
  equip never links and the 1600 claim fails as it must (`eq0=0`, ATK 800).

**Both routes agree for this card, and the distinction is worth keeping:** 3275 is an extra-pool card whose equip arm is
custom code, so the custom layer writes the link itself and the hand shape happens to measure it; a native equip goes
through the engine's own designate window, which is the thing that cannot be answered, so the hand shape is a
non-measurement there. Same cell shape, different verdict, and the difference is the card's provenance, not the fixture.

### 3909 Valkyrie's Embrace - IMPLEMENTED AND MEASURED GREEN

Text: *"If all monsters you control are 'Valkyrie' monsters: Target 1 Attack Position 'Valkyrie' monster you control and 1
face-up monster your opponent controls; change your monster to Defense Position, and if you do, banish that opponent's
monster. You cannot Special Summon monsters the turn you activate this card, except 'Valkyrie' monsters. You can only
activate 1 'Valkyrie's Embrace' per turn."*

Implemented: id in `IDS`; `can_activate` case requiring every monster you control to be named "Valkyrie", at least one of
them face-up in Attack Position, a face-up monster on the opponent's side, and the once-per-turn slot
(`can_hopt`); `resolve` marks the slot and runs `_valkyrie_embrace_resolve`, which changes the position first and queues the
banish after it, so a refused position change cannot banish anything. One legal target on a side is applied, two or more ask.

Cell `lane3_3909_valkyries_embrace.json`, 2 cells, `EXIT code=0`:
- `GREEN` - Brunhilde (3906, Attack Position) turns to Defense (`p0.atkpos.0` false), the opponent's 81 leaves the field
  (`p1.banish.has:81` true), and 3906 stays on the field.
- `GREEN` - the control: same board, no Valkyrie's Embrace, the same claim - it fails.

**Named gap:** the "you cannot Special Summon except Valkyrie monsters this turn" clause is not implemented; there is no
per-turn summon lock of that shape wired for a spell here, and the card does not pretend to have one.

### 3911 Final Light - IMPLEMENTED AND MEASURED GREEN

Text: *"Pay LP in multiples of 1000, then target 1 'Valkyrie' monster in your GY with a different name for every 1000 LP
paid; Special Summon them, then your opponent can Special Summon monsters with 2000 or less ATK from their GY, up to the
number of monsters you Special Summoned by this effect. You can only activate 1 'Final Light' per turn."*

Implemented: id in `IDS`; `can_activate` requires the once-per-turn slot, at least 1000 LP to pay, and one differently-named
"Valkyrie" in the GY; `resolve` pays 1000 per name, capped by the names available and by the free monster zones, and
Special Summons them from the GY.

Cell `lane3_3911_final_light.json`, 2 cells, `EXIT code=0`:
- `GREEN` - Brunhilde (3906) and Sechste (3903) in the GY with 8000 LP: LP reads **6000**, both arrive on the field, and
  neither is in the GY any more.
- `GREEN` - the control: same board, no Final Light, the 6000 claim fails.

**Named gap:** the opponent's optional Special Summon out of their own GY is not implemented.

### 3901 Ride of the Valkyries - IMPLEMENTED (first clause) AND MEASURED GREEN

Text: *"Special Summon any number of 'Valkyrie' monsters with different names from your hand. If you Special Summoned 3 or
more monsters with this effect, you take no battle damage until the end of the next turn. During the End Phase of the turn
you activated this card, shuffle all monsters you control into the Deck. You can banish this card from your GY; add 1
'Mischief of the Time Goddess' from your Deck to your hand."*

Implemented: id in `IDS`; `can_activate` needs a differently-named "Valkyrie" in the hand and a free monster zone; `resolve`
Special Summons every differently-named one from the hand, and when three or more arrive it sets
`no_battle_damage_turn` for the current turn.

Cell `lane3_3901_ride_of_the_valkyries.json`, 2 cells, `EXIT code=0`:
- `GREEN` - three names in hand (Brunhilde 3906, Sechste 3903, Erste 3905): all three leave the hand and land at zones
  0/1/2 with the run's own values (`3906@1800`, `3903@0`, `3905@1600`).
- `GREEN` - the control: same hand, no Ride of the Valkyries, the card stays in hand.

Two things the first attempt taught, kept because they are cell errors and not card findings: the act was refused pre-flight
because **3901 itself was not declared in the hand** (an act on a card that is not in the pile stops before it does
anything), and my `p0.grave.count == 0` claim was wrong - the activated card does reach the GY, so the claim was dropped
rather than explained away.

**Named gaps:** the text says "any number", and this offers no subset choice; the no-battle-damage clause covers this turn
only, not "the end of the next turn"; the End Phase shuffle of every monster you control and the GY effect that adds
"Mischief of the Time Goddess" are not implemented.

## Where the eight stand (end of this window)

| card | state |
|---|---|
| 3275 Bubble Blaster | **implemented, GREEN on both routes** (+800 to Bubbleman only); battle-destruction and 0-damage clauses named as gaps |
| 3909 Valkyrie's Embrace | **implemented, GREEN** (all-Valkyrie + Attack Position gate, position change then banish, once per turn); summon-lock clause named |
| 3911 Final Light | **implemented, GREEN** (pay 1000 per differently-named Valkyrie in the GY, capped by LP and free zones); opponent's own Special Summon named |
| 3901 Ride of the Valkyries | **implemented (first clause), GREEN** (summons the differently-named Valkyries from the hand); subset choice, next-turn damage half, End Phase shuffle and GY effect named |
| 3913 Nibelung's Ring | not implemented. Four restriction clauses plus a Draw Phase replacement; the instrument cannot see a native monster's attack restriction (`pN.canatk` reads the custom predicate only), so the honest cell shape for it is not obvious yet |
| 3912 Nibelung's Treasure | **implemented** (`_nibelung_treasure_resolve`, `_free_st_zone`, can_activate gate). Condition clause MEASURED GREEN; equip+draw arm UNMEASURED (below) |
| 3311 Reverse of Neos | not implemented. Needs a "when a face-up Neos Fusion you control is destroyed" trigger, which is a destruction hook, not a card branch |
| 3910 Mischief of the Time Goddess | not implemented, and deliberately last: it skips to the start of the next turn's Battle Phase, and NOTES section 5 records that area as fragile |

Four of the eight are no longer cards that do nothing, each with a green cell and a control. The other four are unmeasured
rather than guessed at, and each names the specific thing that stops it.

### 3912 Nibelung's Treasure - IMPLEMENTED, condition MEASURED GREEN, equip+draw arm UNMEASURED

Text (pack): "If you have no other cards in your hand: Equip 1 'Nibelung's Ring' directly from your Deck to 1 monster
your opponent controls, then draw until you have 3 cards in your hand. You cannot Special Summon during the turn you
activate this card. You can only activate 1 'Nibelung's Treasure' per turn."

Code added in `duel/core/custom_effects_spells.gd`: IDS entry, a `can_activate` arm (HOPT, exactly one card in the
hand, 3913 still in the Deck, a free opponent S/T zone, a face-up opponent monster) and `_nibelung_treasure_resolve`
(`set_st_from_pile` from the Deck into the opponent's S/T zone, `link_equip` to the opponent's monster, then `draw`
until the hand holds 3). The Special Summon lock is not implemented: nothing in this engine's custom layer can refuse
a later Special Summon, so that clause is a documented gap, not a behaviour I invented.

MEASURED, cell `3912 gate refuses with other cards in hand` - GREEN, and the harness printed the refusal itself:

    can_activate: false
      .. act REFUSED (can_activate=false): reading the expect against the refused board
    == CELL '3912 ...' GREEN (failure_events+0 guards+0 asserted+1)

That green covers the printed condition only. The equip-and-draw arm is UNMEASURED, and the reason is a fixture
limit I probed rather than guessed: the opening deal draws 5 fillers into every hand, and with `deck_only` it draws
the whole fixture deck (probe `_lane3_probe3912.json`: hand `[3912, 40, 40, 3913]` after declaring one hand card and a
three-card deck). `clear_hand` empties the hand at act time and takes 3912 with it (duel_harness.gd:3990-3996 discards
until the pile is empty; the declared `hand` is placed earlier, at 1441). So no existing key leaves exactly one card
in the hand with 3913 still in the Deck, and the arm stays unmeasured rather than being measured on a board the card
would refuse.

### 3913 Nibelung's Ring - IMPLEMENTED, equip measured GREEN, attack clause UNMEASURED

Text (pack): "The equipped monster cannot attack, be Tributed, change its battle position, or activate its effect(s).
During your Draw Phase, draw 2 cards instead of conducting your normal draw. If a Monster Card(s) is drawn by this
effect, you must discard 1 of them."

Code: 3913 joins the custom IDS list and the equip can_activate/resolve switch, and `_equip_target_pred` now reverses
the side rule for it (the Ring equips a monster the OPPONENT controls, where every other custom equip takes the
controller's side). `apply_equip_flags` sets `cannot_attack`, `cannot_pos` and `cannot_tribute` on the equipped
monster's zone, and the attack legality port already consults `CustomCardEffects.can_attack` (duel_port_e.gd:794), so
the flags are read by the engine's own gate rather than by a custom predicate alone.

MEASURED, cell `3913 activated from hand` - GREEN, with its control GREEN (the control's claim fails as intended):

    expect p0.field.5 == 3913, p1.field.0 == 81   -> both hold
    CONTROL (no Ring): the same claim fails as intended

Not measured, and named rather than implied:
- The attack restriction, and this is the difference between a measured restriction and a claim: the three flags are
  read by the ENGINE'S OWN attack legality gate (duel_port_e.gd:794 calls `CustomCardEffects.can_attack` before the
  engine answers "may this monster attack"), not by a custom predicate the harness merely reports. So the refusal is
  real when it is driven; what is missing is the drive, not the mechanism. Why it waits: the equip link in this cell is
  made by code across the two sides, `preequip` can only link an equip to a monster on the SAME side (harness 3612:
  `link_equip(eng, pep, pe_eq, pep, tgt)`), and a cell gets one act, so no cell can both make the link and declare the
  attack. The instrument agent has been asked for a `preequip` that takes a target player; traps-1 needs the same
  shape. This cell stays labelled with that reason until it lands.
- The draw-phase clause (draw 2 cards instead of the normal draw, then discard 1 of the drawn monsters) is a
  DOCUMENTED GAP, with the reason: the custom layer has no Draw Phase hook to replace the normal draw with a draw-2
  and a conditional discard, so the clause is not implemented rather than approximated by something the text does not
  name.

## Harness defect fixed on this branch: `opd_seed` was read but not declared (the 3915 arm's UNKNOWN SCENARIO KEY)

The 3915 arm died with `UNKNOWN SCENARIO KEY 'opd_seed'`. The key is not missing from the harness: `duel_harness.gd`
reads it at 4026-4033, and `zz_orichalcos_once_per_duel.json` uses it. What was missing is the word in the
`KNOWN_KEYS` allowlist, so the unknown-key guard rejected a key the file below it implements. One-word fix in
`KNOWN_KEYS` (`"hopt_seed", "opd_seed",`), and the same fixture that carries the key now runs with no unknown-key
line at all - its remaining UNMEASURED cell is that fixture's own business, not a refusal of the key.

That is a class worth naming: a fixture can be red because the allowlist and the reader disagree, and the error text
("UNKNOWN SCENARIO KEY") points at the cell rather than at the allowlist.

### 3311 Reverse of Neos - IMPLEMENTED AND MEASURED GREEN (fifth of the eight)

Text (pack): "Activate only when a face-up 'Neos' Fusion Monster you control is destroyed. Special Summon 1 'Elemental
Hero Neos' from your Deck in Attack Position. It gains 1000 ATK and is destroyed during the End Phase of this turn."

Code: `CustomCardEffects.on_destroyed` now hands the destruction event to the Spell layer
(`CustomEffectsSpells.on_monster_destroyed`), which fires only when the destroyed card is a Fusion Monster whose name
carries "Neos", sends 3311 from the hand to the Graveyard as the cost of its own activation, and Special Summons
Elemental HERO Neos (2561) from the Deck with `base_atk + 1000`. No new instrument was needed: the harness `destroy`
step op fires the destroyed/sent-to-GY triggers, and `send_gy` stays silent, which is exactly the pair the cell needs.

MEASURED, cell `lane3_3311_reverse_of_neos.json`, both cells GREEN:

    ST_NATIVE destroy z=0 -> P0 ... field={ 1: "2561@3500" } gy=[3311, 3221] ...
    CELL '3311 ... Neos is Special Summoned ... 3500' GREEN (asserted+3: p0.field.1 == 2561, p0.atk.1 == 3500, p0.grave.has:3311)
    CELL 'CONTROL 3311: the destroyed monster is NOT a Neos Fusion Monster' GREEN (its claim fails as intended)

The Summon landed in zone 1, not zone 0, so the zone in the claim comes from the run's own board line and not from the
declaration. Still open on this card: "is destroyed during the End Phase of this turn" is not implemented - the custom
layer has no End Phase hook for it - so it is a documented gap.

### 3910 Mischief of the Time Goddess - NOT IMPLEMENTED, documented limitation (the phase machine cannot hold it)

Text (pack): "Neither player can activate cards or effects in response to this card's activation. Cannot be activated as
Chain Link 2 or higher. At the end of your Battle Phase, if all monsters you control are 'Valkyrie' monsters (min. 1):
Send this card to the GY, also, immediately after this effect resolves, skip to the start of the Battle Phase of your
next turn. If you do, you cannot activate 'Mischief of the Time Goddess' until the end of that turn."

The whole card is the jump. What the engine offers, read rather than assumed:
- Per-phase skips exist as per-player flags keyed by turn number: `skip_dp_turn` / `skip_draw_phases` (consumed in
  `_prepare_draw_phase`, custom_card_effects.gd:1455-1461, with `_reconcile_skipped_draw` undoing the engine's own
  draw), `skip_bp_turn` (duel_port_m.gd:197) and `skip_mp1_turn` (joey_port_s.gd:189).
- There is no Standby Phase skip flag anywhere in duel/core, and nothing in the custom layer can make a turn START at a
  later phase: the flags skip a phase the machine was going to run, they do not move the machine's entry point.

So "skip to the start of the Battle Phase of your next turn" cannot be expressed: with the flags available a next turn
would still run its Standby Phase, and there is no route to enter it at the Battle Phase. I did not implement a
half-version (skip DP + MP1 only) because a card that silently does most of its text is the failure mode this lane
exists to find. Left unimplemented and named, per the instruction to document rather than force it.

Not measured, therefore: any cell. The card has no handler and no cell, and it stays in the NO HANDLER column.

## 2918 Double Spell - the red split into cell defects and one card-side question

The census red was `expected p0.hand.count == 7.0, got 6`. Split, and the split went mostly the cell's way:

1. CELL DEFECT, arithmetic. 7 ignored the card's own cost. The hand is 5 dealt fillers + 2 declared (2918, 2901) - 1
   discarded as the cost + 2 drawn by the copied Spell, so the number the old cell wanted could never be right.
2. CELL DEFECT, the cost pick was never the player's. The activation opens "Choose the Spell to discard" and the cell
   declared no answer, so the ENGINE picked. Declaring `list_picks` and `declare_picks` with the same row (per the
   traps-2 note) makes the choice the player's, and the cell that claims the discarded card is 2901 - not Double Spell
   itself - is now GREEN.
3. CELL DEFECT, a claim the card's own resolution contradicts. The old cell asserted `p0.grave.has:2918 == false`.
   Double Spell resolves and then goes to the Graveyard like any Normal Spell, so that claim was wrong by construction.
   Replaced with `p0.grave.has:2901 == true`.

Three of the four cells in `p18_2918.json` are GREEN now: the cost is the player's pick, the picked card is the one in
the GY, and with no Spell in the opponent's GY the card refuses to activate.

One cell stays RED and it is NOT the cell's arithmetic any more: the copied Field Spell does not draw. Fallen Paradise
(2576) is custom-handled (custom_effects_spells.gd:1478) and its draw 2 is optional (`can_opt` / `mark_opt`), and the
harness reports my declared Yes as UNUSED - the optional draw is never asked, so the copied effect is not reaching
2576's handler on this route. Fallen Paradise's own condition is met (2624 is Raviel, one of its four names), so this is
not a board problem. Attributed to the copy route in 2918's handler (`handles(g_cid)` then `resolve(...)` from the
field), not yet to a line of code - so the card stays FAILS with that cause named, not "fixed".

Unmeasured: whether a copied Spell that is NOT custom-handled does anything at all, since the copy path only calls
`resolve` when `handles(g_cid)`.

## 2868 Pyramid Energy - the red was a CELL defect, the card is GREEN with a control

The census red was `expected p0.atk.1 == 1200.0, got 1000`, and the cause is the mode prompt. Pyramid Energy's text
offers a choice ("increase ATK by 200" or "increase DEF by 500"), and the cell that produced the red declared no answer,
so the choice was never the player's and no buff landed. With an answer declared the card does exactly what its text
says, including the immunity direction that cell was built to test:

    CELL '2868 Pyramid Energy, ATK mode ...' GREEN (asserted+2: p0.atk.0 == 2300, p0.atk.1 == 1200)
    CELL 'CONTROL 2868 absent: the same board must keep 2555 at 1000' GREEN (claim fails as intended)

2592 Horus LV6, unaffected by Spell effects, stays at 2300 while the non-immune 2555 goes 1000 -> 1200, so the guard is
per-monster and not a blanket refusal. Caveat worth keeping: the harness reports `list_picks` and `declare_picks` as
UNUSED for this cell (no list window opened), so the ATK mode came from the card's own default and the mode CHOICE is
not measured here - the numbers are.

## The copy route in 2918, as its own finding

`custom_effects_spells.gd`, the 2918 resolve block (the `ds_use` closure around 2296-2314): the copied Spell is put on
your field with `set_st_from_pile`, then its effect runs only

    if handles(g_cid):
        resolve(duel, p, g_cid, CustomDuelOps.LOC_FIELD_ST, rz, ctx)

so a copied Spell the custom layer does not handle (`handles(cid)` is false) is placed on the field and then does
nothing: no effect, then the card is sent to the Graveyard. That is a silent "the card took nothing" for exactly the
class this lane exists to find.

Measured: 2918 with Fallen Paradise (2576, handled) does not fire its optional draw - my declared Yes is reported UNUSED,
so the copy never reaches 2576's handler on this route. Two candidate causes and neither is proven yet: the copy passes
`ctx` from Double Spell's own activation (so a copied effect that reads its own `ctx` sees the wrong card), or the
optional-effect store (`can_opt`/`mark_opt`) is keyed on the copied card's field zone and refuses. Not fixed tonight:
the rule is not to change card code until the red is attributed, and this one needs one more measurement.

Pool enumeration: I can only name 2918 as measured. A text search of the two card sources I can read
(`common/db/cards.json`, `assets/cards/extra_cards.json`) does not even return 2918's own text, so a "copy" search over
them cannot be trusted to be complete, and the honest statement is that the affected copy cards beyond 2918 are
UNMEASURED rather than that 2918 is the only one.

## The parameterised equip file: 10 equips, 20 cells, all green with their controls

The lane range holds 23 Equip Spells (`subtype == equip` in the census, not the 21 the brief expected). Ten of them have
a stat change that is unambiguous on activation, so they get one parameterised green cell and one red control each, in
`lane3_equips_a.json` and `lane3_equips_b.json`. Every cell GREEN, every control GREEN (its claim fails as intended):

| card | target | printed effect | measured |
| --- | --- | --- | --- |
| 2950 Big Bang Shot | 37 Gaia 2300 | +400 ATK | 2300 -> 2700 |
| 3011 Cestus of Dagla | 794 Dunames (Fairy) 1800 | equip only to a Fairy, +500 ATK | 1800 -> 2300 |
| 3016 Gravity Axe - Grarl | 37 Gaia 2300 | +500 ATK | 2300 -> 2800 |
| 3054 Butterfly Dagger - Elma | 37 Gaia 2300 | +300 ATK | 2300 -> 2600 |
| 3081 Rod of Silence - Kay'est | 1 Mystical Elf 2000 DEF | +500 DEF | 2000 -> 2500 |
| 3082 Shooting Star Bow - Ceal | 37 Gaia 2300 | -1000 ATK | 2300 -> 1300 |
| 3096 Fuhma Shuriken | 468 Armed Ninja 300 | equip only to a Ninja, +700 ATK | 300 -> 1000 |
| 3275 Bubble Blaster | 2556 Bubbleman 800 | only Bubbleman, +800 ATK | 800 -> 1600 |
| 3279 Cyclone Boomerang | 2570 Wildheart 1500 | only Wildheart, +500 ATK | 1500 -> 2000 |
| 3294 Neos Force | 2561 Neos 2500 | only Neos, +800 ATK | 2500 -> 3300 |

Each cell declares one monster on the board, so the activation's target pick is not a choice and the designate-first
trap cannot bite. 3008 Tryce was already measured in `sw2_equips.json` and is not repeated.

The other thirteen equips are NOT in this file, with the reason each needs a different shape:
- 3008 Tryce (already covered in sw2_equips), 3052 Flamberge: a discard as the cost, so the cell needs the pick declared.
- 2879 Buster Rancher: its +2500 only exists during damage calculation against an Attack Position monster.
- 2897 Raregold Armor, 2924 Metalsilver Armor: they restrict what the OPPONENT may do, so they need an opponent-side
  drive (the same cross-side instrument gap as 3913's attack clause).
- 2963 Autonomous Action Unit: Summons from the opponent's GY and equips the Summoned monster.
- 2964 Demotion: changes Level by 2, not a stat.
- 3017 Falling Down: takes control of the opponent's monster.
- 3079 Rod of the Mind's Eye: changes battle damage to a fixed 1000, so it needs a battle.
- 3217 Favorite Hero: conditional on a Field Zone card, and it grants ATK equal to original DEF.
- 3287 Instant Neo Space: no stat change (it removes the End Phase shuffle).
- 3312 Spark Blaster: a position change, not a stat.
- 3913 Nibelung's Ring: measured separately above (equip green, attack clause waiting on the cross-side fixture).

## 3254 Ojama Country and 3078 Pandemonium (the last two on the list)

3254 Ojama Country - MEASURED GREEN, with a control. Cell `lane3_3254_3078_fields.json`: Ojama Yellow 3177 (0/1000) and
Mystical Elf 1 (800/2000) on my field, the card activated from the hand.

    expect p0.atk.1 == 2000, p0.def.1 == 800, p0.atk.0 == 1000, p0.def.0 == 0  -> all hold (asserted+4)
    CONTROL (no Ojama Country): p0.atk.1 stays 800, so the swap claim fails as intended

The swap is unmistakable in both directions because the two monsters have their stats the opposite way round. The
card's other clause (send an Ojama card to the GY to Summon an Ojama from the GY) is a once-per-turn activated effect
that needs its own cell; not measured here.

3078 Pandemonium - trigger CONFIRMED, add-to-hand UNMEASURED (fixture limit), control scored. With Pandemonium face-up
in the Field Zone and Skull Archfiend of Lightning 3048 destroyed by a card effect, the card fires and asks its own
question:

    { "literal": "Activate the effect of Pandemonium?", "buttons": 2 }

so the trigger path is live. But the harness consumes that answer at cell end ("WINDOW ANSWERED AT CELL END ... consumed
by the end-of-cell pump, not by the act"), so `p0.hand.has:3035` cannot be asserted inside the act with this fixture.
The cell is `record_only` with that reason quoted, never a pass. The absence direction IS scored: with no Pandemonium on
the field the same destruction adds nothing, and that control is GREEN.

Two notes from the same runs: Pandemonium's first clause held in passing (with it face-up the Archfiend's Standby
payment did not happen, LP stayed 8000, where the same board without it went to 7500), which is a second clause worth
its own cell; and declaring a Field Spell with `"c": 1` puts it on the field FACE-DOWN (`10: "3078(fd)"`), which silently
disables every trigger that needs it face-up. Declare it with no `c` flag.

## RULE (fixture, will silently cost a verdict): in an S/T or Field zone, the face-up bit is set only at `c == 0`

A card declared in a Spell/Trap or Field zone with `"c": 1` is placed FACE-DOWN. The run prints it as `10: "3078(fd)"`
and every trigger that needs the card face-up is dead, with no error and no warning: the cell then reads as "the card
did nothing". Declare such a card with no `c` flag (or `c: 0`). This lane lost a 3078 attempt to it; the instrument
lane reports the same fact from the other side, so it is worth assuming it has cost other lanes verdicts they never saw.

## RULE (provenance, decides whether a hand-activation cell can measure anything)

Hand activation of an Equip Spell resolves IF AND ONLY IF the card is in the custom equip switch in
`custom_effects_spells.gd` (the `2729, 2755, 2756, ...` list at line 830). Those cards resolve the activation
themselves and write the equip link, so a hand-activation cell measures the card: this lane has ten of them green with
their controls (2950, 3011, 3016, 3054, 3081, 3082, 3096, 3275, 3279, 3294).

A card OUTSIDE that list (303 Axe of Despair, 2963 Autonomous Action Unit, 3017 Falling Down) hands its activation to the
engine's own designate window, which cannot be answered from a cell: the run prints no after-state, the card never
reaches the GY and nothing moves. Do not read that as the card doing nothing. Use `preequip` for those where the subject
is the equip's EFFECT, or name the gap.

## The remaining equips: three more measured green, the rest named

3052 Wicked-Breaking Flamberge - Baou, MEASURED GREEN with a control (`lane3_3052_flamberge.json`): the discard is the
player's pick (2901 lands in my GY) and Gaia goes 2300 -> 2800, +500 ATK. Control without the card: 2300.

2964 Demotion, MEASURED GREEN with a control (`lane3_2964_3217.json`): Gaia's Level 7 -> 5, the printed "by 2 Levels".
Control without the card: Level stays 7.

3217 Favorite Hero, MEASURED GREEN with a control (same file): Neos (Level 7 HERO, 2500/2000) with a face-up card in my
Field Zone goes 2500 -> 4500, the printed "gains ATK equal to its original DEF". Control without the card: 2500.

3079 Rod of the Mind's Eye, MEASURED GREEN with a control - and the first attempt at it was wrong in an instructive way.
Declaring `{"kind":"attack_declare"}` with no Battle Phase reachable left both cells reading `p1.lp == 8000`: the attack
never resolved, and the cell would have blamed the card. The measured shape is the battle recipe from the
lane-hero-audit-25-34 doc: `st_native` steps with two `next_turn` advances, then the engine's own attack op with
`dlg_ans: 1`, and the claim on the `next_turn` after the attack. On that drive:

    ST_NATIVE attack result lp0=8000 lp1=7000 ... p1field0=0        (Rod linked: 2300 damage becomes exactly 1000)
    ST_NATIVE attack result lp0=8000 lp1=5700 ... p1field0=0        (CONTROL, Rod unlinked: the full 2300)
    CELL '3079 ...' GREEN (asserted+2)   CELL 'CONTROL 3079 unlinked ...' GREEN

Both cells assert the same `p1.lp == 7000`, so the pair is a real two-sided proof: the Rod changes the damage and
nothing else does.

Still unmeasured, with the shape each needs (unchanged from the parameterised-file section): 2879 Buster Rancher
(damage calculation), 2897 Raregold Armor and 2924 Metalsilver Armor (they restrict the OPPONENT, so they need the
cross-side drive), 2963 Autonomous Action Unit and 3017 Falling Down (outside the custom equip switch, so their
activation goes to the engine's designate window; preequip cannot start a link across sides), 3287 Instant Neo Space
(no stat change; the clause is about the End Phase shuffle), 3312 Spark Blaster (its effect changes a battle position
during a Main Phase, which is a second act the cell cannot take).

## 3078 Pandemonium, second clause: the Standby LP payment - MEASURED GREEN with a control

`lane3_3078_pandemonium_lp.json`, both cells GREEN:

    with Pandemonium face-up in the Field Zone:  p0.lp stays 8000   (asserted+2)
    CONTROL without it:                          p0.lp goes to 7500  (the claim fails as intended)

So the printed "neither player has to pay LP during the Standby Phase for Archfiend monsters" holds, proved by the pair.
Caveat the harness printed itself: the `next_turn` step lands after the M1 phase byte without passing a real phase
transition ("use engine_standby when a per-phase effect must actually run"), so the pair proves the PAYMENT difference
and not the phase route; a cell built on `engine_standby` would be the stronger form.

## 2963 Autonomous Action Unit - UNMEASURED, one line

2963 is outside the custom equip switch, so its activation goes to the engine's own designate window, which a cell
cannot answer (same class as 303). Its effect Summons from the OPPONENT's Graveyard and then equips the Summoned monster,
which is a cross-side link, and `preequip` can only link a card to a monster on the same side (harness 3612). No route on
this tree, so it stays unmeasured with the reason named rather than with a red that blames the card.

### The copy route: it is the ROUTE, not the handler (measured, one step left)

Probe `lane3_probe2576_direct.json`: Fallen Paradise (2576) activated DIRECTLY from the hand with Raviel on my field draws
its 2 cards - hand goes 6 -> 7 and the card sits in the Field Zone (`10: "2576"`), GREEN. So the 2576 handler and its
guards work when the card activates itself.

What that rules out, by code read: `handles(2576)` is TRUE (2576 is in `IDS`, 206 entries), and the handler's first
guard accepts `LOC_FIELD_ST` as well as `LOC_FIELD_SPELL`, so the copy does reach `resolve(duel, p, 2576, LOC_FIELD_ST,
rz, ctx)`.

What is left, and it is a property of what the copy passes rather than of the copied card: `ds_use` puts the copied Spell
on the field with `set_st_from_pile(duel, opp, LOC_GRAVE, gi, p, true)`, which returns a normal Spell/Trap zone (5-9),
where a Field Spell's own activation puts it in zone 10; and it passes Double Spell's own `ctx`. One cell decides which:
copy a Field Spell whose handler reads its zone, and read the zone the copy lands in from the board line.

So: copy route, not the card. Named cause, one measurement short, not touched in the tree.

## CORRECTION: 2918's copy route WORKS - the two earlier sections about it were wrong, and the arithmetic was mine

The two sections above ("The copy route in 2918, as its own finding" and "The copy route: it is the ROUTE, not the
handler") are WRONG and are kept only so nobody re-derives them. The card works. I had the hand arithmetic wrong twice,
and I read a hand count instead of the deck.

The board line, from the run that now passes:

    before: P0 hand=[2918, 2901, 2521, 2522, 2521, 2522] deck=37 ... P1 gy=[2576]
    after:  P0 hand=[2521, 2522, 2521, 2522, 2522, 2521] deck=35 gy=[2901, 2576, 2918]

Hand starts at 6. The activation moves 2918 to the field and the cost discards 2901, so 6 -> 4. The copied Fallen
Paradise then draws 2, so 4 -> 6, and the deck goes 37 -> 35, which is the two draws visible in a pile that filler cannot
fake. The copy goes to MY Graveyard, as the code intends.

So the census red `expected p0.hand.count == 7.0, got 6` was a cell defect all the way down: 7 ignored the two cards
that leave the hand, and my "corrected" 8 counted the draws without counting the activation and the cost. The right
number was 6 and it was there in the first run.

Cell `p18_2918.json` is now four for four: the copy draws (hand.count 6, grave.has:2576, both asserted), the discarded
card is the player's pick, the picked card is the one in the GY, and with no Spell in the opponent's GY the card refuses
to activate.

Lesson for the lane, worth more than the card: a hand-count claim is only trustworthy when it is checked against the
DECK as well, because the deck is the pile the draws come out of and no filler can fake it. Two of my three wrong
numbers would have been caught by reading `deck=` in the same line.

# FINAL TALLY for this window

Range: 136 Spell cards, `internal_id` 2853-3915, enumerated from card data (406 spells in the pack, the last third
counted in ascending id). Every claim below is either a green cell produced in this environment plus a red control, or
labelled as a code read / named gap.

## The eight NO HANDLER cards (the headline)

| card | state |
| --- | --- |
| 3275 Bubble Blaster | implemented, MEASURED GREEN on two routes (hand activation and the st_650_pair trusted route) with controls |
| 3909 Valkyrie's Embrace | implemented, MEASURED GREEN with control |
| 3911 Final Light | implemented, MEASURED GREEN with control |
| 3901 Ride of the Valkyries | implemented (first clause), MEASURED GREEN with control |
| 3311 Reverse of Neos | implemented via the on_destroyed hook, MEASURED GREEN with control (Neos Summoned at 3500, 3311 to the GY) |
| 3912 Nibelung's Treasure | implemented; condition clause MEASURED GREEN (refuses with cards in hand); equip+draw arm UNMEASURED on the one-card-hand fixture limit; Special Summon lock a documented gap |
| 3913 Nibelung's Ring | implemented (opponent-side equip, attack/position/tribute flags behind the engine's own legality gate); equip MEASURED GREEN with control; attack clause UNMEASURED pending a preequip with a target player |
| 3910 Mischief of the Time Goddess | NOT implemented, documented limitation: the phase machine has per-phase skip flags but no Standby skip and no way to make a turn start at a Battle Phase |

Five green with controls, two implemented with their measurable half green and the rest named, one documented limitation.

## The two census FAILS

Both were CELL defects, and both cards measure green once the cell is right.
- 2918 Double Spell: four cells green (the copy draws - hand 6, deck 37 -> 35; the player's pick is the discarded card;
  the picked card is the one in the GY; no Spell in the opponent's GY refuses activation). My own arithmetic was wrong
  three times; the correction section above has the numbers.
- 2868 Pyramid Energy: green with a control, including the immunity direction (Horus LV6 stays at 2300, the non-immune
  monster goes 1000 -> 1200). The red was an unanswered mode prompt.

## Equips

23 Equip Spells in the range (not 21). MEASURED GREEN with controls: 2950, 2964, 3011, 3016, 3052, 3054, 3079, 3081,
3082, 3096, 3217, 3275, 3279, 3294 (14 cards, 28 cells counting their controls). 3008 is measured in `sw2_equips.json`
by another lane and was not repeated. NAMED GAPS with the shape each needs: 2879 (damage calculation), 2897 and 2924
(they restrict the opponent - cross-side drive), 2963 and 3017 (outside the custom equip switch, so their activation
goes to the engine's designate window; preequip cannot link across sides), 3287 (no stat change), 3312 (a second act).

## Field spells

3254 Ojama Country: MEASURED GREEN with a control (the ATK/DEF swap both ways). 3078 Pandemonium: the Standby LP clause
MEASURED GREEN with a control (8000 vs 7500); the add-from-Deck clause recorded, not scored, because the harness consumes
that answer at cell end.

## Cell defects found and fixed in this lane

- hand-count claims that ignored the activation and the cost (2918, twice mine, plus the original census cell).
- an unanswered mode prompt read as "the card did nothing" (2868).
- an unanswered cost pick, so the engine chose the discarded card (2918).
- a claim that contradicted the card's own resolution (2918's "not in the GY").
- `attack_declare` with no Battle Phase reachable, read as "the attack did nothing" (3079, first attempt).
- a Field Spell declared with `"c": 1`, which places it FACE-DOWN and silently kills its triggers (3078, first attempt).

## Harness facts this lane contributed

- `opd_seed` was read by the harness but missing from `KNOWN_KEYS`, so the guard rejected a key the file implements
  (fixed, one word).
- In an S/T or Field zone the face-up bit is set only at `c == 0`; `c: 1` places the card face-down.
- Hand activation of an Equip Spell resolves if and only if the card is in the custom equip switch; a native equip's
  designate window cannot be answered.
- A hand-count claim is only trustworthy when checked against the deck, because the deck is where the draws come from.

## Route for the two opponent-side equips (reported by the spells-1 lane, not yet measured here)

2897 Raregold Armor and 2924 Metalsilver Armor were left as gaps because they restrict what the OPPONENT may do and this
lane had no cross-side drive. The spells-1 lane reports the shape: declare `answers: [0]` and feed a designate pick with
`pick_p 1, pick_loc 0`. Its caveat travels with it and matters more than the keys: where the engine answers rather than
the declared answer, keep exactly ONE legal target on the board, so the engine's pick and a player's pick cannot differ.

Recorded here so the next run starts from the shape instead of re-deriving it. Not measured by this lane, so neither card
moves out of the gap list on the strength of this note alone.
