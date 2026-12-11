# patches index

| file | md5 | reproduces | cut from | waiting on | state |
| --- | --- | --- | --- | --- | --- |
| `0001-unlock-all-client-half-156a6efd.patch` | `fc1200a5f89d5c5685977e2606cab35c` | 156a6efd | b58de8d1 tree, re-cut against the tip | the user's approval: the unlock-all revert takes cards back out of his account | HELD - reverted on the branch as b04a9ef7, in history, re-lands with `git am` |

Nothing else is unpushed product work right now. The 2985 and 2916 card fixes are already in the tree
via 12b1d7cb, so the patches that arrived for them were re-cuts of landed work and are not held here.
| `0002-prot-union-battle-2690-2692.patch` | `17f7fbfb6978c0973360d79266fa9706` | no commit - a patch file only | cut against the text-test patch, NOT against the tip | the freeze, and the text-test patch under it (also not landed) | HELD - product code, measured, not shipped |

## 0002 - what it is, and why the row says what it says

Product code: `custom_duel_ops.gd`, `UNION_BATTLE_SUBSTITUTE_IDS` and the substitution itself. It is held by the freeze and
nothing here is shipped.

It does NOT apply to the tip on its own: it was cut against the text-test patch, which is not landed either, so applying it
directly to the tip will fail and that failure says nothing about the patch. Apply the text-test patch first.

What it adds: `UNION_BATTLE_SUBSTITUTE_IDS [2690, 2692]` with each card's printed text quoted beside it,
`union_battle_substitute()` which walks the equip links and destroys the union, and `battle_indestructible` ending with
`return union_battle_substitute()`.

Measured, red before and green after on the same cell: `field={} gy=[2555,2690]` -> `field={0:"2555@1000"} gy=[2690]`,
with a no-union control that still kills 795.
