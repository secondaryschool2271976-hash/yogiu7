# Card id collisions across origin branches

Generated from 120 branches on origin that carry `assets/cards/extra_cards.json`.
Method: for every branch, read `internal_id -> names.eng`, group by id and report ids whose name
differs between branches; then group by name and report names that carry more than one id.

## 1. Same id, different name: 8 ids

| id | names by branch | build-line-94 | verdict |
|---|---|---|---|
| 2519 | **Blue-Eyes Ultimate Dragon, the Boss-Surpassing Servant** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **Blue-Eyes Ultimate Dragon, the God-Surpassing Servant** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | Blue-Eyes Ultimate Dragon, the Boss-Surpassing Servant | rename, same card |
| 2549 | **Boss Evolution** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **Divine Evolution** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | Boss Evolution | rename, same card |
| 2554 | **Egyptian Boss Slime** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **Egyptian God Slime** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | Egyptian Boss Slime | rename, same card |
| 2590 | **Horus the Black Flame Boss** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **Horus the Black Flame Deity** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | Horus the Black Flame Boss | rename, same card |
| 2652 | **Sun Boss Unification** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **Sun God Unification** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | Sun Boss Unification | rename, same card |
| 2653 | **The Breaking Ruin Boss** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **The Breaking Ruin God** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | The Breaking Ruin Boss | rename, same card |
| 2658 | **The Revived Sky Boss** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **The Revived Sky God** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | The Revived Sky Boss | rename, same card |
| 2664 | **The Winged Dragon of Ra, Sun Boss of Darkness** (19): b74/final, build-line-94, build/b77, build/b87 ... <br> **The Winged Dragon of Ra, Sun God of Darkness** (100): abdo52, abdo53, abdo54, abdo54-buildfix ... | The Winged Dragon of Ra, Sun Boss of Darkness | rename, same card |

All eight are the God/Boss wording change: the 100 pre-rename branches say "God", the 19 build-line
branches say "Boss". Same card, same row, different printed name. No identity clash.

## 2. Same name, different id: 0 names

None.

## 3. Free ids on build-line-94 (0f907edb)

build-line-94 carries 778 extra cards, ids 1924..3315.

- 3247: **FREE**
- 3248: **FREE**
- 3249: **FREE**
- 3250: Elemental HERO Great Tornado
- 3251: Elemental HERO Clay Guardian
- 3400: **FREE**
- 3408: **FREE**

Free ranges at or above 3247 (up to 3399):

- 3247-3249 (3 ids)
- 3252-3259 (8 ids)
- 3300-3308 (9 ids)
- 3316-3399 (84 ids)

Total free 3247-3399: 104

Above 3408: 3409-4200 is entirely free (792 ids checked). Nothing on build-line-94 is above 3315.

## 4. Collisions origin cannot see

The Ojama lane's 3250/Ojamagic collision is not visible from origin: no ojama branch is pushed, so no
branch on origin carries a second row at 3250. 3250 on build-line-94 is Elemental HERO Great Tornado
(2800/2200, level 8) and 3251 is Elemental HERO Clay Guardian. A lane tree that puts Ojamagic at 3250
will collide the moment it merges, and this report cannot catch it until that tree is on origin.

