# Immunity sweep: who writes ATK/DEF, and who checks "unaffected by Spell effects"

Measured 2026-12-07 on build-100 (ac55f148). Written down because this gets re-derived from scratch
otherwise, and because the answer is not "one hole": it is two routes, guarded differently.

## The card that started it

Horus LV6 (2592) and Kay'est (2993) set the zone flag `spell_immune`
(`custom_effects_monsters_1.gd:2784-2785`). Wicked-Breaking Flamberge - Baou (3052) is an Equip Spell
that gives +500 ATK. Measured before the fix, yugi, `probe_2592_baou_immune.json`:
`STATS id=2592 atk=2800` where the card says 2300. Control (2555, not immune, same equip): 1500, correct.

Fixed in ac55f148 by `CustomDuelOps.equip_spell_blocked(duel, p, z, card_idx, card_owner)`, called at the
head of the equip loop in both recompute functions. The check is the FLAG, not `spell_immune_at`: that
one gates on `state.effect_source == "spell"`, which only exists while a Spell is resolving, and the stat
recompute runs with no resolving effect at all, so it can never fire there.

## Route A - effect resolution (consulted, but only for the opponent's Spell)

Two primitives write ATK/DEF from a card effect:

- `add_stat_mod` - `custom_duel_ops.gd:1291`
- `set_stat_val` - `custom_duel_ops.gd:1386`

Both call `spell_unaffected` (`custom_duel_ops.gd:2918`) first. 77 call sites outside the harness:
`custom_effects_monsters_1` 27, `custom_effects_monsters_2` 22, `custom_duel_ops` 9,
`custom_effects_traps` 8, `custom_effects_spells` 7, `custom_card_effects` 4.

The guard is PARTIAL: `spell_unaffected` returns false when `effect_source_p == p`, so it only blocks the
OPPONENT's resolving Spell. A monster carrying the plain `spell_immune` flag (Horus LV6, Kay'est) is not
protected from its own controller's Spell through this route. That is a separate defect, not fixed, and it
needs its own cell before it changes.

## Route B - continuous recompute (was not consulted at all)

69 delta sites, every one in `extra_card_effects.gd`:

- 35 in `apply_post_modifiers_core` (`:837`, Yugi)
- 34 in `apply_post_modifiers_joey` (`:1199`)

None consulted any immunity flag before ac55f148, and none can use `spell_immune_at` (same reason as
above). The card ids served there, in both engines: 2729 (+800), 2787 / 3011 / 3016 / 3052 (+500),
2950 (+400), 3008 (-500), 3054 (+300), 3081 (+500 DEF), 3096 (+700), 3217 (Favorite Hero).

So Horus is the first of about eleven, not the only hole.

## Not run

The Joey side of the ac55f148 fix: the guard is in `apply_post_modifiers_joey`, unproven as of this note.

## Related, filed separately

- Route A partial guard (controller's Spell not blocked).
- Uria under Fallen Paradise.
- Egyptian God Phoenix.
- 2574 Exodia the Legendary Defender: `_exodia_fixed` (`extra_card_effects.gd:1323`) returns {} unless
  the custom Tribute Summon hook recorded the totals (`custom_effects_monsters_1.gd:116` and
  `:119-136`), so a summon on another path leaves the stat at 0/0. The expected number is the sum of the
  Tributes' base ATK/DEF (`custom_effects_monsters_1.gd:110-118`), so a cell must set the Tributes itself
  rather than hardcode 12500/6000.

## Update, same day, after d151f52d: the sweep was short by two routes

Re-counted on the tip (`d151f52d`) with both `+=` and `-=` counted: **72** delta sites in
`extra_card_effects.gd` (38 in `apply_post_modifiers_core`, 34 in `apply_post_modifiers_joey`), not 69.
The 17 inside the equip loop are guarded by `equip_spell_blocked`. Of the 55 outside it, **17 are
Spell-sourced and were still unguarded**:

| card | file:line (Core) | file:line (Joey) | kind |
|---|---|---|---|
| 3082 Shooting Star Bow - Ceal | :887 | :1260 | Equip Spell, rides the union branch |
| 2697 A Legendary Ocean | :906-907 | :1278-1279 | Field Spell |
| 2698 The A. Forces | :915 | :1287 | Continuous Spell |
| 2807 Banner of Courage | :918 | :1290 | Continuous Spell |
| 3091 Yellow Luster Shield | :921 | :1293 | Continuous Spell |
| 3292 Neo Space | :924 | - | Field Spell, Core only |
| 2846 Necrovalley | :927-928 | :1295-1296 | Field Spell |

The other 38 outside the loop are Union-monster and monster-effect bonuses (2690, 2692, 2939, 2941,
2959, 2974, 3140, 3141, 2778, 2816). A Union monster equipped is treated as an Equip Spell Card in
the OCG; whether the flag should block those is a rules question nobody has answered here, so they
were left alone.

Two routes were missing from this note entirely:

- **Route C, damage calculation.** `custom_card_effects.on_damage_calc`: 2645 Skyscraper (+1000, Field
  Spell) at `:878` and 2879 Buster Rancher (+2500, Equip Spell) at `:886`. Buster Rancher is
  deliberately handled outside the equip loop, so the ac55f148 guard could never see it. Both went
  through `add_battle_atk` -> `add_stat_mod`, whose `spell_unaffected` guard cannot fire here because
  no effect is resolving during a battle.
- **Route D, legendary equip bonus.** `custom_legendary.atk_bonus:337`: 3509 Red-Eyes Black Dragon
  Sword, an Equip Spell, +1000 and +500 per Dragon, applied through `modify_post_stats`.

Fixed on this branch: Route A's partial guard (`spell_unaffected` no longer skips the controller's
own Spell for the plain `spell_immune` flag), Route C, Route D, the 3082 line, and the 17 aura lines
above. Two helpers do the work: `spell_stat_blocked(duel, p, z, spell_owner)` is the flag test for a
Spell that is not resolving, and `equip_spell_blocked_id(duel, p, z, cid)` is the same test when only
the equipped card's id is known (it reads the link's own owner).

