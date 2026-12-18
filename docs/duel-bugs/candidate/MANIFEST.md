# Snatch Steal (1068) candidate — package for peer verification

**Status: NOT landed, NOT published, NOT released.** Isolated on branch «إصلاح-أخطاء-المبارزة» only.

## Base and preimages

- Base commit (main at the time of the candidate): `d7610948bc21df341872a2f9426e3e1d31554654`
- **Verified against current remote main `09ef7fe6be4997e1f5f16cec83bbb26a979925cf` (2026-12-18): both preimage blob
  hashes are IDENTICAL, so the patch applies there unchanged.**
- Patch: `snatch-steal-1068.patch` (the two commits, `git format-patch -2`), applies on the base.

| file | preimage (base) | postimage (candidate) |
| --- | --- | --- |
| `game/duel/core/custom_effects_spells.gd` | `3f3bc9b7f404e34fe5ef186d8bdad370afc69a5d` | `c9428d0f244c0d2ef1d94f73a83a700415a1e752` |
| `game/duel/core/custom_duel_ops.gd` | `6743ce2278401e02a3bc829e27bcddd970d12b47` | `ca0d402d533c2eb11b0ab86d3eb94faa7098de55` |

## What the patch does, in two parts

1. **`_equip_from_opponent` takes control into a MONSTER zone** instead of moving the monster's zone entry into the
   activator's S/T zone. It calls the same primitive Change of Heart uses,
   `CustomDuelOps.change_control(duel, 1-p, tz, p, false)` — op 2 to the peer, controller marked, visuals synced, no
   End-Phase return (an equip keeps control until it leaves the field). The equip link points at the monster's new
   monster zone.
2. **The leave branch in `clear_zone_state` reverts control for 1068**, reusing the arm that already exists there for
   Falling Down (3017): when the equip's zone is cleared, `change_control` sends the linked monster back to `1 - target_p`.
   The link's target IS the monster's zone, so a later replacement in that zone is not transferred.

Untouched: the heal value and hook, 1046 Germ Infection (`_equip_in_place`), the 2.2.6 native path.

## Fixtures (all under `game/tests/duel_harness/`)

Run: `xvfb-run -a godot --path game res://tests/duel_harness/duel_harness.tscn -- --data=<dir with common/ and yugi/> --scenarios=res://tests/duel_harness/<file>`

| file | cell | measured |
| --- | --- | --- |
| `zz_snatch_row_fix.json` | CLAIM | baseline 2.2.9 `P0 field={5:"1068", 6:"37"}` **RED**; candidate `P0 field={0:"37@2300", 5:"1068"}` **GREEN** |
| `zz_snatch_row_fix.json` | 1046 CONTROL | identical on both trees: `P1 field={0:"81@2400"}`, `P0 field={5:"1046"}` — monster does not move |
| `zz_standby_1068_drain.json` | PRECONDITION (field.6) | the must-fail arm: GREEN on baseline, **RED** on the candidate |
| `zz_snatch_leave.json` | equip leaves | activate → `P0 {0:"37@2300", 5:"1068"} | P1 {}`; destroy the equip → `P0 {} | P1 {0:"37@2300"}`, gy=[1068] |
| `zz_snatch_link_identity.json` | replacement | activate, destroy the stolen monster, destroy the equip → `P0 {} | P1 {}` — nothing transferred |
| `zz_snatch_row_controls.json` | heal on the corrected link | opponent standby `8000 → 9000` **GREEN** |
| `zz_snatch_row_controls.json` | End Phase | monster still on the activator's side after the EP tick (no scheduled return) |
| `zz_snatch_full_row.json` | full receiving row | `P0 field={0..4 full, 5:"1068"} | P1 {0:"37@2300"}` — nothing moved to S/T, the Spell sits face up with no target |
| `zz_snatch_legality.json` | activation legality, full row | **RED**, and that is the finding: `mask=0x18` (the engine still offers the activation) and the Spell is placed in zone 5 with the target untouched, where the ruling says it must not be offered |

## Rules grounding (with the caveat that these are the *previously official* rulings)

