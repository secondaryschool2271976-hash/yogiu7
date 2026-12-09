# Every hook arm an Elemental HERO id reaches in game/duel/ - static scan, 2026-12-09

Scan: every `.gd` under `game/duel/`, function bodies only (a mention inside a `const` list or a recipe dict is
not a hook and is dropped), for each of the 77 ids in `ELEMENTAL_HERO_IDS`. Internal helpers (names starting with `_`)
and `spec_match` / `name_matches` / `chain_response_speed` are dropped as plumbing, not hook arms. Column 3 is what
has actually been MEASURED, not what looks implemented.

| id | hook arms this id reaches | measured? |
| --- | --- | --- |
| 2555 | can_activate, note_banished, on_battle_end, on_continuous_enforce, resolve, special_summon | **no cell** |
| 2556 | can_activate, can_special_summon, name_matches, on_continuous_enforce, on_summon_or_flip, special_summon | UNMEASURED - rig: one-card hand |
| 2557 | can_activate, resolve, special_summon | **no cell** |
| 2558 | can_activate, resolve | **no cell** |
| 2559 | on_battle_end, resolve | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2560 | can_activate, on_summon_or_flip, resolve | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2561 | can_activate, f563b70, modify_continuous, on_attack_declare, on_summon_or_flip, resolve, spec_match | **no cell** |
| 2562 | spec_match | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2563 | on_damage_calc, on_destroyed | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2564 | battle_damage_final, max_attacks, modify_continuous, on_summon_or_flip | UNMEASURED - rig: fusion materials not recorded |
| 2565 | modify_continuous, on_battle_end | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2566 | - | **no cell** |
| 2567 | can_activate, resolve | an existing harness cell (audit column "cell"), not re-run in this lane |
| 2568 | can_activate, resolve | an existing harness cell (audit column "cell"), not re-run in this lane |
| 2569 | can_activate, on_summon_or_flip, resolve | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 2570 | wedju_battle_place, wildheart_trap_immune | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3145 | on_battle_end | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3146 | - | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3147 | can_direct_attack | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3148 | on_continuous_enforce, phoenix_enforcer_protected, stamp_indest_battle | **no cell** |
| 3149 | can_activate, has_pierce, resolve | **no cell** |
| 3150 | max_attacks, on_battle_end, on_continuous_enforce | **no cell** |
| 3151 | can_activate, chain_response_speed, has_pierce, resolve | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3152 | modify_continuous | **no cell** |
| 3153 | on_end_phase | **no cell** |
| 3154 | on_standby_tick, on_summon_or_flip | **no cell** |
| 3157 | can_activate, can_direct_attack, f5736f0, f5a1f30, on_attack_declare, on_battle_damage, resolve | **no cell** |
| 3158 | on_standby_tick | **no cell** |
| 3159 | on_summon_or_flip, special_summon | **no cell** |
| 3166 | can_activate, chain_response_speed, on_continuous_enforce, resolve | **no cell** |
| 3174 | can_activate, on_summon_or_flip, resolve, special_summon | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3175 | can_normal_summon | **no cell** |
| 3260 | modify_continuous | **no cell** |
| 3261 | modify_continuous | **no cell** |
| 3262 | modify_continuous | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3263 | apply_bp_end_positions, on_attack_declare, on_battle_end, on_destroyed | **no cell** |
| 3264 | on_summon_or_flip | **no cell** |
| 3265 | can_activate, resolve | **no cell** |
| 3266 | modify_continuous, on_fusion_summon, on_summon_or_flip | **no cell** |
| 3267 | on_fusion_summon, on_summon_or_flip | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3268 | on_continuous_enforce, on_summon_or_flip, resolve | **no cell** |
| 3269 | apply_bp_end_positions, on_destroyed | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3270 | on_battle_damage | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3271 | on_summon_or_flip | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3272 | can_activate, can_normal_summon, on_battle_damage, resolve | an existing harness cell (audit column "cell"), not re-run in this lane |
| 3273 | on_summon_or_flip | GREEN in this lane (cell in `game/tests/duel_harness/lane_heroes12_*.json`) |
| 3278 | can_activate, on_continuous_enforce, resolve | **no cell** |

## The vanilla column, measured (2026-12-09)

`lane_heroes12_vanillas.json` drives each of the four vanillas through the engine's own Normal Summon
(`core_hand_action` action 0) and asserts the arrival, the printed ATK and that neither player's LP moves:
**2555 Avian (1000), 2557 Burstinatrix (1200), 2558 Clayman (800), 2566 Sparkman — all GREEN**, no optional window
offered (the declared `answers`/`list_picks` are reported unused, which is itself the evidence that nothing fired).
So "no hook" is CORRECT for those four, not a missing implementation.

**2561 Neos was removed from that file, not measured.** It is Level 7, so a Normal Summon needs Tributes; the cell
declared none and the summon never completed (`field.any:2561 false`, `atk 0`) — a cell defect, exactly the trap the
README names ("a card that needs tributes cannot be Normal Summoned by a cell without opening the tribute dialog").
A correct 2561 cell needs two Tributes on the board plus the tribute picks, or should test the Contact Fusion route
that is already measured by the Neos cells. Its RED is NOT a card finding.
