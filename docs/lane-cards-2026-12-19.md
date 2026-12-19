# The 33-image card batch of 2026-12-19: what is in, what is not, and why

Lane: the 33 card photos the user sent on Telegram at 02:49 (4 messages: 10 + 10 + 10 + 3). Base commit
`6f62611` (`main` at the time this lane was cut). Instrument: Godot `4.7.stable.official.5b4e0cb0f`, duel harness
`1bf4b85b47c2e9365774f454b6405057` (24,624 lines), `--data=<repo root>`, `--game=yugi`, xvfb. Card pool
`assets/cards/extra_cards.json` 957 rows, sha256 `e8742dc1ebcb00cb` after this lane's one added row.

## 1. His rule, applied first

«اللي موجود متضيفهوش» - do not add what is already in the pool. Every one of the 33 was matched against
`extra_cards.json` by its English identity (the Arabic names differ between his print and the fan site), BEFORE
anything was built. 24 of the 33 were already there, most from the 15 Dec and 17 Dec batches. Those rows are
reported with their internal id and were not touched.

## 2. The 33, one line each

| # | name on his print | pool | internal id / why not |
|---|---|---|---|
| 1 | الخالد الأرضي تشاكو تشاليهوا | present | 3981 |
| 2 | التوأم المُطلق السراح - راكيا | present | 3982 |
| 3 | سيد الروح مُطلق السراح ياما | NOT ADDED | Link-2, no Link Summoning and no Link row in this engine (lane-nine-card-batch-2026-12-15.md §1) |
| 4 | سجن الرجس | present | 3984 |
| 5 | دمج الأرض الخالد | present | 3993 Earthbound Fusion |
| 6 | خادم الأرض جيو غريميلينا | present | 3985 |
| 7 | خادم الأرض جيو كراكن | present | 3986 |
| 8 | توكوسانو شينكيو جين | present | 3987 |
| 9 | غرفة مُطلق السراح البغيضة | present | 3988 |
| 10 | الخالد الأرضي المطلق | present | 3989 |
| 11 | سجن الأرض الخالد | present | 3994 Earthbound Prison (field spell) |
| 12 | نقش الأرض الخالد | NOT ADDED | Earthbound Geoglyph: its Tribute clause is written in Synchro terms ("treat 1 Synchro Monster as 2 Tributes", "if a Synchro Monster is Special Summoned"), and this engine has no Synchro |
| 13 | خادم الأرض جيو غراشا | NOT ADDED | Geo Grasha: Fusion whose printed material is "1 Earthbound Fusion Monster + 1 Earthbound Synchro Monster" - the Synchro half cannot exist here, so the card could never be Fusion Summoned |
| 14 | واحد مقابل واحد | present | 3952 One for One |
| 15 | إحياء الخالد الأرضي | present | 3995 |
| 16 | إتقان الروح المظلمة | present | 3996 |
| 17 | الخالد الأرضي أسلا بيسكو | present | 3997 |
| 18 | سجين الأرض حارس الأرض | present | 4005 |
| 19 | سجين الأرض سائر الخطوط | present | 4006 |
| 20 | روح شارفارا غير المقيدة | present | 4003 |
| 21 | المتعصب غير المقيد - كامرا | present | 4004 |
| 22 | سائر الخطوط الأرضي الأعظم | NOT ADDED | Earthbound Greater Linewalker: every clause needs a Synchro Monster you control and one in the GY |
| 23 | غير المقيد أوني شارا (fan print 2900/2400) | present | 3998 |
| 24 | أوني شارا غير المقيد (official print 1500/2000) | present | 3998 (same card, second print of it in the batch) |
| 25 | سجين الأرض كاسح الحجارة | present | 3999 |
| 26 | كاباك أبو الخالد الأرضي | present | 4000 |
| 27 | نوفا الأحمر الخالد من الأرض | NOT ADDED | Red Nova: its second bullet Special Summons "Red Nova Dragon" from the Extra Deck "treated as a Synchro Summon", and no Synchro route exists; also needs the "Red Dragon Archfiend" half of the archetype, which the pool does not carry |
| 28 | أورو الخالد من الأرض | present | 4001 |
| 29 | سيف الختم أوريكالكوس | present | 4002 |
| 30 | الخالد الأرضي كوسيلو | NOT ADDED (see §4) | Cusillu 33537328: its replacement is optional ("you can") and the battle destroy path answers replacements synchronously, so it cannot be honoured there without a new askable window |
| 31 | الاندماج الفائق | NOT BUILT (see §4) | Super Polymerization 48130397: needs the Fusion recipe matcher to accept the OPPONENT's field as material, which the Polymerization path does not read |
| 32 | الخالد الأرضي ككارابيهوا | BUILT AND MEASURED | 4007, see §3 |
| 33 | الخالد الأرضي ويراكوتشا راسكا | BUILT AND MEASURED | 4008, see §3b |

