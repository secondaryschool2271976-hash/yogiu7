# patches index

| file | md5 | reproduces | cut from | waiting on | state |
| --- | --- | --- | --- | --- | --- |
| `0001-unlock-all-client-half-156a6efd.patch` | `fc1200a5f89d5c5685977e2606cab35c` | 156a6efd | b58de8d1 tree, re-cut against the tip | the user's approval: the unlock-all revert takes cards back out of his account | HELD - reverted on the branch as b04a9ef7, in history, re-lands with `git am` |
| `0002-prot-union-battle-2690-2692.patch` | `17f7fbfb6978c0973360d79266fa9706` | no commit - a patch file only | 0003, which is itself not landed | the freeze, and a replacement cut | SUPERSEDED - does not apply on a tree carrying the battle fix; both edit the tail of `battle_indestructible` and conflict at line 3514. This first cut was against the text-test patch alone |
| `0003-union-text-route.patch` | `e3902dfaf0f376e6807f61b734616eb3` | no commit - a patch file only | 27f7225f | the freeze | HELD - product code, measured, not shipped |

Chain: `27f7225f` -> 0003 -> 0002. Apply 0003 first; 0002 does not apply without it.

Nothing else is unpushed product work right now. The 2985 and 2916 card fixes are already in the tree via
12b1d7cb, so the patches that arrived for them were re-cuts of landed work and are not held here.

## 0003 - the union text route

Product code, held by the freeze, nothing shipped. Measured on its own: 2690 equipped, Raigeki resolves, the host survives
and the union dies - GREEN. And 2914 on the same fixture now DIES to Raigeki, GREEN, where it was RED before. It is also
the baseline both battle reds were taken against, which is why it has to exist before 0002 means anything.

## 0002 - the union battle substitution, and why its row says what it says

Product code: `custom_duel_ops.gd`, `UNION_BATTLE_SUBSTITUTE_IDS` and the substitution itself. Held by the freeze; nothing
here is shipped.

It adds `UNION_BATTLE_SUBSTITUTE_IDS [2690, 2692]` with each card's printed text quoted beside it,
`union_battle_substitute()` which walks the equip links and destroys the union, and `battle_indestructible` ending with
`return union_battle_substitute()`.

Measured, red before and green after on the same cell: `field={} gy=[2555,2690]` -> `field={0:"2555@1000"} gy=[2690]`,
with a no-union control that still kills 795.

Two things the next reader needs before trying it. It does NOT apply to the tip on its own, so a failure there says nothing
about the patch - it needs 0003 under it. And it is SUPERSEDED: it will not apply on a tree that already carries the battle
fix, because both edit the tail of `battle_indestructible` and conflict at line 3514. A replacement is being cut; when it
arrives it replaces this file and this row rather than becoming a 0004.
