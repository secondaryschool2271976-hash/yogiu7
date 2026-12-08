# Every family: how much is measured, and where (2026-12-08)

One question, one table: for each card family, how much of it is measured, and where is that measurement.

## The tree and the harness these numbers come from

- **Tree: `origin/build-100`, tip `f43852a9` (version 0.1.0-Abdo.135).**
- **Harness: `game/tests/duel_harness/duel_harness.gd`, md5 `a8315e4ef0cf2b07259284d4f6a334b1`, 12853 lines.**

That is the same harness md5 the accepted Legendary file was cut on. It named build-100 tip `c01dc086`
on the .115 line; the tip has since moved to .135 and the harness file has not changed, so the Legendary
numbers carry over without a re-run. Everything else on this page that came from an older tree is marked
with that tree in its own row and its own column. **No column here adds numbers from two trees together.**

### Every tree these numbers came from

| tree | harness md5 | lines | what it supplied |
|---|---|---|---|
| build-100 `f43852a9` | `a8315e4e` | 12853 | Legendary 3500-3513 (all arms), fixture inventory, field and HERO fixtures as committed |
| legfam-corpus `9221f533` | `13e2ad18` | 13123 | recut `sanct_attack` cells, `legfam_3502`, `legfam_nethand`, `ids_census_scope` |
| reference `354a4da8` | `fa9c0f6f` | 4289 | the rig notes themselves, the corpus sweep record; carries an older harness, so no card verdict is quoted from it |
| build-100 `1d6c5b71` (.115) | `8904293d` | 12073 | HERO Fusion clauses (`hero-fusion-effects.md`) |
| `605eff2e` / `b6ae2a2e` | `2fa50034` | 11970 | HERO_IDS fix, ritual re-runs |
| `d9391ad6` (record-only-harness) | `211189c2` | 12216 | HERO trigger classes, Fusion register |
| `2de36a24` | `64a265dc` | 12822 | designation class (2590, 2567, 3158) |
| field-spell-b94 | `66aef647` | 7358 | Field Spell per-mode matrix (yugi census on `8eeb4a18`) |
| `48eab53` (record-only-harness) | `086eba6e` | - | 147-cell record-only review |
| `51a80c9d` | - | - | `bls_collision` ritual cells |
| `bb70dd70` + census patch | `021b992b` | - | id census scope |
| `55e9f65` (b74/flags) | - | - | the 19-file xvfb audit that touched `silent_swordsman.json` |

A harness md5 alone is not a build. Each number below names the tree it was measured on.

## How a cell was allowed to count

