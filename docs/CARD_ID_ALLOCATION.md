# Card id allocation register

Rule: no lane picks its own card id. Every new card id is allocated here by main, from the free list, before the card row is written. A lane that needs an id asks, and this file is the answer.

Last updated: 2026-12-05, from build-line-94 `0f907edb` (778 extra cards, ids 1924..3315).

## Allocated

| id | card | lane | date | status |
|---|---|---|---|---|
| 3247 | Ojama Blue | ojama | 2026-12-05 | allocated |
| 3248 | Ojama Red | ojama | 2026-12-05 | allocated |
| 3249 | Ojama Country | ojama | 2026-12-05 | allocated |
| 3252 | Ojamagic | ojama | 2026-12-05 | allocated |
| 3247 | Hand of Nephthys | hand-nephthys | 2026-12-05 | merged, integrate-b94 0bffa4b |
| 3400-3408 | Horus batch | horus | 2026-12-05 | merged, data only, integrate-b94 20bbb99 |

3247 appears twice on purpose: the Ojama allocation was made against the free list and has not landed, while 3247 is already Hand of Nephthys on integrate-b94. The Ojama lane re-reads its numbers before it merges.

## Reserved

| range | reason |
|---|---|
| 3316-3399 | reserved for future card batches; not free for individual lanes |

## Free on build-line-94

- 3252-3259 (Ojamagic takes 3252)
- 3300-3308
- 3409 and above (3409-4200 checked, all free; nothing on build-line-94 is above 3315)
- 3247-3249 were free on build-line-94, but 3247 is taken by Hand of Nephthys on integrate-b94

## Open conflicts

- 3250: Ojamagic was written at 3250 in the Ojama lane tree. build-line-94 has Elemental HERO Great Tornado there (2800/2200, level 8); 3251 is Elemental HERO Clay Guardian. Assigned 3252 instead.

## Known non-collisions (do not re-report)

Eight ids carry different names between branches, all one card with a renamed printed name (God -> Boss). Same row, same id, no identity clash: 2519, 2549, 2554, 2590, 2652, 2653, 2658, 2664. All eight have Arabic entries on both build-line-94 and integrate-b94.
