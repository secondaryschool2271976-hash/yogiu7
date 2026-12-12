# Historical HERO 32: final offline samples

Run on `d9494690ef21bc582aeed0db3228f859b10b5afc`, strict X11, harness `84f33e3fa2e65a6c2db22a5d44deb1a5` (20,231 lines).

| ID | Sampled claim | Yugi / Kaiba / Joey |
|---|---|---|
| 3215 | Grandmerge via Miracle Fusion spends two named Normal HERO materials and reads 1800 ATK and DEF. | +6 / +6 / +6 |
| 3230 | With no tribute candidate, Yubel destroys itself on a supplied End Phase hook. | +2 / +2 / +2 |
| 3231 | Generic GY Special Summon refuses Terror Incarnate, while the same primitive successfully summons Avian. | +3 / +3 / +3 |
| 3231 | With it legally present for the supplied hook, the End Phase destroys the other monster on each side. | +5 / +5 / UNMEASURED |
| 3232 | Destruction enables revival of Yubel from the GY after the fixture answers Yes. | +2 / +2 / +2 |
| 3233 | Loving Defender's supplied Damage Step end with seeded battlers burns for Bubbleman's 800 ATK and banishes it. | +4 / +4 / +4 |
| 3234 | Generic GY Special Summon refuses the Ultimate Nightmare, while the same primitive successfully summons Avian. | +3 / +3 / +3 |
| 3235 | On a legal Miracle Fusion, Necroid Shaman destroys the opponent's only field monster and revives their Avian to their side. | +5 / +5 / +5 |

These are sampled clauses, not full-card verdicts. The Fusion cases use the handler for a real Miracle Fusion, not native Polymerization or Fusion Gate. Necroid's revival uses the seeded Graveyard's order. Grandmerge's battle-triggered Tribute/summon and attack restrictions are independent. Loving Defender's seeded Damage Step hook does not prove Fusion, battle input, or protection. The 3232 answer was consumed by the end-of-cell pump on all three engines (`pump_at_end+1`); this proves the resulting board, not prompt timing. The supplied End Phase on Joey needs `p16_steps phase` for 3230 because the standalone `end_phase_tick` hands the product hook the adapter rather than the native engine. The separate Joey 3231 End Phase fixture cannot be scored: generic jplace refused to place it because this card requires its named summon procedure. This is a setup gap, not a failed effect. The generic-summon tests do not prove the positive named procedures.

Across the lane's separately pinned offline runs, each of the historical 32 has at least one cited three-engine verdict. Favorite Hero has a confirmed Joey-only red on its ATK modifier, recorded separately. No online claims. The later tip was not treated as equivalent to these snapshots. Do not infer closure of all clauses or of the six-mode goal from this sample.