Two shapes are excluded from every "measured" number on this page, because both produced wrong numbers
on 2026-12-07/08 (six instances, listed in the accepted Legendary file's gap 5):

1. **A record-only cell is not a pass.** A cell that declares no claim has no verdict. 147 such cells
   exist in the corpus; the review of them (`RECORD_ONLY_REVIEW.md`, tree `48eab53`) found 17 whose claim
   could be verified GREEN, 1 that measured RED (2626 Reactor Slime), 24 decided but not applied,
   39 unreadable, 54 whose name states no outcome, 12 named unsure.
2. **A cell whose declared answers do not match a prompt its fixture opens is not a pass.** The six:
   `loh_second_refused_no_spell_left_NOT_once_proof`, `opt_hsd_hand_once`, the `kt`/`kc_attack_declare_*`
   pair (the unsupported `clear_engine_dialog` key), `joey_loh` (two picks declared for a four-pick
   window), `joey_ctd_grave_banish` (answered row 1 while the expect named row 0's card), and
   `legfam_3502`'s control. The `kt`/`kc` pair was recut onto `sanct_attack` (`legfam_attack2.json`,
   legfam-corpus) and is counted there, not at the old name.

Where a cell is named below it is one that either has a stated verdict in a report, or a committed
fixture with no verdict yet (and then it says so).

## The table

Roster is the card count of the family. "Measured" means a card with at least one cell that ran and
carried a claim. A family whose cells are all gate-level (`can_activate` only) is marked as gate-level,
because that is a weaker claim than a resolution.

| family | roster (source) | measured (cards) | offline yugi | offline kaiba | offline joey | online | tree(s) | where |
|---|---|---|---|---|---|---|---|---|
| **HERO** (Elemental HERO set) | 77 = 48 Fusion + 24 Effect + 5 Normal (card-lane-yubel, §Fusion pass and §HERO_IDS) | 10 of 24 effect monsters, 17 of 48 Fusions, 0 of 5 Normal = **27 of 77**, across four trees (3293 Neo Space Connector is measured too but is not one of the 77) | yes | partial: 3293 only (4 cells) | 3293 only (3 cells) | 3293 only (4 net cells on yugi, 4 on kaiba) | `d9391ad6` `211189c2`, `1d6c5b71` `8904293d`, `2de36a24` `64a265dc`, hero-census | `hero_*.json` 41 files / 170 cells; `card-lane-yubel` §§HERO_IDS, Normal Summon class, Fusion pass, Fusion register; `hero-fusion-effects.md`; `hero14_3293_MATRIX.md` |
| **Legendary Knights** | 3 (3500, 3501, 3502) | 3 of 3, with one clause open on 3502 | 3 of 3 | 3 of 3 | 2 of 3 (3501's joey cell is committed, no verdict in the accepted record) | 0 of 3 | build-100 `a8315e4e`; recut cells on legfam-corpus `13e2ad18` | `leg_all`, `leg_kh`, `leg_loh`, `leg_opt`, `leg7_*`, `legfam_attack2/3/4`; accepted Legendary file rows 3500-3502 |
| **Legendary Dragons** | 3 (3503, 3504, 3505) | 3 of 3 | 3 of 3 | 3 of 3 | 2 of 3 (3503 not run on joey) | 1 of 3 (3505) | build-100 `a8315e4e`; 3505 online on legfam-corpus `13e2ad18` | `leg_all`, `leg_opt`, `leg7_green_*`, `leg_net`, `legfam_nethand` |
| **Legendary support (3506-3513)** | 8 | 8 of 8 | 8 of 8 | 8 of 8 | 0 of 8 | 1 of 8 (3506) | build-100 `a8315e4e` | `leg_loh`, `leg7_green_a..i`, `leg_net`; `leg7_GAPS.md` |
| **Horus** | 13 = 2590-2593 + King's Sarcophagus line 3400-3408 (extra_cards.json) | 12 of 13; 8 cards gate-level only, 6 closed on the real scene, and 3406 only as a negative control | yes | no | no | no | horus-cells-b94 (`horus_rig_cells.md`); `2de36a24` for 2590; build-100 for `spellimm` | `horus_batch.json` 16 cells, `horus_3400.json`, `probe_horus_*.json`, `spellimm.json`; `horus_rig_cells.md`; `designation-coverage-table.md` |
| **Ojama** | 13 (extra_cards.json: 2999, 3015, 3095, 3177-3181, 1924, 3252-3255) | 7 of 13 with a recorded verdict | yes (batch `16d00ba`, real clicks) | no | yes (6 battle cells) | 2 cards (3180 zone locks, 3015 tokens on the two-client rig) | `16d00ba` batch; record-only-fixtures for the joey cells | `ojama.json` (10 cells), `ojama_trio.json`, `ojama_plain_joey*`, `ojama_joey_battle`; `EDIT_BLOCKS_2026-12-06.md`; PROJECT_RECORD D33; REFERENCE F32 |
| **Rituals** | 22 Ritual Spells (merged-table subcategory count); 6 Ritual monsters in the custom pool | 7 of 22 Spells, 8 monsters | yes | no | no (menu-sweep fixture only, no verdict) | no | `e393845` `69ff8afd`, `b6ae2a2e`/`605eff2e` `2fa50034`, `51a80c9d` | `card-lane-yubel` §§Ritual Spells 1-4, re-runs; `bls_collision.json` (4 cells, 15 asserts, 0 RED); `ritual_named_monster.json`, `ritual_rebirth_nephthys.json` |
| **Fusion** | 99 Fusion monsters in the custom pool; the Elemental HERO subset is 48 | 17 of 48 E-HERO Fusions have a cell; 6 class routes measured with controls; **51 non-E-HERO Fusions: no cell found** | yes | no | no | no | `d9391ad6` `211189c2`, `1d6c5b71` `8904293d`, fusion hook `1d3c6b6b` | `poly_*.json` 19 files / 70 cells; `card-lane-yubel` §Fusion register, §Recipe census; `hero-fusion-effects.md` |
| **Silent Swordsmen** | 5 (2639, 2640, 2641, 2642, 2643) | **0 as a family** (one class finding on 2639, see gaps) | not measured | not run | not measured | not run | `55e9f65` (audit only) | `silent_sw.json`, `silent_swordsman.json`, `silent_swordsman_2639.json`, `silent_sw_joey.json`, `swords_woman_joey.json`: 8 cells, 3 of them record-only |
| **Spell lane** | 390 Spells by subtype: 178 normal, 76 equip, 51 continuous, 36 quickplay, 27 field, 22 ritual (build-line, merged 1922-card table) | **0 per-card verdicts**; only a static census exists (183 ids, 166 cases, 166 routed in `custom_effects_spells.gd`) | not measured | not measured | not measured | not measured | census on legfam-corpus `13e2ad18`; corrected scope at `021b992b` | `ids_census` / `ids_census_scope.json`; `build-line` §Spell/trap sub filters; false-greens §10 |
| **Field Spells** | 27 in the merged table; 24 in the census; 21 in the per-mode matrix | 24 of 27 (3 census rows carry a red clause) | 20 green / 1 red of 21 | 17 green / 3 red / 1 not drivable | **0 measured, 21 not drivable** (instrument) | 0, the harness cannot drive online | field-spell-b94 `66aef647` (yugi census `8eeb4a18`) | `field_spell_census_table.md`, `field_spell_matrix.md`; `field_*.json` 29 files / 101 cells |
| **Offline arm** | - | yugi: every family above except Silent Swordsmen and the Spell lane; kaiba: Legendary, Field Spells, 3293, HERO partial; joey: Legendary 10 cells, Ojama 6, 3293 3, Field Spells 0 (not drivable), Horus 0, Rituals 0 | - | - | - | - | as per row | - |
| **Online arm** | - | 12 net fixtures / 34 cells; recorded online verdicts for 2 Legendary cards (3505, 3506), 1 HERO (3293, 8 cells), 2 Ojama (3180, 3015), plus 9 non-family cards (2780, 1145, 2636, 2638, 2588, 2504, 2534, 2746, 2870) | - | - | - | receiver-level only | `dna_net`, `net_negate`, `net_remote_*`, `sm_net_*`, `leg_net`, `legfam_nethand` | `online-duel-testing.md` (limits section) |

### The same table in cells

"Committed" is a prefix bucket of the fixtures in build-100 and includes probes, red-before twins and
controls, so it is not a count of measurement cells. "Verdicts" counts only cells a source states a
verdict for; where no source states a total I have written what the source does state rather than add
up names myself.

| family | fixtures / cells committed | verdicts stated by a source |
|---|---|---|
| HERO | 41 / 170 | 3 HERO_IDS cells RED then GREEN plus 3 regression cells; 5 Normal Summon cards; 9 Fusion-clause cells on `1d6c5b71`; 8 net cells on 3293. No family total is stated anywhere |
| Legendary Knights + Dragons + support | 27 / 87 (build-100); 13 files / 59 cells (legfam-corpus) | yugi 46 (45 GREEN, 1 kept as a record), kaiba 46, joey 10, online 2 |
| Horus | 6 / 32 | `horus_batch` 16 cells, executed 16, asserted 31; 11 rig cells |
| Ojama | 16 / 71 | 6 joey battle cells GREEN; the `16d00ba` batch; no total |
| Rituals | 6 / 19 | 17 ritual-table cells (5 + 5 + 5 + 1 + 1); 4 `bls_collision` cells |
| Fusion | 19 / 70 | 8 class cells with controls; 2 specific cells; no total |
| Silent Swordsmen | 5 / 8 (3 record-only) | 0 |
| Field Spells | 29 / 101 | 24 census rows; 21 per-mode rows |
| Online | 12 / 34 | 2 Legendary, 8 HERO, 2 Ojama, 9 non-family |
| Corpus sweep (`sweeps/330-410`, reference) | 174 batches | 63 trailer-complete; 85 cells judged (55 GREEN, 17 RED, 13 RECORD); 144 cells carry a printed verdict in partial logs and are not measurements |

The corpus sweep is the only family-agnostic measurement there is, and it cannot be broken down by
family from what it recorded: the notes name individual red cells, not a per-family count. It stands as
63 of 174 batches done, and 111 batches with no measurement.

## Named gaps (what is untested, and why)

1. **3502's copy clause.** The trigger is measured on both sides of its condition (`legfam_3502`: the
   question opens with an Effect Monster in the GY, does not with only a Spell). The copy itself has a
   cell now, `kh_targeted_sanct_attack_copy_then_summon` (`legfam_attack4.json`, legfam-corpus), with no
   recorded verdict. The copied flag lives in a zone-flag dict, so "the name became the target's" has no
   single-key reader. Instrument gap, not a card verdict.
2. **The id census cannot see three of these families.** `custom_legendary.gd` (3500-3513), 
   `custom_ojama.gd` (12 named constants) and `custom_effects_horus.gd` are outside what the census can
   read: the census builds its path from `custom_effects_<key>.gd`, and none of the three matches.
   Replicated over them, its own parsers report `ids=0 cases=0 routed=0 -> dead=0 PASS` for the first
   two, and `ids=281 cases=0 routed=0 -> dead=0 PASS` for Horus. So "dead=0" for Legendary, Ojama and
   Horus is a clean verdict on a file that was never examined. The corrected census (`ids_census_scope`,
   `021b992b`) prints its population: 4 of 11 files that declare card ids read, 7 not read, 50 ids in an
   unread file.
3. **No committed fixture ever invoked the census** until `ids_census_scope.json`: `grep -l '"ids_census"'
   tests/duel_harness/*.json` returned 0 files. The census numbers are a static read, not a run.
4. **Silent Swordsmen's negate has no route.** 2639 (and the Silent Magician pair, 2545, 2643, 2648, 2660,
   2741, 2772, 2785, 2965) needs the response window, and that window scans S/T zones 5-9, the turn
   player's hand quick-plays and one set monster, never monsters in zones 0-4. Measured red for 2593 on
   both sides. A family-level instrument gap: no cell can measure the clause until the window exists.