## 3. What was built: 4007 Earthbound Immortal Ccarayhua

- Row `4007`, index `2122`, password `79798060`, DARK Reptile Level 10, 2800/1800, pack 7, `custom_effect: true`.
  `prop` computed from the packing the pool already uses: `def/10 | atk/10<<9 | class<<18 | race<<20 | level<<25 | attr<<29`
  (verified against 4001, 3981, 3999 before use).
- Art: `card_art_b64.json` entry `ad_79798060`, 200x290 WEBP from the Arab-Duelists face
  (`arab-duelists.com/media/cards/79798060.jpg`), the same source and size as the pack's other faces. Arabic name and
  text from his photo (the site prints كارهوا where his print reads ككارابيهوا; his print wins).
- Effect: `4007` added to `EB_IMMORTAL_IDS` (the four shared Immortal clauses), and its own clause in
  `CustomEffectsMonsters2.on_destroyed`: "If this card is destroyed by a card effect, except by its own effect:
  Destroy all cards on the field." Mandatory, so no ask. Three exclusions read at the one hook that carries them:
  `by_battle` (a battle destruction is not a card effect), `was_tributed_for_p` (a Tribute is not a destruction), and
  the `eb_self_left` stamp the no-Field-Spell self-destruct writes before it fires (its own effect; the stamp is
  consumed here so it cannot silence a later destruction in the same turn). Both fields, zones 0-9.
- Measured: `tests/duel_harness/lane_ccarayhua_4007.json`, 3 cells, `EXIT code=0`, `asserted=6`, `expect_fail_ran=1`.
  MUTANT (asserting the opponent's 2000 survives) is RED as it must be; the claim is GREEN on four keys (opponent's
  2000 and 37 gone, the Field Spell 3994 gone, 4007 in the GY); the CONTROL (same board and act, 4001 Uru destroyed
  instead) is GREEN with the opponent's monster standing.
- Regression: `probe_earthbound_fusions.json` re-run on the same tree after the change, `EXIT code=0`, 3 cells GREEN.

## 3b. What was built: 4008 Earthbound Immortal Wiraqocha Rasca

- Row `4008`, index `2123`, password `41181774`, DARK Winged Beast Level 10, 100/100, pack 7, same `prop` packing.
  Art `ad_41181774` in `card_art_b64.json`, 200x290 WEBP from the Arab-Duelists face.
- Effect: `4008` in `EB_IMMORTAL_IDS` for the four shared clauses, plus its Normal Summon arm in
  `on_summon_or_flip`. Mandatory, so the question is HOW MANY: the cap is the smallest of 3, the cards you control and
  the opponent's hand, the count is asked once, `pick_zones_then` takes exactly that many, then each is spun to the
  Deck with `spin_zone`, the Deck is shuffled, `discard_random` takes the same number from the opponent's hand, and
  the ATK gain is `add_stat_mod(..., until_ep = false)` for 1000 per card actually DISCARDED - the printed "or as many
  as possible" read where it bites.
