# The copier scope: what a copy reaches, and what it silently does not

Measured 2026-12-11 by the Ra trio lane. No code changed in this pass.

Starting point: the 2554 edge. `CustomDuelOps._god_slime_zone` reads `raw_id == 2554` while the
target side of the same arm reads the resolved id, so a copier copying 2554's clause would not be
recognised as the clause's subject. The cells `copier_2554_edge.json` settled that with a live
binding: `p1.isnamed.0 "Egyptian Boss Slime"` is TRUE and the neighbour is still attackable, and
the copier itself is destroyed by battle, so two continuous clauses of the same card fail to reach
it. That answer is bigger than the edge, and this note is the census behind it.

## 1. What the copier subsystem actually copies

The binding:

- `CustomDuelOps.COPY_BINDINGS` (custom_duel_ops.gd:1651) holds exactly two copiers:
  3243 Neo-Spacian Dark Panther (`panther_copy_cid`, expiry `end_phase`) and 3502 Legendary Knight
  Hermos (`hermos_copy_cid`, expiry `turn`).
- written by `CustomDuelOps.set_copy_binding` (custom_duel_ops.gd:1681), read by
  `CustomDuelOps.copy_binding` (custom_duel_ops.gd:1660).
- resolved for effect dispatch by `CustomLegendary.copied_effect_cid` (custom_legendary.gd:451),
  which returns the copied id only while the zone still holds the copier and the binding is live.

`copied_effect_cid` has 12 call sites, and they are not all activation.

**The line numbers in the table are CALL-SITE lines in this lane's tree at commit 090919e9, not function
definitions, and they do not transfer to another tree**: every lane's commits shift them, and the
repository's numbers for the same functions are already different (the ship lane reads
`CustomCardEffects.can_attack` at 1566 where this tree has its call at 1543 and its definition at 1543
in a file that is 23 lines shorter). The durable identifier is the FUNCTION NAME and the card id; the
line is a convenience for whoever reads this next to the tree it was written in. Verified against
commit 090919e9: can_activate 368, resolve_chain_link 437, can_attack 1543, must_attack_zone 1602,
can_attack_target 1615, battle_damage_blocked 1724, can_direct_attack 1744, has_pierce 1778,
max_attacks 1792, compute_stat_bonuses_core 893, apply_own_effect_joey 1351,
_hermos_equip_on_summon 768, copied_effect_cid 451.


| function | line | kind |
| --- | --- | --- |
| `CustomCardEffects.can_activate` | custom_card_effects.gd:369 | activation gate |
| `CustomCardEffects.resolve_chain_link` | custom_card_effects.gd:438 | dispatch |
| `CustomCardEffects.can_attack` | custom_card_effects.gd:1547 | continuous |
| `CustomCardEffects.must_attack_zone` | custom_card_effects.gd:1609 | continuous |
| `CustomCardEffects.can_attack_target` | custom_card_effects.gd:1621 | continuous |
| `CustomCardEffects.battle_damage_blocked` | custom_card_effects.gd:1729 | continuous |
| `CustomCardEffects.can_direct_attack` | custom_card_effects.gd:1748 | continuous |
| `CustomCardEffects.has_pierce` | custom_card_effects.gd:1785 | continuous |
| `CustomCardEffects.max_attacks` | custom_card_effects.gd:1796 | continuous |
| `ExtraCardEffects.compute_stat_bonuses_core` | extra_card_effects.gd:900 | continuous (ATK/DEF) |
| `ExtraCardEffects.apply_own_effect_joey` | extra_card_effects.gd:1357 | continuous (ATK/DEF) |
| `CustomLegendary._hermos_equip_on_summon` | custom_legendary.gd:775 | ignition |

The name reaches a copier separately, through `copy_binding` in `CustomDuelOps.name_matches`
(custom_duel_ops.gd:1784) and `CustomLegendary.hermos_name_cid` (custom_legendary.gd:464).