5. **Silent Swordsmen's 2640/2641 were a false-green class.** The harness installed its `answers` hook
   after field setup, so a prompt that fired during setup was auto-answered and the cell tested the
   aftermath. The 2510/2636/2640/2641 family of nine cells was this (PROJECT_RECORD T-register).
6. **Field Spells on joey: 21 cells, one instrument gap.** `st_native` is not implemented on the Joey
   engine ("ST_NATIVE not supported on Joey"), so the field card never leaves the hand and every ATK/DEF
   reads base. That is one finding, not 21 card verdicts. Kaiba's 1547 leaves a list window open at
   scenario end and is not drivable for the same class of reason.
7. **HERO's on-special-summon class route is not clean.** The deck-top declaration delivers a copy into
   the hand in both the card cell and the control, so 2560's class cannot be claimed from it.
8. **Rituals: one red was withdrawn and one residual remains.** "No tribute is paid" was an answer-gate
   hole (the cells answered the type-9 dialog instead of clicking tributes), withdrawn as a product
   defect. The substitution hole closed on `605eff2e` (5 cells, field empty, named monster stays in
   hand), and those five still print RED only because they assert the Spell stays in hand too.
9. **The accepted Legendary file contradicts itself in two rows.** Its 3504 row says "joey 2 of 3 GREEN,
   1 RED; kaiba untested", and its 3505 row says "online untested (gap 2)", while its final-state
   section says kaiba measured the same 46 cells and joey ran 10 cells all GREEN, and its addendum says
   3505 is GREEN online across two engines. I could not resolve which line is current without running
   the cells, so both are reported and neither is averaged.
