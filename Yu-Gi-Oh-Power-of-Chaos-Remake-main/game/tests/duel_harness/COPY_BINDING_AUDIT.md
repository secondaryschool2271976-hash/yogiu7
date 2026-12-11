# Copy bindings: every handler that reads the acting zone as the effect's owner

Written 2026-12-10 for the dead-card row of **3243 Neo-Spacian Dark Panther**. Line numbers are from the tree this
landed on (e2c + the 2993 pair + the ALO fix + A2).

## What a copy binding is

A **copier** is a monster whose field-activated effects are another card's. The tree already had one mechanism for it,
written for Legendary Knight Hermos (3502): two zone flags (`hermos_copy_cid`, `hermos_copy_until`) plus
`CustomLegendary.copied_effect_cid`, consulted at exactly two dispatch points. 3243 needed the same thing, so the
mechanism was **generalised, not duplicated**:

| where | what |
| --- | --- |
| `custom_duel_ops.gd` `COPY_BINDINGS` | copier id -> `{key, until, expiry}`. 3502 `"turn"`, 3243 `"end_phase"` |
| `custom_duel_ops.gd` `copy_binding(duel, p, z)` | the live binding on a zone, or `{}`. Keys on the **zone's own card** first, so a leaked key on a non-copier binds nothing |
| `custom_duel_ops.gd` `set_copy_binding` | **always clear-then-set**. No per-card refresh rule exists, by decision |
| `custom_duel_ops.gd` `clear_end_phase_copy_bindings` | the End Phase sweep. Called from `CustomEffectsMonsters2.on_end_phase`, which both the real `PHASE_EP` branch and the harness `st_native end_phase` step reach |
| `custom_legendary.gd:445` `copied_effect_cid` | translates the zone's card to the copied id at `can_activate` and `resolve_chain_link`, and nowhere else |
| `custom_duel_ops.gd` `name_matches` | reads the same predicate, so the name a card is matched by and the effect it dispatches cannot disagree |

**Scope, stated:** field-activated effects only - activate and resolve dispatched under the copied id. **Triggered and
continuous effects of the copied card are NOT copied.** That is Hermos's scope, inherited rather than widened, and it is
the answer to "I Normal Summoned Panther onto something with a continuous effect and nothing happened".

**Expiry:** "until the End Phase" is `expiry: "end_phase"` and is ended by the **sweep**. The same-turn comparison in
`copy_binding` is a second line, so a key that survives a missed sweep is unreadable rather than live. A binding whose
copier leaves the field dies with the zone: zone flags are erased by `clear_zone_state`.

## The audit: 13 handlers that take `(cid, z)` and read the acting zone

With the translation in place, `cid` is the copied card and the zone still holds the copier. Every row below mixes the
two unless it says otherwise. "In scope" means the Dark Panther path reaches it in commit 1.

