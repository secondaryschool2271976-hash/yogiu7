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
