# Skill Drain call-site census at `884a95e1`

Population: **155 sites** of `is_skill_drain_active` in nine files under `game/duel`, derived mechanically:

```
git grep -n 'is_skill_drain_active' -- '*.gd'   # 155 hits at 884a95e1
custom_effects_monsters_2.gd 82   custom_duel_ops.gd 29   custom_effects_monsters_1.gd 22
custom_card_effects.gd 10   custom_effects_horus.gd 4   custom_ojama.gd 4
custom_legendary.gd 2   custom_effects_spells.gd 1   duel_port_g.gd 1
```

A tenth file, `extra_card_effects.gd`, has 9 more gates behind its own helpers (`_core_skill_drain_active` :839,
`_joey_skill_drain_active` :1302) and never calls the public function, so it is outside this population by
construction and is censused separately. Total gates over ten files: 164.

The clause every verdict is measured against, quoted from the pack at this tip (`game/assets/cards/extra_cards.json`,
card 2644, eng/spa/ara):

> eng: "Activate this card by paying 1000 LP. Negate the effects of all face-up monsters while they are face-up on
> the field (but their effects can still be activated)."
> spa: "Niega los efectos de todos los monstruos boca arriba mientras estén boca arriba en el Campo (pero sus efectos
> todavía pueden ser activados)."
> ara: "ألغِ تأثيرات كل الوحوش المكشوفة بينما هي مكشوفة في الملعب (لكن يمكن يمكن تفعيل تأثيراتها)."

Three things follow from it, and they are what the classes test: the effect must belong to a monster; the monster must
be face-up on the field when the effect applies; and the activation stays legal even when the effect is negated.

## The classes

| class | what the gate sits in front of | sites | verdict | why |
|---|---|---|---|---|
| C1 | `can_activate`, i.e. the activation itself | 7 | **WRONG** | the clause says effects can still be activated; these refuse the activation, so the cost is never paid and no chain link exists. The fix is negation at resolution, not deleting the gate |
| C2 | triggers that resolve after the card left the field (destroyed, sent to GY, left field, GY standby) | 14 | **WRONG** | the card is not face-up on the field when the effect resolves, so there is nothing for Skill Drain to negate |
| C3 | on-field triggers (summon/flip, attack declaration, battle damage, battle end, damage calc, end phase, on-field standby) | 62 | **RIGHT** | a face-up monster's trigger effect, negated at resolution |
| C4 | continuous effects and protection, recomputed while face-up | 55 | **RIGHT** | a face-up monster's continuous effect |
| C5 | damage modifiers | 7 | **RIGHT** | a face-up monster's continuous effect on damage |
| C6 | effects whose source is a Spell or Trap | 3 | **WRONG** | same finding as A Legendary Ocean: a Spell's effect is not a monster's |
| U | assigned to no class yet | 5 | **UNMEASURED** | the route is read but the timing of the effect is not |
| N | not gates | 2 | - | the definition itself, and one trace string |

## The wrong sites, by class

### C1 - Activation gates (can_activate) (7, WRONG)

- `custom_card_effects.gd`: :388 can_activate
- `custom_effects_monsters_1.gd`: :768 can_activate
- `custom_effects_monsters_2.gd`: :1063 can_activate, :1077 can_activate, :1158 can_activate, :1329 can_activate, :1341 can_activate

### C2 - Off-field triggers (14, WRONG)

- `custom_effects_monsters_2.gd`: :3990 on_left_field, :4022 on_destroyed, :4035 on_destroyed, :4049 on_destroyed, :4073 on_destroyed, :4087 on_destroyed, :4097 on_destroyed, :4107 on_destroyed, :4123 on_destroyed, :4150 on_destroyed, :4469 on_standby_tick, :4515 on_standby_tick
- `custom_legendary.gd`: :589 on_knight_of_destiny_destroyed
- `custom_ojama.gd`: :142 on_destroyed

### C6 - Spell/Trap-sourced gates (3, WRONG)

- `custom_duel_ops.gd`: :1256 extra_deck_locked, :2651 orichalcos_destroy_protect
- `custom_ojama.gd`: :171 ojamagic_sent_to_gy

### U - Unmeasured (5, UNMEASURED)

- `custom_effects_horus.gd`: :236 on_left_field
- `custom_effects_monsters_1.gd`: :2789 on_standby_tick
- `custom_effects_monsters_2.gd`: :4484 on_standby_tick, :4494 on_standby_tick, :4591 on_standby_tick

## The right sites, by class

- **C3** (62): custom_effects_monsters_1.gd 1803,1851,2280,2290,2360,2534,2542,2852,3746; custom_effects_monsters_2.gd 2173,2327,2379,2412,2433,2451,2468,2506,2518,2530,2542,2586,2617,2624,2631,2679,2717,2725,3089,3113,3165,3181,3190,3200,3226,3254,3380,3389,3402,3405,3414,3546,3592,3613,3641,3647,3650,3656,3673,3693,3709,3764,3772,3825,4437,4529,4537,4546,4559,4626,4632,4660,4670
- **C4** (55): custom_card_effects.gd 577,595,1576,1606,1612,1622,1637,1710; custom_duel_ops.gd 1316,2715,2746,2769,2794,2801,2832,3002,4246,4290,4317,4340,4364,6424,6450,6630,6737,6778,7139; custom_effects_horus.gd 381,399,676; custom_effects_monsters_1.gd 3005,3007,3016,3027,3031,3044,3052,3062,3081,3107,3131; custom_effects_monsters_2.gd 3853,4761,4792,4831,4927,4945,4994,5211,5315; custom_effects_spells.gd 3256; custom_legendary.gd 65; custom_ojama.gd 52,187; duel_port_g.gd 959
- **C5** (7): custom_duel_ops.gd 2452,2466,3257,3287,4387,6754,6979

## Commit plan, one per class

1. **C2, off-field triggers, 14 sites.** Twelve of them are already the arms of `drain_offfield_trigger_probe.gd` (3183,
   3263, 3230, 3232, 3184, 3187, 3269, 3315, 3704, 3627, 3633, 3231). The two not in that cell are `custom_ojama.gd:142`
   (Ojama Blue, destroyed by battle) and `custom_legendary.gd:589` (Knight of Destiny, destroyed): both need arms before
   the commit, and neither is in the cell yet.
2. **C6, Spell/Trap-sourced, 3 sites.** `custom_duel_ops.gd:1256` (Orichalcos locks the Extra Deck),
   `custom_duel_ops.gd:2651` (Orichalcos destroy protection), `custom_ojama.gd:171` (Ojamagic is a Spell sent to the GY).
   Same class as A Legendary Ocean, and the ALO commit already establishes the shape.
3. **C1, activation, 7 sites.** Not a patch yet: allowing the activation and negating at resolution is a new path in
   the custom layer, and deleting the gate without it would make the effect resolve in full. This one needs a decision
   before it needs a commit.
4. **C3, C4, C5 need no commit.** They are right, and the risk is a later change to a shared helper breaking them.
   The guards that already exist: the off-field cell's arm 13 (2633 under drain), the split probe's arms 6 and 7
   (2816 Maiden, 3683 Plasma), and the 2993 pair arm.

## What this census does not establish

- The class of the five **U** sites, and therefore whether the wrong count is 24 or higher.
- Whether any **C3/C4** site is wrong for a reason other than its route: a right class can still hold a wrong site,
  which is exactly how the ALO gate sat inside a file nobody had censused.
- Anything about `extra_card_effects.gd` beyond the nine gates already classified there.
- Behaviour. No class verdict here is a measurement; each one is the printed clause read against the route.