10. **Horus is gate-level, not resolution-level, in its harness cells.** `horus_batch.json`'s 16 cells
    carry no `act`: they assert `can_activate` and the board. Three of them were closed on the real scene
    (RIG-SCENE-3, -4, -12) precisely because the headless cells could not answer their picks.

## What I could not measure, and why

Three families have no measurement to report at all, and one has a hole big enough to say plainly.

**Silent Swordsmen (5 cards).** Five fixtures, eight cells, three of them record-only. `silent_sw.json`
is one cell (2640 on the field, 2641 in hand, standby tick), `silent_sw_joey.json` is the same cell with
no claim, `swords_woman_joey.json` is two joey battle cells with no claim, `silent_swordsman.json` is the
Book of Moon pair, `silent_swordsman_2639.json` is the +500-per-Standby pair. One file
(`silent_swordsman.json`) appears in a 19-file xvfb audit on `55e9f65` and agreed with its earlier
headless result. No report states a verdict for any Silent Swordsman card, the negate clause has no
instrument route (gap 4), and the LV3/LV5 pair sits in a documented false-green class (gap 5). So: the
family is not measured, and the reason is not that nobody wrote cells.

**The Spell lane (390 Spells).** There is no per-card measurement of Spell cards anywhere in the tree.
What exists is a static census of one file (183 ids, 166 cases, 166 routed) which by its own correction
reads 4 of the 11 files that declare card ids, plus the subcategory count on the merged table. I read
"the Spell review" as the review of `custom_effects_spells.gd`; if a separate Spell review document was
meant, there is none in the repository, on any branch I searched.

