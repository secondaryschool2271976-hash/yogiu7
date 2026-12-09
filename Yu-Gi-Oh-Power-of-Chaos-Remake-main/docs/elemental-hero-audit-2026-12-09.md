# Elemental HERO audit - mechanical, 2026-12-09 (read-only, nothing executed)

Handler test: a `match` case line naming the id in custom_effects_monsters_1/2, custom_effects_spells,
custom_effects_traps or custom_card_effects, OR membership in any of those files' `IDS`, OR a
`CONTACT_FUSION_RECIPES` key (both copies) / the fusion-recipe dict in extra_card_effects.

**Limitation, stated up front:** this is a static handler test. It says a handler exists, not that it runs;
and an id can be handled by a generic path this scan does not name. Grep answers "is the name there", not
"does the effect fire" - the file's own lesson (NOTES section 5).

| measure | count |
|---|---|
| ids in ELEMENTAL_HERO_IDS | 77 |
| a handler exists | 72 |
| handler + a harness cell | 27 |
| handler, NO cell (unmeasured) | 45 |
| NO handler | 5 |
| NO handler AND a printed effect (the real gap) | 1 |

## No handler and a printed effect

- 2561 Elemental HERO Neos - A new Elemental HERO has arrived from Neo-Space! When he initiates a Contact Fusion with a Neo-Spacian his unknown powers are unle

## No handler, vanilla (correct)

- 2555 Elemental HERO Avian, 2557 Elemental HERO Burstinatrix, 2558 Elemental HERO Clayman, 2566 Elemental HERO Sparkman

## Handled but never measured

- 2556, 2559, 2560, 2562, 2563, 2564, 2565, 2569, 2570, 3145, 3146, 3147, 3148, 3149, 3150, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3175, 3260, 3261, 3263, 3264, 3265, 3266, 3268, 3183, 3200, 3204, 3205, 3210, 3211, 3214, 3216, 3220, 3221, 3222, 3223, 3224, 3227, 3228

## Full table

