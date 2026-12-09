# Open items

Work that is named, shaped and not done. One item per section, with the code site and the instrument it needs, so the
next lane starts where this one stopped instead of rediscovering it.

## 3916 Dreadmaster, clause 2 second half: no battle damage from battles involving your Destiny HERO monsters

Text: "After this card is Special Summoned, for the rest of this turn, 'Destiny HERO' monsters you control cannot be
destroyed, also you take no battle damage from battles involving them." The destruction half is done (7a0aab84, 62351688).

Code site: `CustomDuelOps.battle_damage_to(duel, recv_p, atk_p, atk_z, def_p, def_z)`, which knows both monsters and is
reached by every real battle path (`custom_card_effects.gd:140`, `213`, `327`). Add a `dh_battle_damage_zero` helper that
reads pflag `dh_indest_turn` for `recv_p`, finds the monster on the recipient's side of this battle (`atk_*` when the
recipient is attacking, `def_*` otherwise, and no protection for a direct attack), and returns true when that monster is a
face-up id in the Destiny HERO list. Then an early `return 0`. Do NOT use `no_battle_damage_turn`: it zeroes every battle
for the turn and would wrongly protect a fight between two monsters that are not Destiny HEROes.

Instrument the cell needs: the `summon_hook` step (added in 62351688) to raise the flag, then `op: "attack"` with a
`next_turn` step first, because there is no Battle Phase on turn 0. Control: the same battle with the hook raised as a
`normal` summon, where the damage must land. The `battle_damage` act kind cannot be used for this - see the instrument trap
in the README, it bypasses the damage calculation.

MEASURED 2026-12-09 AND THE PLAN ABOVE IS WRONG ON ONE POINT. The cell was built - summon_hook to raise the flag, then a
real attack (op "attack" with a next_turn step first) - and it went RED with the flag up: p0 took the 1200 battle damage.
The reason is that the attack op drives the engine's own battle state machine, which applies the damage itself; the
custom path through battle_damage_to is not what a live battle uses, so a rule added there is never consulted. The rule
needs a hook on the port's damage application (duel_port_m.gd around the battle-damage calls at 1382/1395, or wherever the
engine writes the LP), not in battle_damage_to. The flag and the helper are still the right shape; the site is not.

Status: the code was written twice and taken back out both times, so nothing uncelled is in the tree. Do not rebuild it
from the plan above without re-reading where the engine applies battle damage.

## Destiny HERO id lists: 3704 Double Dude is missing

`ExtraCardEffects.DESTINY_HERO_IDS` and its copy `CustomDuelOps.DH_INDEST_IDS` both omit 3704 Double Dude, which is a
Destiny HERO. Adding it moves what 3687 and 3694 may pick out of the Graveyard, and no cell covers that yet. One card, one
list, needs a cell on 3687 or 3694 first.