**Fusion beyond the Elemental HERO set.** The 48 E-HERO Fusions have 16 cards with a cell, 6 class
routes with controls, a recipe census (16 of 48 cannot reach the field by any route) and a per-card code
read (24 present, 7 partial, 16 absent, 1 inert-correct). The other 51 Fusion monsters in the custom
pool have no cell I could find, so "Fusion" as a mechanic is measured on one deck's worth of Fusions.

**Ojama, the thin edge.** 7 of 13 cards have a recorded verdict. 3095 Delta Hurricane has 10 committed
cells in `ojama.json` (one plus five activation controls) with no verdict recorded in any report I read.
2999, 3252, 3253, 3254 and 3255 have no cell.

**Horus LV4 (2591).** No fixture in the tree mentions it. 2590, 2592 and 2593 each have a measurement
(designation, spell-immunity, and the negate window respectively), and the King's Sarcophagus line is
gate-level across nine cards.

## The shortest path to a fuller table

1. Run the 111 unmeasured corpus batches; they are already split into 328 three-cell batches at about
   24s each.
2. Write a claim into the 147 record-only cells (24 already have their claim decided and unapplied).
3. Give the census the population it lacks (the `census_scope` patch does this), then re-read Legendary,
   Ojama and Horus.
4. One cell per Silent Swordsman card on its own trigger, plus the response window that makes the negate
   measurable at all.
5. A per-card Spell pass, since none exists.