**So the scope is not "field-activated only".** It is field-activated effects plus a named list of
seven continuous readers, the stat-bonus passes, and the name. The comment at
custom_effects_monsters_2.gd:1995 ("only FIELD-ACTIVATED effects are copied. Triggered and
continuous effects are not") describes the DISPATCH correctly and the REACH incorrectly, and the
cells above are what shows the difference: the name reaches the copier, the clauses do not.

## 2. The copiers and their legal targets

- 3243 Dark Panther: "target 1 face-up monster your opponent controls" - any face-up monster.
- 3502 Hermos: "target 1 Effect Monster in your GY" - any Effect Monster in the GY.

The copyable universe is bounded by `CustomCardEffects.handles` (custom_card_effects.gd:57): for
`cid < 2500` it returns `overrides(cid)`, i.e. the five ids in `NATIVE_OVERRIDES`
(custom_card_effects.gd:27: 1532, 489, 540, 1048, 1521). Every other base-pack monster has no arm
to dispatch to and copies nothing at all. Custom pool: 891 cards, 561 of them monsters.

## 3. The size of the silent gap

Two shapes, both keyed on raw ids, both invisible to a copier:

**(A) continuous grants from the id-keyed passes - 42 custom monsters.**
`CustomEffectsMonsters1.on_continuous_enforce` (custom_effects_monsters_1.gd:3019) handles 32
distinct card ids and `CustomEffectsMonsters2.on_continuous_enforce`
(custom_effects_monsters_2.gd:4908) handles 10; the union is 42. Neither pass calls
`copied_effect_cid`: `cid` is `CustomDuelOps.zone_id(duel, pl, z)`, the card actually standing in
the zone. 2554's clause 2 (`zf["indest_battle"] = true`, custom_effects_monsters_1.gd:3096) is one
of them, which is why the Panther dies in E2554-2.

**(B) raw source checks inside the seven readers that do resolve - 11 ids.**
A reader can resolve the TARGET and still ask the SOURCE by its own id. In those arms a copier is
never the clause's subject: 2554 (via `_god_slime_zone`), 2589, 2603, 2604, 2702, 2745, 2760,
2907, 2993, 3058, 3272.

**Union: 50 custom monsters** whose continuous clause cannot reach a copier. Every one is a legal
Panther target and, where it is an Effect Monster, a legal Hermos target. 50 of 561 = **8.9% of
the custom monster pool**, and that is a floor, not a ceiling: continuous clauses enforced outside
these two shapes (destruction protection in `destroy_zone`, summon restrictions, activation gates)
are not counted here.

Measured, not inferred, for one of the 50: `copier_2554_edge.json`, cells E2554-1 / E2554-2 with
their subtractive controls.

## 4. Verdict

**Defect.** The printed text promises the whole effect and the engine delivers a subset.

- 3243: "until the End Phase, this card's name becomes that monster's original name, also replace
  this effect with that monster's original effects (if any)."
- 3502: "until the End Phase of your next turn, this card's name becomes that target's original
  name, and replace this effect with that target's original effects."

Neither text qualifies the effects by how they are activated. The engine copies field-activated
effects and a named list of continuous readers, and misses at least 50 custom monsters' continuous
clauses plus every base-pack monster outside the five overrides. A player who copies a continuous
effect gets a card that names itself right, looks right, and silently does nothing.

## 5. Stated limits

- 3502 Hermos shares `COPY_BINDINGS` and `copied_effect_cid` and is **not separately measured**.
  Nothing in this note should be read as covering it beyond the code shared by both.
- The base-pack row count (1114) comes from the comment at custom_effects_monsters_2.gd:1998, not
  from a measurement, and the pack's monster split is not counted here.
- The bindings in the E2554 cells are staged with `act.zflag`, not produced by Panther's own
  activation, and their liveness rests on `name_matches`, which reads the same `copy_binding` the
  dispatch reads.
- Unchanged and still unrouted: 2554 clause 3c and 2660 clause 1.

## 6. The fix, and the shape of this class of gap

Fixed 2026-12-11, three code changes, and the count is the lesson:

1. `custom_effects_monsters_1.gd:3049` - `cid` resolved through `copied_effect_cid`.
2. `custom_effects_monsters_2.gd:4988` - the same line in the second pass.
3. `custom_duel_ops.gd:3350` `phoenix_enforcer_protected` - and this one is why the fix is not
   "two lines". The pass-2 branch for 3148 does not stamp `true`, it stamps a PREDICATE, and that
   predicate read the zone's own id. With only (2) in place the cell stayed red.

**The id is read in more places than the caller can see.** Every one of these gaps has the same
shape: a function decides it is done with a card, and the card's identity is read again one level
down, in a predicate or a helper that never learned about copy bindings. A fix that touches only
the site where the symptom was seen looks finished and stays broken on the path that goes through
the helper. The rule that follows: when a site is re-cut to resolve the copied id, every helper it
calls must be asked the same question in the same pass.

Measured before and after, same fixture (`copier_continuous_carry.json`):

| cell | claim | before | after |
| --- | --- | --- | --- |
| C2554-A | Panther copying 2554 survives battle | destroyed, LP 8000->4500 | survives, damage still lands |
| C2554-B | no binding, same attack | destroyed | destroyed (control) |
| C3148-A | Panther copying 3148 survives battle | destroyed | survives |
| C3148-B | no binding, same attack | destroyed | destroyed (control) |
| C2554-SD | 2554 binding + Skill Drain face-up | destroyed | destroyed (Skill Drain suppresses) |

The 2554 attack-target clause was re-cut too (`CustomDuelOps._god_slime_zone`,
custom_duel_ops.gd:803): E2554-1 and H3502-1 measured the neighbour attacked while a live copy of
2554 stood on the field, and now measure the click refused, with their no-binding controls still
landing.

The four self-destruction rules in the same pass now reach a copier as well: 2602 without a Field
Spell, 2706 without Gradius, 2761 with a non-LIGHT monster beside it, 3166 without Skyscraper.
Four cells (`copier_self_destruct.json`) measure the copier dying the way the copied card does.
Their no-binding controls are PRESENCE claims and the harness buckets them UNMEASURED under its
static-expect rule; they are labelled that way rather than dressed up.

## 7. The remaining readers, named

Not yet re-cut, and why, so that none is left alone without a reason on the record:

- **2702 Marauding Captain, 2907 Amazoness Tiger, 3058 Vilepawn Archfiend, 3272 Poison Rose,
  2589 Hamon, 2603 Marshmallon** - real gaps, same shape as 2554 (`has_faceup_id` / `zone_id ==`
  on the SOURCE side of `can_attack_target`). **RE-CUT 2026-12-11** through two new helpers,
  `CustomDuelOps.has_effect_id` and `CustomDuelOps.effect_id_zone`, which resolve the zone's effect
  id through the copy binding. Twelve cells (`copier_attack_target_readers.json` and
  `..._readers2.json`): six where a Panther carrying the clause refuses the click and six no-binding
  controls where the same click lands. The census cells for the same cards re-run unchanged (8/8),
  because `copied_effect_cid` returns the zone's own id whenever no copier stands there.
- **2604 Marshmallon Glasses, 2745 Dragon's Rage** - NOT gaps: both are Spell/Trap cards, a copy
  binding exists only in a monster zone, so a monster copier can never be them.
- **2993 Kay'est** - its arm in `can_attack_target` already reads `tg_eff`, the resolved id. The
  raw 2993 read is in `can_direct_attack`, a different clause ("does not prevent a direct attack")
  and a different row.
- **2760** - an attacker-side "cannot attack" restriction in `can_attack`, not a target
  restriction; it belongs with the activation-gate half of the floor, not this fix.

## 8. The corollary to the fix rule

The rule in section 6 has a second half, and the four self-destruction rules are the example: when
a site is re-cut to resolve the copied id, every helper it calls must be asked the same question -
**and so must every helper that asks about the SAME card from a different direction**, because the
copy binding is a property of the card, not of the call site. 2602/2706/2761/3166 are read from
places that have nothing to do with attack targeting, and they began behaving differently for a
copier because of a change made for another reason. That is the right outcome and it was not
predicted by the site that was changed.

## 9. Instrument gap, sized and not built

A control whose claim is "nothing moves" cannot pass. The harness has a bucket for the absence
shape (`absence: true` plus a named `red_witness` -> ABSENCE, duel_harness.gd:3128) but nothing for
the mirror: "nothing moves AND the thing is still there". So a presence control falls into NO DELTA
-> UNMEASURED by construction (duel_harness.gd:3150). That is a hole in the instrument, not in the
cells that land in it.

Size, statically over the corpus: **5156 cells**, of which 18 declare an absence claim and 196
declare a static expectation. **148 cells** (2.9%) are presence claims that cannot be a pass: their
act is a no-op for the board (only next_turn / hold / wait / enter_phase style ops), every expect
key is a presence read (`.field.any:`, `.field`, `.count`, `.up`, `.lp`, `.atk`, `.isnamed`), and
they declare neither `absence` nor `allow_static_expect`. This is a static count of the population,
not the bucket total: the bucket is decided at run time, and a full corpus run would give the exact
number.

Smallest change that would let a presence claim be a claim, costed and NOT built: mirror the
absence branch. A `presence: true` plus a named `red_witness`, handled in the same NO DELTA branch
right beside the absence one - the harness has already computed everything it needs (every key
held, nothing moved), so the missing piece is a sanctioned label and the witness that turns it red
(the twin where the thing is gone). About 12 lines in duel_harness.gd, one new KNOWN_KEYS entry, no
new evaluator, no pre-flight change.