| id | name | handler | where | cell |
|---|---|---|---|---|
| 2555 | Elemental HERO Avian | - | - | - |
| 2556 | Elemental HERO Bubbleman | Y | monsters_1:236, monsters_1:428 | - |
| 2557 | Elemental HERO Burstinatrix | - | - | - |
| 2558 | Elemental HERO Clayman | - | - | - |
| 2559 | Elemental HERO Flame Wingman | Y | IDS | - |
| 2560 | Elemental HERO Flame Wingman - Infernal Rage | Y | monsters_1:820, monsters_1:1190 | - |
| 2561 | Elemental HERO Neos | - | - | - |
| 2562 | Elemental HERO Neos Alius | Y | IDS | - |
| 2563 | Elemental HERO Neos Kluger | Y | monsters_1:2477 | - |
| 2564 | Elemental HERO Neos Knight | Y | monsters_1:3023 | - |
| 2565 | Elemental HERO Shining Flare Wingman | Y | monsters_1:3026 | - |
| 2566 | Elemental HERO Sparkman | - | - | - |
| 2567 | Elemental HERO Tempest | Y | monsters_1:822, monsters_1:1195 | Y |
| 2568 | Elemental HERO Thunder Giant | Y | monsters_1:824, monsters_1:1204 | Y |
| 2569 | Elemental HERO Thunder Giant - Voltic Thunder | Y | monsters_1:827, monsters_1:1211 | - |
| 2570 | Elemental HERO Wildheart | Y | IDS | - |
| 3145 | Elemental HERO Steam Healer | Y | IDS | - |
| 3146 | Elemental HERO Mudballman | Y | IDS | - |
| 3147 | Elemental HERO Mariner | Y | IDS | - |
| 3148 | Elemental HERO Phoenix Enforcer | Y | IDS | - |
| 3149 | Elemental HERO Bladedge | Y | IDS | - |
| 3150 | Elemental HERO Wildedge | Y | IDS | - |
| 3151 | Elemental HERO Plasma Vice | Y | IDS | Y |
| 3152 | Elemental HERO Heat | Y | monsters_2:4655 | - |
| 3153 | Elemental HERO Lady Heat | Y | IDS | - |
| 3154 | Elemental HERO Woodsman | Y | IDS | - |
| 3157 | Elemental HERO Knospe | Y | monsters_2:3146 | - |
| 3158 | Elemental HERO Ocean | Y | IDS | - |
| 3159 | Elemental HERO Stratos | Y | IDS | - |
| 3166 | Elemental HERO Captain Gold | Y | monsters_2:1164, monsters_2:1738 | - |
| 3174 | Elemental HERO Blazeman | Y | monsters_2:1162, monsters_2:1721 | Y |
| 3175 | Elemental HERO Necroshade | Y | IDS | - |
| 3260 | Elemental HERO Absolute Zero | Y | monsters_2:4721 | - |
| 3261 | Elemental HERO Air Neos | Y | monsters_2:4638 | - |
| 3262 | Elemental HERO Brave Neos | Y | monsters_2:4732 | Y |
| 3263 | Elemental HERO Core | Y | IDS | - |
| 3264 | Elemental HERO Cosmo Neos | Y | IDS | - |
| 3265 | Elemental HERO Divine Neos | Y | IDS | - |
| 3266 | Elemental HERO Electrum | Y | monsters_2:2043, monsters_2:4644 | - |
| 3267 | Elemental HERO Gaia | Y | monsters_2:2033 | Y |
| 3268 | Elemental HERO Nebula Neos | Y | IDS | - |
| 3269 | Elemental HERO Flash | Y | monsters_2:3814 | Y |
| 3270 | Elemental HERO Ice Edge | Y | monsters_2:3121 | Y |
| 3271 | Elemental HERO Liquid Soldier | Y | IDS | Y |
| 3272 | Elemental HERO Poison Rose | Y | monsters_2:3134 | Y |
| 3273 | Elemental HERO Solid Soldier | Y | IDS | Y |
| 3182 | Elemental HERO Sunrise | Y | IDS | Y |
| 3183 | Wake Up Your Elemental HERO | Y | monsters_2:4627 | - |
| 3184 | Elemental HERO Darkbright | Y | monsters_2:3793 | Y |
| 3187 | Elemental HERO Shadow Mist | Y | monsters_2:3803 | Y |
| 3188 | Elemental HERO Rampart Blaster | Y | recipe | Y |
| 3200 | Elemental HERO Escuridao | Y | monsters_2:4745 | - |
| 3201 | Elemental HERO Voltic | Y | monsters_2:3137 | Y |
| 3202 | Elemental HERO Inferno | Y | recipe | Y |
| 3203 | Elemental HERO Terra Firma | Y | IDS | Y |
| 3204 | Elemental HERO The Shining | Y | monsters_2:4752 | - |
| 3205 | Elemental HERO Wild Wingman | Y | IDS | - |
| 3206 | Elemental HERO Neo Bubbleman | Y | monsters_2:812, monsters_2:884 | Y |
| 3210 | Elemental HERO Glow Neos | Y | IDS | - |
| 3211 | Elemental HERO Magma Neos | Y | recipe | - |
| 3212 | Elemental HERO Spirit of Neos | Y | IDS | Y |
| 3213 | Elemental HERO Nova Master | Y | IDS | Y |
| 3214 | Elemental HERO Prisma | Y | IDS | - |
| 3215 | Elemental HERO Grandmerge | Y | monsters_2:4630 | Y |
| 3216 | Elemental HERO Shining Phoenix Enforcer | Y | monsters_2:4759 | - |
| 3220 | Elemental HERO Shining Neos Wingman | Y | monsters_2:4765 | - |
| 3221 | Elemental HERO Storm Neos | Y | recipe | - |
| 3222 | Elemental HERO Aqua Neos | Y | IDS | - |
| 3223 | Elemental HERO Dark Neos | Y | IDS | - |
| 3224 | Elemental HERO Grand Neos | Y | IDS | - |
| 3225 | Elemental HERO Chaos Neos | Y | IDS | Y |
| 3226 | Elemental HERO Flare Neos | Y | monsters_2:4771 | Y |
| 3227 | Elemental HERO Honest Neos | Y | IDS | - |
| 3228 | Elemental HERO Marine Neos | Y | IDS | - |
| 3235 | Elemental HERO Necroid Shaman | Y | recipe | Y |
| 3250 | Elemental HERO Great Tornado | Y | monsters_2:2052 | Y |
| 3251 | Elemental HERO Clay Guardian | Y | IDS | Y |
