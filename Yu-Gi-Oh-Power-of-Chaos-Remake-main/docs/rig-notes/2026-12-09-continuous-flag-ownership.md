# Continuous-effect flags: what each key has, who clears it (2026-12-09)

Base: build-135 tip 20691af3. Every verdict below is a static read of that tree: this lane has no Godot and no
data pack, so nothing here was run. The harness md5 and the run results belong to the lane that fires the cells.

## The class

`CustomCardEffects.on_continuous_enforce` (custom_card_effects.gd:892-899) runs four passes every frame, in this
order: Traps, Spells, Monsters1, Monsters2. Each pass re-derives its flags from the board and writes them onto the
zone flags. That design is sound for a flag whose condition is the card's own identity, and wrong for a flag whose
condition is another card: the pass re-derives, but it never withdrew what it had already granted, so a protection
granted by a Field Spell (or a Skill Drain turning off) outlived its source.

Two instances were found on the field-spell row and one more while auditing the rest:

- **2576 Fallen Paradise** grants `untargetable` + `indest_opp_effect` to Uria / Hamon / Raviel / Armityle
  (custom_effects_monsters_1.gd:2870-2872). Destroy the Field Spell and the monsters kept both.
- **2619 Mound of the Bound Creator** grants `indest_effect` + `untargetable` to every Level 10+ monster
  (custom_effects_monsters_1.gd:2867-2869). Same.
- **2592 Horus LV6** gets `spell_immune` only while Skill Drain is off (:2875). After Skill Drain resolved it kept
  the immunity. Nobody was looking at this one; it is repaired by the same three lines.

## The audit: every key the Monsters1 pass sets

`writers` counts setters outside that function; `cleared by` counts erases anywhere in the tree.

| key | writers outside the pass | cleared by | owned now |
| --- | --- | --- | --- |
| `untargetable` | none (2841, 2853, 2869, 2872) | nothing, before this | yes |
| `indest_opp_effect` | none (2855, 2871) | nothing, before this | yes |
| `indest_monster_effect` | none (2836) | nothing | yes |
| `indest_st_effect` | none (2838, 2862) | nothing | yes |
| `spell_immune` | none (2876, and the OR at 2920) | nothing, before this | yes |
| `indest_effect` | Monsters2 only (4444 Vapor, 4480 Watchbear) | nothing | yes, via `sb_indest_marker` |
| `indest_battle` | 16 (battle tricks) | monsters_2:3448, monsters_2:4286, duel_ops:736, tests/indest_battle_rule_gate.gd:110 | no |
| `trap_immune_opp` | spells:1342 (2577's grant) | nothing | no |
| `spell_immune_opp` | spells:1341 | this pass, every frame at :2877 | already |

Two readings of that table are worth keeping:

1. `indest_battle` is the key that shows the idiom was already understood here: sixteen writers, four clearers, and
   no equivalent for the seven keys that had a single writer.
2. `spell_immune_opp` is the precedent for a grant written at resolution time that has to survive the pass: 2577
   writes a durable marker `sb2577_immune` (custom_effects_spells.gd:1337) and the pass derives the flag from it,
   with a comment saying why. `sb_indest_marker` follows that shape rather than inventing a second mechanism.

## The fix

`CONT_PASS_OWNED` (custom_effects_monsters_1.gd, above `on_continuous_enforce`) lists the keys the pass is the only
writer of. At the top of each monster zone the pass erases those keys and the conditions below re-grant whatever
still holds, in the same frame. **Membership rule: a key may join the list only when grep finds no writer outside
this function.** That is a test the next key has to pass, not a judgement.

Ownership, not inspection. The distinction matters: clearing "untargetable when no Field Spell is up" would take
away Obelisk's untargetable (2500, granted at :2853 by his own text) the moment a Field Spell left the board. The
clear-and-regrant keeps it, because his `if cid == 2500` line sits below the clear in the same pass. That is the
discriminating arm of `fallen_paradise_protection_outlives_probe.gd`.

Ordering, for the record: Monsters1 runs BEFORE Monsters2. For the owned keys that is not load-bearing, since every
writer of them is inside Monsters1's own loop below the clear. It is why `indest_effect` needed the marker rather
than a Monsters1-side clear alone: Monsters2's two grants would otherwise have to depend on Monsters1 running
first, which is a coupling that breaks silently if those four calls are ever reordered.

## Still open

`indest_battle` on **3685 Masked HERO Divine Wind** is the same class: custom_effects_monsters_2.gd:4448-4449 sets
it while Skill Drain is off and nothing clears it when Skill Drain resolves. It was left alone because the key has
sixteen writers and four clearers of its own, so it needs its own pass over those sixteen before it can be owned.
Also unmeasured, everywhere in this note: a native engine effect that targets does not pass through
`CustomDuelOps.choose_zone`, so the targeting half of every protection here is measured only on the port's own path.