Source: <https://yugipedia.com/wiki/Card_Rulings:Snatch_Steal> and <https://yugipedia.com/wiki/Snatch_Steal>
(fetched 2026-12-18). Current printed text there: *"Equip only to an opponent's monster. Take control of the equipped
monster. Once per turn, during your opponent's Standby Phase: They gain 1000 LP."*

- **Full receiving row at activation — the card should not be activatable.** The rulings section "Previously Official
  Rulings" states, under Spirit Reaper: *"You cannot activate 'Snatch Steal' or 'Change of Heart' and target 'Spirit
  Reaper' if you do not have an empty Monster Card Zone."*
- **If the row fills up mid-chain — the monster is destroyed.** Same section, under Ojama Trio: *"…fill up his/her
  remaining Monster Zones, then there is no room for the stolen monster, and it is destroyed."*
- **The heal is tied to the Equip, not to who controls the monster.** Same section, under Remove Brainwashing: *"the
  +1000 Life Points effect is applied even if 'Remove Brainwashing' has returned control of the monster to the original
  owner."* This matches the candidate's link shape (flag on the equip's S/T zone).
- **The heal is 1000 per opponent Standby Phase, once per turn**, per the current printed text. Nothing in the rulings
  supports 2000 in one turn.

Edition caveat: these rulings are the *previously official* set, not a modern Konami database ruling, and the card's
text has been errata'd since (the "once per turn" wording). The full-row rule for the *current* edition was not
verified against Konami's own database, only against Yugipedia's rulings page.

## Open, named

- **Full-row behaviour is not what the rules say.** The candidate leaves the Spell face up in the S/T zone with no
  target and the monster with its owner. Per the ruling above the activation should be refused. That is an activation-
  gate change and is deliberately NOT in this patch.
- **Reversion into a full original row** is not covered by the ruling text I found and not measured.
- **Two-client**: unverified. The take now travels as `change_control`'s op 2 instead of `net_rep_monster_to_st` + op 9;
  no peer has applied it in a test.
- **Joey**: the candidate's Joey branch (`f570790`/`f568610`) is untested; Joey fixtures use their own placement keys.
- **The reported +2000**: still unmeasured. One pass through the standby hook gives +1000; the engine cannot reach a
  Standby Phase under the frame pump without player input (`phases_seen=[2]`, `sp_entries=0` over 240 frames), so two
  distinct opponent Standby Phases have not been observed.

## WHICH DESTROY PATH IS LIVE - the question the joey lane raised

**Core (Yugi): both paths converge on the same cleanup, so the core green is on a path a player takes.**
- The engine's own destroy, `duel_port_e.gd:f54de00` - the route every card effect takes on this engine, and the one
  `f54e250` wraps - ends with `CustomDuelOps.clear_zone_state(self, p, z)` ("the zone's per-zone state is not
  inherited"). The 1068 reversion arm lives inside that function's equip-leave loop.
- `CustomDuelOps.destroy_zone` (what the harness's `destroy` step calls) calls `clear_zone_state` too.
- So on core the reversion fires whichever primitive destroys the Equip.

**Joey: the engine path never reached the cleanup - and that was the whole gap.** `duel/joey/` contains no
reference to `clear_zone_state` at all, so an Equip destroyed by `f576960` left its link behind and the monster stayed
on the activator's field, which is exactly what the joey lane measured. **Fixed in this candidate**: `joey_port_o.gd`'s
`f576960` now ends with the same `CustomDuelOps.clear_zone_state(self, p, z)`, at the same point (after `f577280`, when
the card is out of the zone). Verified the change does not disturb an existing joey fixture: `flip_joey_489.json` gives
identical results with and without it (cell 1 RED pre-existing, control GREEN, both runs).
**Not yet verified end to end on Joey**: needs the joey lane's `joey_native_cast` + `joey_native_destroy` fixture.

**A core runtime measurement of the engine primitive was attempted and FAILED to measure**: the `native_destroy` act's
`pre_resolve` resolves the effect without placing the card, so 1068 stayed in hand and the destroy hit an empty zone.
The core answer above is therefore a source-level one (exact function and line), not a board print.
