# Waiting on a card

A card whose clause is written correctly but whose trigger or target does not exist in the pool is neither done nor
blocked nor failed. It is **waiting on a card**, and the card it waits on is named. This file is the list. It exists
because "handled elsewhere" and "reachable in play" are different questions and the probe only answers the first.

## Why this list exists

`res://tests/tools/probe_router_reach.tscn` sorts every pool card that prints an effect into ROUTED, HOOKONLY and DEAD.
That is a question about **routing**: does some code path get reached for this id. It says nothing about whether the card
can reach the state its text describes. On 2026-12-09 the probe reported 25 hook-only cards as handled, and within a day
of looking, three clauses on that list turned out to have no legal trigger or target in the pool. Treat a hook-only row
as "the code is there", never as "the effect can happen".

## The list

| Card | Clause | Waits on | What exists today |
| --- | --- | --- | --- |
| 3916 Destiny HERO - Dreadmaster | "If this card is Special Summoned by 'Clock Tower Prison': destroy all monsters you control except 'Destiny HERO', then you can Special Summon up to 2 'Destiny HERO' from your GY." | Clock Tower Prison, which is not in the pool | Nothing. Not written, because the trigger has no id to key on and this tree has no name-to-id lookup for effects. |
| 3916 Destiny HERO - Dreadmaster | "After this card is Special Summoned, for the rest of this turn, 'Destiny HERO' monsters you control cannot be destroyed." | A Special Summon of 3916, which the pool cannot produce | Written and celled (`zz_3916_dh_indest.json`, `zz_3916_hook_then.json`). Correct code behind an unreachable trigger: the only other card that mentions it, 3687, Special Summons itself by Tributing a Dreadmaster, which needs one on the field first, and a Tribute Summon is the path that must not set the flag. |
| 3694 Destiny HERO - Dread Servant | "If this card is Normal Summoned: Place 1 Clock Counter on each 'Clock Tower Prison'." | Clock Tower Prison, which is not in the pool | Nothing. The clause has no legal target, so the half is inert. Its other half (destroy a Spell/Trap when destroyed by battle) is unaffected. |

## What "waiting on a card" requires

- The card it waits on is named in the row, not "a missing card".
- The clause is written only if it can be written correctly against something that exists. Otherwise say why not.
- The row is revisited when the missing card enters the pool, and the clause is celled then, on that day's tip.
- Do not mark the parent card done on the strength of the other clauses.

## The one card with no route at all

3916 is also the pool's only DEAD card: no arm reaches it. Clause 3, the ATK/DEF reader, is the only part of it a player
can see today, and it is implemented and celled in `zz_3916_dreadmaster.json`.
