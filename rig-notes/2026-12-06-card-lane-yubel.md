# Card lane (card-fixes) - 2026-12-06, Yubel battle clauses

Base: e393845 (next-build-94-chatpanel). Harness md5 69ff8afd32a0d0e1c20fea077b5e349f, 10858 lines.
Fixture: tests/duel_harness/yubel_battle.json, 3 cells, all `ai_battle` with turn_p 1: P0 holds the Yubel card in
ATTACK position (c:0), P1 attacks with 2556 Elemental HERO Bubbleman (800 ATK).

## Red-before (pristine e393845, no code changes)
This is a FIRST RUN on the untouched tree, not a rebuild of the code. It is the stronger red-before: a fixture that
has never seen the new code cannot have been tuned to fail.
- 3230 Yubel: 3 of 3 effect asserts RED, control GREEN. P0 lp 7200, P1 lp 8000, 3230 in P0 GY.
- 3232 Spirit of Yubel: 2 of 2 RED, control GREEN. P0 lp 7200, 3232 in GY.
- 3234 Yubel - The Ultimate Nightmare: 4 of 4 RED. This cell carries NO control assert: the one it had
  (p0.atk.0 == 0) could not tell a live 3234 from an empty zone, so it was removed rather than kept as decoration. P0 lp 7200, attacker 2556 still on the field.
Log: yubel_red_before.log (attached to main).

## Green-after (code in this branch)
3 of 3 cells GREEN, 11 asserts (4 + 3 + 4), guards 0. 3230 and 3232 keep their monster and P0 lp 8000; 3230 and
3234 put P1 at 7200 (the attacker's 800 ATK reflected); 3234 also destroys the attacker (2556 in P1 GY).
Log: yubel_green_after.log (attached to main).

## Code
- duel/core/custom_duel_ops.gd: `YUBEL_BATTLE_IDS` and `yubel_battle_protected()`, read by `battle_indestructible`
  and by the `by_battle` branch of `destroy_zone`.
- duel/core/custom_card_effects.gd: `battle_damage_blocked` returns true for those ids; `on_damage_calc` 3230
  reflects the attacker's ATK to the attacker's controller; `on_battle_end` 3234 inflicts the opponent monster's ATK
  and destroys it.
- Patch: yubel-rebuild-e393845.patch, md5 a2b3b190f1799c3b9970dcfe6917f736, 99 lines.

## Pushed
- Code: branch `card-fix-yubel` on origin, commit 0cb7376 (pushed).
- This note: rig-notes/2026-12-06-card-lane-yubel.md on `reference`.

## Named gaps (not implemented, not measured)
- 3232's hand Special Summon on an attack declaration, and its add/Set Spell-Trap clause.
- 3234's own summon procedure ("must be Special Summoned by Yubel - Terror Incarnate").
- 3230's End Phase tribute-or-destroy, and 3231's Special Summon when 3230 is destroyed.
- 3231 and 3233 are untouched entirely.
- 3234 as the attacker is unmeasured; the only cells here have it as the defender.

## Correction to the older note, environment
The data pack carries its own data/ folder. The working --data root is /tmp/pckdata/data/data, NOT
/tmp/pckdata/data. With the wrong root the harness pre-flight passes and every cell dies at "Duel.create failed".
A cell costs about 6.5s; the project needs one --import pass (or a copied .godot) before the first run.

## Ask-queue base cut (d4bcfb9d, 2421 lines, md5 ace25805eea9a0d26d63c25555b096d8)
Applied clean on a pristine e393845. Branch card-fix-askqueue-base, commit 5a108b2, pushed.
- Red-before (same fixture, pristine e393845): 4 of 4 cells RED, 15 failure events.
- Green-after on the cut: 4 of 4 cells GREEN, 13 asserts, queued_asks=4 queued_piles=0.
Logs: askq_base_red_before.log, askq_base_green_after.log.
