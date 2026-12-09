# HERO 32 matrix index (cards 3200-3237)

One row per card: the fixture that actually places or drives it, and the route label taken from that
fixture's act kinds (player-path / engine-driven / mixed / unclassified - unclassified is kept, not guessed).
Absent from the card pool entirely (not unmeasured - missing): 3207, 3208, 3218, 3219. No row, no art.

Built 2026-12-09 on tree 59e5ee0f + the working tree, harness md5 07e1d28853c9ec6c1e66cd45337c60a3.

The `summon` column is the one that matters for a Fusion: `reachable` means a recipe entry exists in one of the
three tables, `UNREACHABLE` means the card prints a category material line that the named-id tables cannot express,
so no player can put it on the field and a green cell for it is a CLAUSE green, not a playable-card green.
3200 and 3216 are exactly that. 3204 and 3213 are clause greens on an unreachable summon too.

| card | name | driving fixture(s) | route | summon | yugi offline |
|---|---|---|---|---|---|
| 3200 | Elemental HERO Escuridao | hero19_missing4.json | - | UNREACHABLE (category materials, no recipe) | GREEN (2 cells: ATK + control) |
| 3201 | Elemental HERO Voltic | swap_vl.json, swap_vl_two_candidates.json, vl3201.json +3 | unclassified | n/a | GREEN |
| 3202 | Elemental HERO Inferno | battle_atk_3202_inferno.json, eh3202_expiry.json | mixed | reachable | GREEN (4 cells, 2 controls) |
| 3203 | Elemental HERO Terra Firma | hero19_b.json, probe_clause_3203.json, probe_clause_3203_control.json +2 | player-path | reachable | GREEN |
| 3204 | Elemental HERO The Shining | hero19_a.json | player-path | UNREACHABLE (category materials, no recipe) | GREEN (2 cells incl. red-before) |
| 3205 | Elemental HERO Wild Wingman | hero_ign.json | player-path | reachable | GREEN (2 cells) |
| 3206 | Elemental HERO Neo Bubbleman | hero19_c.json, hero_3187_shadowmist.json +2 | player-path | n/a | GREEN (4 cells, 2 controls) |
| 3207 | Destiny HERO - Denier (16605586) | ABSENT FROM POOL | - | absent | not run |
| 3208 | Destiny HERO - Doom Overlord (62542673) | ABSENT FROM POOL | - | absent | not run |
| 3209 | Destiny HERO - Dreadnought Servant | hero19_3209.json | player-path | n/a | GREEN (3 cells) |
| 3210 | Elemental HERO Glow Neos | hero19_a.json, hero19_b.json, hero19_ep.json +3 | player-path | reachable | GREEN (2 cells) |
| 3211 | Elemental HERO Magma Neos | hero19_missing4.json | - | reachable | GREEN (1 cell: contact fusion) |
| 3212 | Elemental HERO Spirit of Neos | hero19_b.json, hero_inert8.json | player-path | n/a | GREEN (1 cell, deck_top fix) |
| 3213 | Elemental HERO Nova Master | hero19_b.json, hero_battle.json, zz_defender_gy.json, zz_hero_3213.json | player-path | UNREACHABLE (category materials, no recipe) | GREEN (1 cell: battle + draw) |
| 3214 | Elemental HERO Prisma | hero19_b.json, hero_inert8.json | player-path | n/a | GREEN (1 cell) |
| 3215 | Elemental HERO Grandmerge | none | - | UNREACHABLE (category materials, no recipe) | RED (card gap: no category matcher) |
| 3216 | Elemental HERO Shining Phoenix Enforcer | hero19_missing4.json | - | reachable | GREEN (2 cells: ATK + control) |
| 3217 | Favorite Hero | probe_3217_act.json, probe_3217_favorite_hero.json | player-path | n/a | GREEN (2 cells) |
| 3218 | Evil HERO Adusted Gold (13650422) | ABSENT FROM POOL | - | absent | not run |
| 3219 | Evil HERO Infernal Rider (76978105) | ABSENT FROM POOL | - | absent | not run |
| 3220 | Elemental HERO Shining Neos Wingman | probe_airneos.json | unclassified | reachable | GREEN (EP return + control) |
| 3221 | Elemental HERO Storm Neos | hero19_missing4.json | - | reachable | not run |
| 3222 | Elemental HERO Aqua Neos | hero19_a.json, hero19_ep.json, hero19_riders.json +1 | player-path | reachable | GREEN (contact fusion) |
| 3223 | Elemental HERO Dark Neos | hero19_a.json, hero19_ep.json, hero19_riders.json +1 | player-path | reachable | GREEN (contact fusion) |
| 3224 | Elemental HERO Grand Neos | hero19_a.json, hero19_ep.json, hero19_riders.json +1 | player-path | reachable | GREEN (contact fusion) |
| 3225 | Elemental HERO Chaos Neos | hero19_a.json, hero19_ep.json, hero19_riders.json | player-path | reachable | GREEN (contact fusion) |
| 3226 | Elemental HERO Flare Neos | ha_b2.json, ns3226_atk_v4.json | player-path | reachable | GREEN (ATK clause) |
| 3227 | Elemental HERO Honest Neos | hero19_b.json, hero_inert8.json | mixed | n/a | GREEN (1 cell) |
| 3228 | Elemental HERO Marine Neos | hero19_a.json, hero19_ep.json, hero19_riders.json +1 | player-path | reachable | GREEN (contact fusion) |
| 3229 | Heroic Challenger - Assault Halberd | hero19_3229.json | mixed | n/a | GREEN (6 cells incl. controls) |
| 3230 | Yubel | busy_3230_defer.json, hero_mon_wiseman.json, probe_ep_busy_dialog.json +3 | mixed | n/a | GREEN |
| 3231 | Yubel - Terror Incarnate | yubel_3231_battle.json, yubel_3231_ep.json, yubel_proc.json +1 | mixed | n/a | GREEN |
| 3232 | Spirit of Yubel | yubel_3232_revive.json, yubel_battle.json | engine-driven | n/a | GREEN |
| 3233 | Yubel - The Loving Defender Forever | yubel_3233_battle.json | engine-driven | reachable | GREEN |
| 3234 | Yubel - The Ultimate Nightmare | yubel_battle.json, yubel_proc.json | mixed | n/a | GREEN |
| 3235 | Elemental HERO Necroid Shaman | probe_clause_3235_red.json | player-path | reachable | RED (card gap: destroy-and-Summon clause) |
| 3236 | Skydive Scorcher | hero19_b.json | player-path | n/a | RED (card gap: no handler) |
| 3237 | Hero Mask | ha_b2.json | player-path | n/a | GREEN |

Yugi offline totals: 31 GREEN (with a control), 3 RED (all card gaps: 3215, 3235, 3236), 0 with no cell, 4 absent.
Kaiba, Joey and the two online modes: not started.