| # | handler | site | what it reads | what it would read wrongly when the zone is a copier | commit 1 |
| --- | --- | --- | --- | --- | --- |
| 1 | `on_summon_or_flip` (14 arms) | `custom_effects_monsters_1.gd:1745`, first zone read `:1828` | the acting zone's race, level, ATK for the effect's own clause | tests the **copier's** race/level where the copied clause is being evaluated (e.g. `monster_race(zone_idx(p,z)) == 3`) | out: trigger effects are not copied |
| 2 | `resolve` (5 arms) | `custom_effects_monsters_1.gd:1271` | `zone_idx(duel, p, z)` as the effect's own card index | attributes the resolution to the copier's card instance | in: reached through `resolve_chain_link` after the id is translated |
| 3 | `modify_continuous` (5 arms) | `custom_effects_monsters_1.gd:3132`, write `:3177` | writes a continuous ATK delta keyed on the acting zone | a continuous modifier attributed to the copier | out: continuous effects are not copied |
| 4 | `can_attack` | `custom_card_effects.gd:1516` | `cid if cid >= 0 else zone_id(duel, p, z)` | safe **by the fallback**, not by design - the pattern that makes the rows above unsafe | in: reads the copied id, correct today |
| 5 | `max_attacks` | `custom_effects_monsters_1.gd:3329` | `cid == <id> and eff_atk(duel, p, z) > base_atk(...)` | compares the **copied** id against the **copier's** stats | out: not reached by the Panther path |
| 6 | `has_pierce` | `custom_card_effects.gd:1725` | same `cid if cid >= 0 else zone_id` fallback | as row 4 | in: correct today by the fallback |
| 7 | `can_direct_attack` | `custom_card_effects.gd:1694` | same fallback | as row 4 | in: correct today by the fallback |
| 8 | `on_summon` | `custom_ojama.gd:79` | `zone_idx(duel, p, z)` as the source card | keys the effect on the copier's instance | out: not reached by the Panther path |
| 9 | `_note_fusion_materials` | `custom_effects_monsters_1.gd:1707` | keys the fusion-material record on the acting zone | records the copier as a fusion material source | out: runs on a Fusion Summon of the zone's own card |
| 10 | `_garzett_fix_from_tributes` | `custom_effects_monsters_2.gd:2149` | writes a fixed-ATK record keyed on the acting zone | a fixed ATK written for the copier | out: not reached by the Panther path |
| 11 | `on_fusion_summon` | `custom_effects_monsters_2.gd:2174` | `fused_count` for the acting zone | reads the copier's fused count | out: as row 9 |
| 12 | `copied_effect_cid` | `custom_legendary.gd:445` | the zone's card, the binding, Skill Drain suppression | this **is** the translation; it is the one place a copier's identity changes | in: the mechanism |
| 13 | `_hermos_equip_on_summon` | `custom_legendary.gd:760` | `zone_id(duel, p, z) != cid` | **refused a copier outright** - the clearest instance of the class: an equality guard between the zone's card and the effect id, which returns with no print, no fail and no work | in: now asks the dispatch question and is proven by 4 arms |

Rows 4, 6 and 7 are listed because they are the shape the others fail at, not because they are broken: they prefer the
passed `cid` and fall back to the zone only when there is none. That fallback is the difference between a handler that
survives a copier and one that silently does nothing.

## The cells that carry this

`drain_3243_copy_binding.json` (8 cells) and `drain_3243_copy_guard_probe.gd/.tscn` (4 arms).

| cell | claim | pre-patch | post-patch |
| --- | --- | --- | --- |
| DP1 | the Normal Summon trigger writes the binding (`panther_copy_cid == 3242`) | RED | GREEN |
| DP1c | same act, no legal target: the hook runs (`summoned_turn` written) and writes no binding | GREEN | GREEN |
| DP2 | a live binding dispatches 3242's clause from a 3243 zone: `can_activate` true, LP 8000 -> 10500 | RED | GREEN |
| DP2c | same board, no binding: `can_activate` false | GREEN | GREEN |
| DP3 | the End Phase sweep erases a live binding | RED | GREEN |
| DP3c | same live binding with no End Phase: the key survives | RED | GREEN |
| DP4 | the binding does not survive the copier leaving its zone | GREEN | GREEN |
| DP5 | a live binding-shaped key on a zone holding a non-copier binds nothing | GREEN | GREEN |
| probe arm 1 | a real Hermos zone is admitted (equips) | GREEN | GREEN |
| probe arm 2 | a zone that is not the card is refused | GREEN | GREEN |
| probe arm 3 | a copier carrying a Hermos binding is admitted | **RED** | GREEN |
| probe arm 4 | a copier with no binding is refused | GREEN | GREEN |

DP1c, DP2c, DP4 and DP5 are green both ways **on purpose**: they are the guards. DP3 and DP3c read RED before the change
because each is a conjunction (the dispatch and the flag), and the dispatch half did not exist yet. DP4 is green both
ways because zone-flag erasure already worked - it is there so a future change that keeps bindings off the zone flags
cannot pass silently.