Cells: `probe_horus_immunity_routes.json` (routes A, C, D) and `probe_horus_immunity_auras.json`
(2697 on Kay'est with its control, 3091 on the DEF side). All unmeasured: no Godot binary and no
game data where they were written.

Still open: the native-Spell stat path. `native_spell_immune` is consulted at three places only
(`duel_port_b.gd:602` bounce to hand, `duel_port_e.gd:157` destruction, `duel_port_i.gd:654` control
change). A base-pack Spell that changes ATK/DEF (Riryoku) goes through none of them, so the player's
Riryoku report is not covered by anything on this branch.

## Two measurement hazards, each worth its own entry

### 1. Two cards, the same mask, one of them known good: that is a fixture verdict

Measured 2026-12-07 on ab56af35, `core_menu`, phase 2, same board for both cards (a monster on each
side, so a legal target exists for either), and the menu mask read:

    2722 Creature Swap  mask=0x18   set=true
    1059                mask=0x18   set=true

0x18 is 0x10 Set plus 0x08 Activate. Bit 3 of the `f570450` mask is action 3, set in the Spell branch
from `f551c40` -> `f551a40` (`duel_port_h.gd:118`, `:784`), which returns 1 only when the card's cost
and condition pass AND at least one legal target exists. Both cards are therefore offered, and 1059's
offer comes from its own native row through that same cost/condition/target path - it is not in the
custom table, so no custom `can_activate` was involved.

The earlier reading was mask 0x10 with a single "Set" entry for both cards, written down as "the hand
mask carries no Spell activation for ANY Spell". It was the same 0x10 both times because the board
had no legal target, `f551c40` returned 0, and an empty board returns 0x10 for every Spell in the
game. The mask was right both times; the board was the variable.

The tell was in the result: a card known to play and a card under suspicion gave the SAME answer.
That is a statement about the fixture, never about the card. Read it as "this cell did not give the
card a board on which it can act" and check the target and condition path first, before the
instrument. It is the failure mode that looks most like a finding, because comparing a good card with
a suspect one is what a careful investigator would do on purpose.

Two consequences worth carrying:

- A "not offered" verdict from a menu mask is only a claim about the board. `native_activate`
  (`duel_harness.gd`) therefore prints the gate chain behind bit 3 - `f551c40`, the card's row, the
  custom `can_activate` - next to the mask, so the verdict is attributable instead of absolute.
- The question this card pair was being used to answer was the wrong one. Both are offered, so the
  defect in 1059 is not the offer and not the mask; it is what happens when the card is activated.
  That is a job for the commands the engine issues (`duel.recorded`, `expect_opcodes`), not for the
  mask: a board that moved without the card's opcode is a FAIL.

### 2. `c` in a `field` entry means opposite things above and below zone 5

For a monster zone `c` is the position byte: `f403760` calls `f5422b0(p, z, tmp, c % 10, c < 10)`, and
`f5422b0` writes the position to `zone+6` bit 0 and the face-up flag to bit 1. So `c=0` is face-up
attack, `c=1` is face-up DEFENCE, `c=10/11` is face-down.

For a spell/trap/field zone the same `c` is only the face-up flag: `f403760` calls
`f5423a0(p, z % 5, tmp, 1 if c == 0 else 0)`, and `f5423a0` writes it to `zone+6` bit 1, which is what
`is_face_up` reads. So `c=0` is FACE-UP and `c=1` is FACE-DOWN. One number, opposite meanings, and a
cell that copies a monster's `c=1` onto a Continuous or Field Spell places it face down.

That is not hypothetical: `probe_horus_immunity_auras.json` declared A Legendary Ocean 2697 in zone 10
with `c=1`, so the aura never applied and the immune cell would have gone GREEN measuring nothing,
with only its control cell left to catch it. Census of the fixture corpus, same day:

- 245 entries at `c=1` on a zone 5-10, in 203 cells across 74 files.
- 162 of them are Traps. A set trap IS face-down, so those are probably intended.
- 48 are Spells, in 15 files: `spellimm.json` (Baou 3052, x3), `gryphons_feather_duster_3118.json`
  (Double Snare 2704, x15), `ojama.json` (3095, x7), `c16_2902atk.json`/`c16_2902_noatk.json`
  (2902), `field_terrain.json` (2846, 3091), `eq_beh1.json` (3008, 3082), `kitab_cells10.json`,
  `kitab_cells10c.json`, `kitab_cells11.json` (2679, 2680), `ss_mrs.json` (2522), `probe_3217_act.json`
  and `probe_3217_favorite_hero.json` (2576), `probe_e_chunk1.json` (2646), `dh.json` (2806),
  `fuhma3096.json` (3096). A Spell cannot be set face down except a Quick-Play, so each of these is
  either a face-down mistake or a deliberate set Quick-Play, and every green that depended on the card
  being active is suspect.
- 35 are ids the custom table does not carry (base pack), so they cannot be typed from it.

### 3. Declaring `answers` on a cell that wants the card's automatic option

The intuitive thing, for a cell whose card asks a question, is to declare the answer. For a cell that
wants the automatic branch it is exactly wrong, and it fails in a way that reads like a card defect.

`optional_one_of` (custom_duel_ops.gd:5037) asks each option through `ask_optional`, and the answer
only comes from the automatic branch when the prompt cannot open at all. Declaring `answers` (or
`list_picks`) makes the harness set `duel.auto_answer = -1` for that scenario (`duel_harness.gd:2390`,
`:7937`) so the prompt really opens, and a scenario that declares them is prompt-shaped by design. The
question then goes to `ask_or_queue` (`:5140`), which QUEUES it when a local human is waiting
(`_local_human_awaiting_pick`, `:5138`), and a plain `activate` cell has no pump to answer a queued
question. Both options are declined and the effect applies nothing.

Measured: route A of `probe_horus_immunity_routes.json` declared `answers: [1]` for Pyramid Energy 2868
and read 2555 at 1000 on the patched tree AND on a clean one, with the lane's log carrying `ASK QUEUED
p0`. Reading that as "the card does not apply its boost" is what this hazard produces. With the key
removed the prompt cannot open, `optional_one_of` runs its `auto_index` (the ATK mode), and the cell
measures what it says it measures.

Rule: a cell that wants the automatic branch declares NO answers. A cell that wants a specific branch
declares a pump that answers the queued question, and says so in its note.

### 4. The card you think you are testing may not be that card in this tree

`3509` is Red-Eyes Black Dragon Sword, an Equip Spell in the real game. Here it is a Fusion MONSTER:
`assets/cards/extra_cards.json` gives it `category: monster`, level 7, atk 2400, and its Arabic text
has it Special Summoned with Claw of Hermos and then equipping itself to another monster. It sits in
the monster-effect IDS list (`custom_effects_monsters_2.gd:46`) and in `HERMOS_FUSIONS`
(`custom_legendary.gd:36`).

A cell placed it in a Spell/Trap zone as an equip and expected the immune monster to be untouched. The
pre-flight said so and the line was skipped (`PF08: card 3509 is a monster placed in an S/T zone 5`).
The consequence is worse than a malformed board: the +1000/+500 that came out of it is a MONSTER-sourced
bonus, so Spell immunity never applied to it, the number was correct for that board, and the cell had
never measured this class at all. A card change was proposed on the strength of that number.

Rule: before a cell is used as a red-before, confirm the card's category from the tree's own data
(`extra_cards.json`, or `ctype`/`csub` printed at run time for base-pack cards). The real card's type is
not evidence about this engine's type.