- Measured: `tests/duel_harness/lane_wiraqocha_4008.json`, 3 cells, `EXIT code=0`, `asserted=4`. MUTANT (ATK still 100)
  RED as it must be (read 1100); claim GREEN (2000 left the field into the owner's Deck, 4008 reads 1100); CONTROL
  (4001 Uru summoned the same way) GREEN at 3000. Not measured: the counts 2 and 3, and the short-hand cap.
- Regression after both cards: `lane_ccarayhua_4007.json` + `probe_earthbound_fusions.json` in one run, 6 cells,
  `EXIT code=0`, no RED and no REFUSED.

## 4. What this run did not do, and why

- **Cusillu (33537328)**: "If this card would be destroyed by battle, you can Tribute 1 other monster instead" is an
  OPTIONAL replacement, and the battle destroy path answers replacements synchronously. The tree's own record is the
  comment on `destruction_replacement_picks`: "3137 is NOT here any more: its text says 'you can', and this entry
  point answers synchronously without asking. It runs from the destroyed hook instead, where the question can be put"
  - and by the destroyed hook the monster is already gone, so that route cannot save it either. Honouring Cusillu
  needs an askable pre-destruction window in the battle port (the change whose first attempt asked twice and spent
  3137 without keeping the Dragon), which is a battle-path change with its own cells, not a card arm.
- **Super Polymerization (48130397)**: not attempted. The only Extra Deck route is the fusion matcher
  (`duel_port_e.gd:349`: fusion flag, then recipe tables), and it reads YOUR materials. Teaching it to read the
  opponent's field changes the matcher and the material pick list for every Fusion in the game - not one edit.
- The 23 distinct rows that already existed are NOT re-measured here; 13 of them carry "NEVER RUN" in their own
  `_note`.
- The 24 present rows are NOT re-measured here. Their own `_note` fields say "NEVER RUN" for the 15/17 Dec additions,
  so "in the pool" is the only claim this lane makes about them.

## 5. A harness fact worth keeping

**List a Field Spell BEFORE the Immortal in a fixture's `field`.** Measured 2026-12-19 (probe E): an Earthbound
Immortal listed ahead of its Field Spell is destroyed by its own "no face-up Field Spell" clause during setup, before
the Field Spell lands - the board then reads empty and the cell is refused with FIELD ENTRY LOST AT SETUP. With the
Field Spell first the same board loads. This is the setup order, not the card.

## 6. The thirteen "NEVER RUN" rows, measured (same night, second pass)

Instrument unchanged: Godot `4.7.stable.official.5b4e0cb0f`, harness `1bf4b85b47c2e9365774f454b6405057`,
`--data=<repo root>`, `--game=yugi`, xvfb. Nothing in this section was fixed: this is a measurement pass.

| id | card | verdict | what was measured / what the red is |
|---|---|---|---|
| 3981 | Chacu Challhua | **RED** | the once-per-turn burn is NOT OFFERED: `can_activate: false`, so the act is refused and the opponent's LP stays 8000. Its printed DEF reads 2400 on the field (probe: `p0.def.0` held 2400), so the gate that refuses is not the card's data. `lane_eb_neverrun_c.json` |
| 3993 | Earthbound Fusion | GREEN | Geo Gremlina 3985 Fusion Summoned from the Extra Deck, materials 3981 + 2628 to the GY, 3993 to the GY. `lane_eb_3993.json`, mutant RED as it must be |
| 3995 | Earthbound Immortal Revival | GREEN | existing fixture `earthbound_17dec_3995_3996.json`: claim GREEN (8 assertions) + two controls GREEN |
| 3996 | Dark Spirit's Mastery | GREEN | same fixture: claim GREEN (5 assertions) + control GREEN |
| 3997 | Aslla piscu | GREEN | destroyed by a card effect: the opponent's two face-up monsters destroyed and 1600 dealt. `lane_eb_neverrun_a.json` |
| 3998 | Unchained Oni of Shara | **RED** | the hand ignition is NOT OFFERED: `can_activate: false` with 4001 (a Fiend) in the hand and 2000 on the field to destroy. Nothing happened. `lane_eb_neverrun_c.json` |
| 3999 | Stone Sweeper | GREEN | discard: 4006 Line Walker added from the Deck, 3999 in the GY. `lane_eb_neverrun_b.json` |
| 4000 | Ccapac Apu | NOT MEASURED | the clause is a battle-destruction burn and needs a battle cell; not built in this pass |
| 4001 | Uru | GREEN | Tribute 1 other monster, took control of the opponent's 37 until the End Phase. `lane_eb_neverrun_b.json` |
| 4003 | Sharvara | GREEN | hand ignition: the face-down card was destroyed and 4003 Special Summoned. `lane_eb_neverrun_b.json` |
| 4004 | Kamra | NOT MEASURED | hand ignition with up to 3 targets and three type-based follow-ups; the fixture is a real piece of work and was not built in this pass |
| 4005 | Ground Keeper | GREEN | Normal Summon: 3999 Special Summoned from the Deck. `lane_eb_neverrun_a.json` |
| 4006 | Line Walker | GREEN | Normal Summon: 3994 added from the Deck to the hand. `lane_eb_neverrun_a.json` |

Counts: **9 GREEN, 2 RED, 2 not measured.**

Two harness facts this pass paid for, worth keeping:
- `deck_top` is a list PER PLAYER (`[[3999], []]`); a bare id aborts the loader and the pre-flight rejects the cell.
- A pick window that never opens (because the only legal candidate is auto-taken) turns a declared `list_picks` into
  R-DU. Declare only the picks the engine actually asks for.

## 7. The 3981 red: cause found, fixed, and everything re-measured

**Cause.** 3981 was missing from `CustomEffectsMonsters2.IDS`. `handles(cid)` reads that table and
`CustomCardEffects.can_activate` only reaches the monsters2 arms when it is true, so the dispatcher never arrived at
any 3981 arm - the burn, the Defense-Position Battle Phase skip, the shared block's can_activate. The card sat in the
pool looking implemented and was dead. The arm's own gate was never the problem: its DEF read 2400 on the field.

**Fix.** 3981, 4007 and 4008 added to `IDS` (the two cards this lane added were in the same class: they worked only
through the unconditionally-dispatched hooks, on_destroyed and on_summon_or_flip).

**Audit of the rest of the table.** 350 entries, 168 ids with a `cid ==` arm; four ids have an arm and no IDS entry:
**3211, 3230, 3232, 3934**. None of the four has a `can_activate` or `resolve` arm, so all four work today through the
unconditionally-dispatched hooks - the same shape 4007/4008 had. They are NOT added here: each needs its own cells
before it is registered, and that is a separate row.

**Re-measured after the change, every one of the thirteen plus both new cards:**

| cell file | cells | verdict |
|---|---|---|
| `lane_eb_neverrun_c.json` (3997, 3981, 3998) | 6 | 3997 GREEN, **3981 GREEN** (burn 1200, mutant RED), 3998 REFUSED |
| `lane_eb_neverrun_b.json` (4001, 4003, 3999) | 6 | all GREEN, mutants RED |
| `lane_eb_neverrun_a.json` (4005, 4006) | 4 | all GREEN, mutants RED |
| `lane_eb_3993.json` | 2 | GREEN, mutant RED |
| `earthbound_17dec_3995_3996.json` | 6 | 5 GREEN, EXIT code=0 |
| `lane_ccarayhua_4007.json` + `lane_wiraqocha_4008.json` | 6 | all GREEN after the IDS change, mutants RED |

Twelve of the thirteen are now GREEN. The thirteenth, **3998, is REFUSED**: its optional prompt is answered by the
ENGINE, and the harness refuses to credit a choice a player did not make (R-AA), so no cell can carry the claim in
this shape. What the probes do show, measured: with 3999 or 4004 as the Fiend in hand the effect is offered and
resolves (the Fiend is Special Summoned and one card you control is destroyed); with **4001** in hand the same board
is never offered. That inconsistency is the open row on 3998, and it is not the same defect as 3981's.

## 8. The last two: 4000 and 4004 measured

- **4000 Ccapac Apu** (`lane_eb_4000.json`): 4000 attacks Gaia (2300 ATK) in Attack Position. The opponent takes 700
  battle damage plus 2300 for the destroyed monster's original ATK - LP 5000 - and the mutant asserting the battle
  damage alone (7300) is RED as it must be. **GREEN.** One measurement note: the field key was dropped on purpose,
  because the zone read still shows the destroyed monster after the battle even though the LP arithmetic proves it
  died; the engine moves the card after that read.
- **4004 Kamra** (`lane_eb_4004.json`): from the hand it destroyed the card I controlled and Special Summoned itself;
  mutant RED. **GREEN** for the destroy-and-Summon half. Not measured: the three type-based follow-ups (draw / change
  battle position / destroy another card) - they are optional and the engine answers its own prompt, which R-AA
  refuses to credit.

## 9. Where the thirteen stand

Twelve GREEN, one REFUSED and not for a card reason: **3998** works (with a genuine Fiend in hand it is offered and
resolves) but its optional prompt is answered by the engine, so no cell can carry the claim. 4000 and 4004 are GREEN
now too. Two correction notes for the record: 4001 Uru is an INSECT (official data and the pool row agree), so the
earlier "4001 in hand is refused" observation was a wrong premise in my own probe, not a defect in 3998's arm; and the
four ids still outside `IDS` (3211, 3230, 3232, 3934) are arm-only in unconditionally-dispatched hooks, each waiting
for its own cells.

## 10. Correction: the four ids are not dead, and the audit that said so was wrong

After 3981 was registered I reported that 3211, 3230, 3232 and 3934 had "an arm and no IDS entry". That was my
error: I compared the arms against `IDS` alone. `handles(cid)` is `cid in IDS or cid in HOOK_ONLY_IDS or
CONTACT_FUSION_RECIPES.has(cid)`, and the file's own comment says so - "that is why 3230 Yubel and 3184
Darkbright work with no IDS line". All four are registered: **3211** through CONTACT_FUSION_RECIPES, **3230,
3232, 3934** through HOOK_ONLY_IDS.

The corrected audit, run over every family file (`custom_effects_*.gd` plus `extra_card_effects.gd`): an id with a
`cid ==` arm that its own `handles()` does not cover - **zero, everywhere**. `monsters_1`'s five apparent orphans
(2993, 3216, 3220, 3281, 3906) are all in `monsters_2`'s IDS, and `spells`' 1532 is special-cased inside its own
`handles()` (`return cid in IDS or cid == 1532`).

So 3981 was a genuine one-off, it is fixed, and no card in these tables is dead by registration today.

## 11. Two rules the handlers in this batch taught, both about patches rather than cards

**Check the anchor the previous handler used before cutting the next one.** Two patches that each insert an arm at
the same point in the same function each apply alone and NEITHER applies on top of the other, in either order - the
second one's context lines are the first one's added lines. Found by cutting 3987 while 3984 was still unlanded: both
had been written to insert immediately before the `if cid == 3993 and loc == LOC_GRAVE` arms in
`custom_effects_spells.gd`'s `can_activate` and `resolve`, and both orders were tested and failed. Moving 3987's
insertion two arms down, before the `if cid == 3995` arms, made the two compose in either order. Cheap to fix when
cutting, expensive when landing: the failure arrives in the run queue one patch at a time and looks like the tree's
fault.

**The revert follows the dispatch.** A red-first proof is only a proof if the reverted state actually stops the
card from working, so the revert has to remove whatever the dispatch reads:

- A Spell or Trap reached through `handles()` reverts by REMOVING THE IDS LINE. That is what makes
  `can_activate`/`resolve` unreachable, and it is the 3984 and 3987 shape.
- A trigger dispatched by card id straight from the ports - `CustomEffectsMonsters2.on_destroyed`, reached from
  `duel_port_e.gd:144`/`:186` and `duel_port_m.gd:1484`/`:1489` without consulting `handles()` - reverts by REMOVING
  THE WHOLE ARM. Dropping only its IDS line would leave the arm live and the cell GREEN under the revert, which reads
  as a working card to anyone scanning verdicts and is the exact opposite of the proof. That is the 3982 clause B
  shape, and its reverted run must be read that way if it comes back green.
