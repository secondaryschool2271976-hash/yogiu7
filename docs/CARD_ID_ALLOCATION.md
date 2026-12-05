# Card id allocation register

Rule: no lane picks its own card id. Every new card id is allocated here by main, from the free list, before the card row is written. A lane that needs an id asks, and this file is the answer.

Last updated: 2026-12-05, from build-line-94 `0f907edb` (778 extra cards, ids 1924..3315).

## Allocated

| id | card | lane | date | status |
|---|---|---|---|---|
| 3252 | Ojama Blue | ojama | 2026-12-05 | allocated |
| 3253 | Ojama Red | ojama | 2026-12-05 | allocated |
| 3254 | Ojama Country | ojama | 2026-12-05 | allocated |
| 3255 | Ojamagic | ojama | 2026-12-05 | allocated |
| 3247 | Hand of Nephthys | hand-nephthys | 2026-12-05 | merged, integrate-b94 0bffa4b |
| 3400-3408 | Horus batch | horus | 2026-12-05 | merged, data only, integrate-b94 20bbb99 |

Allocations are checked against a named branch, and a free id is only free on that branch. The four Ojama ids are free on build-line-94; on integrate-b94, 3247 is Hand of Nephthys, so the Ojama lane must not use 3247-3249 even though the build line has them free. Nephthys keeps 3247 because it is already merged; a merged row is not renumbered to make room for one that has never landed.

## Reserved

| range (checked on build-line-94) | reason |
|---|---|
| 3316-3399 | reserved for future card batches; not free for individual lanes |

## Free on build-line-94

- 3252-3259 (the four Ojama cards take 3252-3255)
- 3300-3308
- 3409 and above (3409-4200 checked, all free; nothing on build-line-94 is above 3315)
- 3247-3249: free on build-line-94, but 3247 is Hand of Nephthys on integrate-b94, so they are not free for new work

## Open conflicts

- 3250: Ojamagic was written at 3250 in the Ojama lane tree. build-line-94 has Elemental HERO Great Tornado there (2800/2200, level 8); 3251 is Elemental HERO Clay Guardian. Assigned 3252 instead.

## Known non-collisions (do not re-report)

Eight ids carry different names between branches, all one card with a renamed printed name (God -> Boss). Same row, same id, no identity clash: 2519, 2549, 2554, 2590, 2652, 2653, 2658, 2664. All eight have Arabic entries on both build-line-94 and integrate-b94.