The seeds are live at this rig's turn (`turn_number` floors at 1, so `until=1`). A seed of `until=0` makes every one of
these cells read the *expired-key* branch, which is how three of them were briefly green before the patch.

## Two mechanism rows the pool scan found, neither dead today

Written 2026-12-10 from the extra-pool scan. Both are one line now and a rewrite later if nobody writes them down.

### 1. A treated-as name on a card in the GY cannot come from `name_ov`

`name_ov` is keyed by card **index** and expires with the turn (`name_matches` reads `nov[idx]` and compares the stored
turn), and a card in the GY or the Deck has no zone. The Cyber Dragon family does it the other way, and that is the
pile-side mechanism: **id membership**. `custom_duel_ops.gd` `CYBER_DRAGON_IDS := [2531, 2532, 2533, 2534, 2535, 2536,
2537, 2623, 2668]` and `name_matches` answers `"cyber dragon": return cid in CYBER_DRAGON_IDS`. The answer comes from
the id, so it is location-independent and the GY half works without any index.

The cost of that shortcut, stated: it is an unconditional yes, and three of those cards print a *conditional* name.
- **2537 Cyber Dragon Zwei** - "name becomes Cyber Dragon while in the GY", plus a field ignition (reveal a Spell) that
  sets the per-zone flag `name_cyber_dragon_turn` (`custom_effects_monsters_1.gd:1235`, read at `:3142`). By id
  membership it already counts as a Cyber Dragon on the field with no ignition used, so Vier's aura
  (`:3142`, `+500` per face-up 2536) and Vier's own summon trigger fire for it.
- **2623 Proto-Cyber Dragon** - "while on the field". By id membership it matches in the Deck and the GY too, and Core's
  GY effect searches the Deck with `raw_id(...) in CYBER_DRAGON_IDS` (`:841`), so it can fetch it as a Cyber Dragon.

Neither is a dead card and neither is measured by a cell today. If one of them is worth a row, the shape is a
`TREATED_AS` table of id -> id with a location condition, consulted before `name_ov`, and the cell is the over-match
(Vier's aura on a face-up Zwei with no ignition; Core's search offering 2623).

### 2. An effect grant whose body comes from a Spell is not a copy binding

**2517 Blaze Cannon** - "One 'The Winged Dragon of Ra' you control gains the following effects until the end of this
turn". It is the nearest relative of a copy binding: the same two dispatch points, but the body is the Spell's, not
another monster's. It is implemented per card today - `custom_effects_spells.gd:724` and `:1412`, the zone flag
`blaze_cannon_turn`, and Ra-specific branches at `custom_card_effects.gd:971`, `:1207` and `custom_duel_ops.gd:2779`,
`:3079` - and no card in the pool is dead for it.

If a second grant card arrives, `COPY_BINDINGS` would need a source that is not a card in a zone (a Spell's id, or a
named grant), because the table is keyed on the zone's own card today. Recording the shape here is the point: the
alternative is a second per-card branch like Blaze Cannon's, and the third one is where that stops being a choice.

## Two traps, paid for once

Both cost a run and both were caught by a control disagreeing with the claim, not by review:

- **`turn_number` floors at 1 while the raw turn byte reads 0.** A seed of `until=0` is a *dead* binding, so the cell
  measures the expired-key branch and reads green for the wrong reason. Seed `until` at the rig's own `turn_number`.
- **The equip filter is same-side** (`pl == p and zz != z and is_face_up(...)`). A candidate placed on the opponent's
  side makes every guard arm refuse, including the real Hermos control; the control is what surfaced it.

## Not done here, named

- Triggered and continuous copying: a card of its own, with its own fixture. Panther onto a continuous-effect monster is
  the first thing a player will try.
- A second copier in the same zone overwrites the first (clear-then-set). No card in the pool needs a refresh rule; when
  one does, its printed text is the spec and it gets its own fixture then.
- The copy is not mirrored across the two machines beyond what `set_zflag_net` already replicates.
