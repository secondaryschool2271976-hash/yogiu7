# Reds ledger, 2026-12-07/08 (harness a8315e4e, worktree origin/build-100 6053f299)

## INDEX - one line per section, its status, and the number that makes it worth reading
1  oc_1414_mon/nm, unread act key `list_marks`        OPEN (fixture side)     2 cells; 2 of 647 files use the key
2  ojama_match, dialog msg 204 left open              OPEN (fixture side)     1 cell
3  ojama_match, PUMP GAP on declared list_picks       OPEN (fixture side)     1 cell
4  ojama_match control, pump gap + guard kept         OPEN (fixture side)     1 cell
5  zone class: card at loc field, no act.z            OPEN (fixture side)     8 cells in 4 fixtures
6  p19_3039 Kelbek, same zone class                   OPEN (fixture side)     1 cell; its DEF sibling is GREEN
7  c16_2902_noatk, PF08 pre-flight rejection          OPEN (fixture defect)   1 cell, never measurable
8  p1_b27: 2 zone-class + 2 expect refutations         MIXED                   4 of 12 cells RED
9  card-side reads of 2641 and 3061                   SUPERSEDED except 3061  3061 still unattributed
10 2641 probe: flag present, source lost              SETTLED (engine defect) 1 card, mechanism named
11 p20_3059, open list window                         OPEN (fixture side)     2 of 2 cells RED
12 instrument lesson: two greps read as an absence    SETTLED                 doc amended, md5 60ff64b2
13 class confirmed on 2637; fix attempt inert         OPEN (next build)       2 cards; 12 prompt entry points
14 fixture-side class 3: SS1 wrong number, HOR2 undeclared control   CLOSED   spellimm 3 of 3 GREEN
15 the four deferred-callback wrappers: call sites    OPEN (own entry)        15 call sites, 12 functions, 1 dead counter
16 the four pre-flight rejects, named                 REJECTED (permanent)    4 fixtures, 8 cells, in every denominator

# Reds found by the sweep, 2026-12-07/08 (harness a8315e4e, worktree origin/build-100 6053f299)

Each row: fixture, cell, printed cause line, counters. Nothing here is classified as a card
defect until the expect that names the card behaviour has been read.

## 1. oc_1414_mon / oc_1414_nm - RED, cause named by the harness itself
- `!! UNKNOWN ACT KEY 'list_marks' in '<cell>': no code in this file reads it, so a gate it was
  meant to set was never set and this cell would be credited for a drive that did not happen`
- `!! UNDECLARED GUARD: 1 guard(s) past the declared expect_guards=0`
- counters: mon failure_events+2 guards+1 asserted+5 (43.9s); nm failure_events+2 guards+1 asserted+4 (38.7s)
- no `!! expected ... got ...` line in either log, so no declared expect was refuted in the log
- `list_marks` is written inside the `act` dict. Readers in the tree: ui_kitab.gd:583 / :724 / :734,
  where it is an arg of a kitab UI command (`_arg("list_marks")`). duel_harness.gd:576 records
  kitab_cases.json as "none in this tree (checked 2026-12-06)". 2 of 647 scenario files use the key.
- instrument side: the guard is live. `_key_registry()` :390-413 builds the key set by regex over the
  harness's own source; the run printed `ACT/STEP KEYS: 537 handled keys`; `_check_dict_keys` :415-425
  names the key, charges guard_failures, and charges failures only under --strict.

## 2. ojama_match '3181 Match: Green is the only monster named Green ...'
- `!! PROMPT LEFT OPEN at scenario end ... (a dialog is still open: { "type": 1, "msg": 204, ...,
  "response_prompt": true })`: the cell stops waiting and everything after it never ran
- counters: failure_events+2 guards+1 asserted+1
- msg 204 is the same dialog probed on 2026-12-08 with dbg_eng (horus_batch[9] answers it GREEN),
  so this is a cell that neither answers it nor declares allow_open_prompt.

## 3. ojama_match '3181 Match GY effect: a banished Ojama King goes back to the Extra Deck ...'
- `!! PUMP GAP ...: 1 of 1 declared list_picks were never used (no list window opened for them)`
- counters: failure_events+1 guards+1 asserted+6
- the pump gap is NAMED here, so the instrument can report this class; the drive never happened.

## 4. ojama_match '3181 control: Extra Deck expectation inverted (must fail)'
- `!! PUMP GAP ... 1 of 1 declared list_picks were never used`
- `!! expected (CONTROL, must fail) p0.deck.has:3179 == true, got false` then
  `CONTROL OK: false expectation failed as intended (1 failed check(s) not counted, 1 guard failure(s) kept)`
- counters: failure_events+1 guards+1 asserted+2; `COVERAGE CONTROL STOPPED EARLY: reached 2 of 3 claims`
- the control's own logic worked; the guard it kept is what made it RED.

## Accounting note to settle before the recount
`failure_events` on the `== CELL` line is `failures - fail_before` (:2150) and `failures` is moved by
guard charges as well as by refuted expects: `_attack_declare_unread` moves `guard_failures` AND
`failures` (:440-442); the unread-key charge at :424-425 moves `failures` only under `--strict`; the
UNDECLARED GUARD site :2110 charges separately. So a count of red cells cannot be split into
"card defect / guard charge" from `failure_events` alone - the split has to be read off the printed
`!!` lines, which is how the four rows above are written.

## Clean in this stretch (rc=0, every declared cell measured)
negate_gates_4 10/10, oc_1520_hotseat 2/2, ojama 10/10, ojama_fusion 5/5, ojama_lock_turns 2/2,
ojama_plain_core 4 of 7 (partial), one_candidate_cancel 1 of 3 (partial)

## 5. optional_cancel_group1 - 5 of 10 cells RED, one setup defect named once
Cells: 'CONTROL 2617 Mobius', 'CONTROL 2732 Otohime', '2894 Cliff: Cancel leaves the board unchanged',
'3049 Chick: Cancel leaves the board unchanged', 'CONTROL 3049 Chick'.
- every one of them opens with the same line: `!! card 7 is declared at loc 'field' but sits in no zone of
  P0 and no act.z names one: the act would run against zone -1 and its red would blame the card`
- then `!! NO EXPECTATION REGISTERED: act kind 'p16_steps' - no verdict: the scenario stopped at setup`,
  `!! ACT DID NOT ASSERT ... the act never reached its own check`, `!! LATE ROUTE`, and an UNDECLARED GUARD 2.
- counters: Cliff failure_events+3 guards+2 asserted+1; the Mobius control also shows
  `!! expected p1.field.5 == 0.0, got 2521` (a filler card where the setup never put one).
- shape: the expects are a SETUP CHECK, not a verdict. This is a fixture defect the harness names before it
  can be read as a card failure - and it is why the guard exists.
- static count over the scenario directory: 160 cells declare `act.loc == "field"` with a `card` and no `act.z`.
  Caveat before this is used as a ratio: the parse sees more cells than the sweep's 930 denominator (3103 cells
  in files that carry a `scenarios` list, against 276 fixtures / 930 cells in the sweep universe), so the two
  counts are not the same universe until that gap is explained.

## 6. p19_3039 'Kelbek: attacked by monster -> attacker returned to hand (bounded battle)'
RED, rc=1, and it is row 5's class again: `!! card 5 is declared at loc 'field' but sits in no zone of P0
and no act.z names one` -> `!! NO EXPECTATION REGISTERED: act kind 'ai_battle'` -> ACT DID NOT ASSERT ->
`!! expected p0.hand.has:576 == true, got false` -> UNDECLARED GUARD 2.
Its sibling 'p19_3039_defpos ... (bounded battle)' is GREEN, so the pair differs only in battle position and the
failing cell never ran its act. Class total: 6 cells in 2 fixtures (5 in optional_cancel_group1, 1 here).

## 7. c16_2902_noatk (outside the answer-key list, inside the corpus)
- `!! FIXTURE REJECTED (nothing measured): c16_2902_noatk.json :: c16_2902_noatk_defect_union_must_stay_equipped ::
  field[0][2]={ "card": 2690.0, "zone": 5.0, "c": 1.0 } :: card 2690 is a monster placed in an S/T zone 5 - the
  board this fixture builds is one the game cannot produce, so every cell built on it measures nothing [PF08]`
- then `!! NOTHING RAN: 0 scenarios executed`, `== CELLS declared=1 executed=0 filter_skipped=0 rejected=1 missing=0`
- it is a CLAIM by name (`defect_union_must_stay_equipped`), so it counts in the denominator and is a fixture
  defect like chick, never a measured red.

## Chunker correction (my own counter, 2026-12-08)
Three rejected fixtures were recorded as MEASURED because my chunker's rule was "a TRAILER printed":
c16_2902_noatk (1 cell), native_dh_2576 (3 cells), native_st_overblock (3 cells) - 8 tsv rows, 7 distinct cells.
A rejected fixture still prints a TRAILER with `executed=0 rejected=1`. Rule now: record only when a TRAILER
printed AND `executed >= 1` AND no `FIXTURE REJECTED` line. Corrected numbers after the purge: corpus 453 of 3103
cells in full fixtures, 458 of 3103 measured incl. partials; answer-key subset 451 of 930 in full, 456 of 930
incl. partials.

## 8. p1_b27 - 4 of 12 cells RED, two causes
Same zone defect as row 5, second fixture (class total now 8 cells in 4 fixtures: 5 optional_cancel_group1,
1 p19_3039, 2 here):
- 'B3141_reb_ss_red_eyes_from_deck' and 'D3141_reb_no_red_eyes_in_deck': `!! card 3141 is declared at loc 'field'
  but sits in no zone of P1 and no act.z names one` -> NO EXPECTATION REGISTERED (act kind 'ai_battle') -> ACT DID
  NOT ASSERT. Setup never ran.

FIRST TWO CANDIDATE CARD DEFECTS of the night, both with refuted expects and no guard involved:
- 'H2641_lv5_unaffected_by_opponent_spell': `!! expected p1.field.0 == 2641.0, got 0` and
  `!! expected p1.banish.has:2641 == false, got true` - the Level 5 monster left the field and was banished by an
  opponent's spell it should be unaffected by. RED (failure_events+2 guards+0 asserted+2).
- 'D3061_meanae_no_scorpion_in_deck': `!! expected p1.hand.has:3061 == false, got true` - the card added itself to
  the hand with no Dark Scorpion in the Deck. RED (failure_events+1 guards+0 asserted+1).
Both are LABELLED candidates: the card-side reading has not been done, and a refuted expect on a clean setup is
the shape of a card defect, not proof of one.

## 9. Card-side reads of the two candidates (2026-12-08, harness a8315e4e)
### 2641 Silent Swordsman LV5 (H2641_lv5_unaffected_by_opponent_spell)
Cell is right about the rule: the Spell is 2961 Dark Core ("discard 1, then target 1 face-up monster; banish it"),
activated by p0 at p1's LV5. Protection is a continuous flag, not a hook:
custom_effects_monsters_1.gd:2853-2855 sets `spell_immune_opp` for 2641 in the enforce loop; :2849 erases and
recomputes it every pass. The banish path DOES consult it: custom_duel_ops.gd:2394-2398, `banish_zone` returns
false when `spell_immune_at(...)`. The suspect is the gate's second condition: `spell_immune_at`
(custom_duel_ops.gd:5691-5701) needs the flag AND `state.effect_source_p == 1 - (p & 1)`, and Dark Core banishes
inside a callback after `discard_cost` (custom_effects_spells.gd:1843-1847). `effect_source_p` is written at
custom_card_effects.gd:441, cleared to -1 at :500, saved/restored at :676-729.
VERDICT: card's own code right, upstream dropped it, pending one probe. Discriminator: dbg_eng reading zf for p1 z0
and effect_source_p at banish_zone entry. Flag present + source -1 => the restore at :729. Flag absent => the
enforce pass did not run before the banish.

### 3061 Dark Scorpion - Meanae the Thorn (D3061_meanae_no_scorpion_in_deck)
Handler custom_effects_monsters_2.gd:2169-2190; predicate right (`raw_id in DARK_SCORPION_IDS`); deck and GY
branches guarded by `dm_has_deck` / `dm_has_gy` from `choose_pile_card(...) >= 0`; nothing runs when both false.
Fixture gives an empty Deck (fillers) and empty GY, yet the hand gained 3061.
VERDICT: not established. HYPOTHESIS (labelled): the empty-pile query returns 0 instead of -1 so the branch opens -
but that predicts a filler in hand, not 3061, so the add likely comes from another site. Next: dbg_eng to see which
branch opened and what the pile query returned.

## Sweep state at 05:28 (corpus re-baselined)
CORPUS 121 of 645 fixtures | 469 of 3103 cells measured. ANSKEY 119 of 273 | 467 of 930.

## 10. 2641 probe result (05:29) - the class, not the card
dbg_eng probe on the cell alone (scratch fixture, removed after the run): reproduces RED; after resolution P1 field
empty, gy=[], banish=[2641]; event `field_to_banish@1:0`. So `spell_immune_at` returned false at the banish.
Controlled pair from spellimm.json:
- HOR1 Horus LV6 (2592, flag `spell_immune`) vs opp Baou: GREEN, ATK 2300 - that gate works.
- SS1 Silent Swordsman LV5 (2641, flag `spell_immune_opp`) vs the same Baou: `!! expected p0.atk.0 == 0.0, got 2300`.
  2300 is the card's base ATK, so Baou did NOT apply: immunity worked. SS1 is a CELL defect (wrong expected
  value), the third fixture-side class tonight.
- HOR2 "false-expect control" expects 2800, got 2300: right outcome, but not declared as a must-fail control, so it
  reads as a plain RED instead of CONTROL OK. Fixture-side, minor.
CONCLUSION: the flag is written; both gates work where no source attribution is needed (`spell_stat_blocked`,
custom_duel_ops.gd:3015-3030, the equip path). The failing gate is `spell_immune_at` (custom_duel_ops.gd:5691-5701),
which needs `state.effect_source_p == 1 - (p & 1)` and is consulted by `banish_zone` (:2394-2398) for an activated
Spell whose cost opened a prompt. The save/set/restore at custom_card_effects.gd:676/:677/:729 is generic, not
Dark Core-specific, so this is a CLASS: any opponent-only immunity check that runs after a nested prompt.
STILL OPEN: whether effect_source_p read -1 or a stale owner at the banish. That decides between the restore at
:729 and the erase at custom_effects_monsters_1.gd:2849. Needs a zflag/state read, which means a scratch copy of
the harness, never a8315e4e.

## 11. p20_3059 - 2 of 2 cells RED, open-prompt class (third instance tonight)
- '3059 Kotetsu FLIP: add an Equip Spell (303 Axe of Despair) to hand': `!! expected p0.hand.count == 7.0, got 6`
  then `!! PROMPT LEFT OPEN at scenario end ... (a list window is still open): the resolution stopped waiting for
  an answer, so anything after it never ran. Declare allow_open_prompt if the open prompt is the thing under test.`
  then UNDECLARED GUARD 1. RED (failure_events+3 guards+1 asserted+1).
- '3059 control: hand.count 8 must fail': same open list window; its inverted expect fired as intended
  (`!! expected (CONTROL, must fail) p0.hand.count == 8.0, got 6`) but the kept guard makes it RED.
CLASS: a cell whose drive opens a picker it neither answers nor declares allow_open_prompt. Same shape as
ojama_match's msg 204 cell. The add never happens, so the expect is reading a board the act never reached.

## FINAL STATE 05:31
CORPUS 124 of 645 fixtures | 476 of 3103 cells in full fixtures | 477 of 3103 measured. ANSKEY 121 of 273 | 471 of
930 | 472 of 930. Reds ledgered tonight: 6 sections of cells (oc_1414 pair, ojama_match x3, zone class 8 cells in 4
fixtures, p1_b27 x4, p20_3059 x2, c16_2902_noatk rejected) plus the 2641 class read and the SS1/HOR2 fixture
findings. Zero cells confirmed as card defects; one class (spell_immune_opp after a nested prompt) waiting on the
effect_source_p print.

## 12. Instrument lesson: two greps for names read as an absence of a guard (the fifth way it lied tonight)
Entry 16 of the catalogue claimed "there is no act-key guard at all" on a8315e4e. It was wrong, and the way it was wrong
is reusable:
- grep for the literal phrase `UNKNOWN ACT KEY` -> 1 hit, a comment at :9880. The emit site is templated
  (`"!! UNKNOWN %s KEY '%s'"`, duel_harness.gd:424) with `where` = "ACT", so the phrase cannot match it literally.
- grep for `ACT_KEYS` -> 0 hits. The registry is named `_key_registry` (:388-413); the table the doc believed in never
  existed under any name.
- What the file actually has: `_key_registry()` builds the read map by regex over its own source (`x.get("k")`,
  `x.has("k")`, `x["k"]`, `x.erase("k")` + DOC_KEYS); `_check_dict_keys` (:416-425) names unread keys; it is called on
  the act dict (:2854-2856) and every step dict (:2860-2863). It fires in the shipped build: oc_1414_mon/nm printed
  `ACT/STEP KEYS: 537 handled keys` then `!! UNKNOWN ACT KEY 'list_marks'`.
LESSON: a guard is looked for by its call sites, not by its output. A phrase that cannot match literally and a symbol
nobody declared are not evidence that a check is missing. This is the first time tonight the instrument lied in the
documentation rather than in the run, and it is the most expensive kind: a lane would have written a second guard over
the first.

## 13. 2641 / 2637 spell_immune_opp - CLASS CONFIRMED ON TWO CARDS, fix attempt inert (05:48)
2641 Silent Swordsman LV5 and 2637 Silent Magician LV8, both vs 2961 Dark Core (opponent's Spell, discard cost opens
a prompt): both cells read `expected p1.field.0 == <id>, got 0` and `expected p1.banish.has:<id> == false, got true`.
Same flag (custom_effects_monsters_1.gd:2853-2855), different handlers, same failure. Flag present in zf at both ends;
`state.effect_source_p` absent before the resolution and -1 after it.
MECHANISM: custom_card_effects.gd:441 sets effect_source_p = p, :500 sets it back to -1 before `return handled`; the
continuation that banishes runs afterwards (harness pump :8012-8017) with the source cleared, and `spell_immune_at`
(custom_duel_ops.gd:5691-5701) needs `effect_source_p == 1 - (p & 1)`, so the immunity cannot fire.
FIX ATTEMPT (patch kept at /tmp/attempt_src_patch.diff, md5 b41b6ad2d1c957efc845a5b660992152, REVERTED): carried
effect_source_p through the four deferred-callback wrappers `_own_cb`, `_own_cb1`, `_own_cbn(argc 2)`, `_own_cbn(argc 3)`
(custom_duel_ops.gd:1376-1433), the same way they carry owner_resolve. MEASURED: no change - both cards still RED,
still banished.
WHY IT IS INERT: those wrappers return the raw callback unless `owner_resolve > 0`, and owner_resolve is only raised
inside `resolve_chain_link` when `resolve_gate(...)` says this machine owns the link (custom_card_effects.gd:410-418).
In a local single-machine run the gate does not own it, so owner_resolve never rises and every `_own_cbn` call is a
no-op. The engine's deferred-callback ownership mechanism is NET-ONLY, which is a finding of its own: the docstring at
custom_duel_ops.gd:1404 describes re-opening the owner scope for deferred callbacks, and locally it never engages.
NEXT SHAPE (not built): the source has to be carried by the question itself - captured where an effect asks (ask_or_queue,
choose_zone_then, choose_pile_then, ask_hand_pick store their callbacks in dialog_open / list_open / optional_prompts)
and restored when that answer is applied, then the previous value put back. That is a real lifecycle change and it does
not belong in the 07:10 dispatch.

## 14. Fixture-side class 3: an assertion that names the wrong number for a correct board (SS1), and a control
## that was never declared a control (HOR2). Both in spellimm.json, both repaired and measured 2026-12-08.
SS1 (Silent Swordsman LV5 vs opponent's Baou):
- CLAIMED: `"p0.atk.0": 0` under the name "SS1 Silent Swordsman LV5 vs opp Baou (atk base unknown, expect base)".
- WHAT THE CARD'S OWN FLAG SAYS: 2641 sets `spell_immune_opp` in the enforce pass (custom_effects_monsters_1.gd:
  2853-2855), and the equip path consults it through `spell_stat_blocked` (custom_duel_ops.gd:3015-3030), which needs
  no effect source. So an opponent's Equip Spell must not change this monster's ATK.
- THE TWO LINES THAT MAKE THE CLAIM WRONG: the card's base ATK is 2300 (the engine printed `2641@2300` in the state
  dump), and `_eval_expect` compares the value literally (duel_harness.gd:10442-10447). Expecting 0 against a board of
  2300 can never pass, and the RED it produced looked exactly like an immunity failure.
- REPAIR: expect 2300, name now says what is being asserted ("expect immune (atk stays 2300, spell_immune_opp held)").
  MEASURED GREEN after the repair, and the value 2300 is the proof that the immunity held.
HOR2 (same board, expects 2800 = the Baou-boosted value):
- CLAIMED: a false expectation, intended as the must-fail control, but with no `expect_fail` declaration.
- CONSEQUENCE: the harness had no way to know it was a control, so it reported a refuted expect as a plain RED - a
  control reporting as a defect is the same instrument problem as a green that came from a default.
- REPAIR: `"expect_fail": true`. MEASURED: `CONTROL OK: false expectation failed as intended`, GREEN.

## 15. The four deferred-callback wrappers: every call site, and what they actually carry
DEFINITIONS: `_own_cb` (custom_duel_ops.gd:1376), `_own_cb1` (:1386), `_own_cbn` (:1399) with its own argc-2 and
argc-3 closures (:1415-1434). All four return the RAW callback unless `state(duel).get("owner_resolve", 0) > 0`
(:1369, :1377, :1387, :1399).
CALL SITES, 15 lines in 12 distinct functions, all prompt/answer entry points:
choose_zone_then :3589 | pick_zones_then :3659 | ask_optional :3734 and :3735 (on_yes, on_no) | ask_declare :4953 |
ask_declare_race :5014 | ask_pick :5024 | ask_hand_pick :5062 | discard_cost :5076 | ask_pile_card :5249 |
choose_pile_then :5360 | pick_pile_then :5385 | _pick_zones (custom_effects_monsters_1.gd:3120) |
plus the two internal dispatches inside _own_cbn itself (:1403, :1405).
WHAT THEY CARRY: only `owner_resolve`. And `owner_resolve` is READ BY NOTHING except those four entry guards - a grep
of every .gd in the project returns the wrapper lines, the two raise/lower lines around `resolve_chain_link`
(custom_card_effects.gd:417, :420) and nothing else. `net_rep_send_move` gates on `net_rep_active`, not on this flag.
SO: the "owner scope" the docstring at :1404 says is re-opened for deferred callbacks is a counter no consumer reads.
CORRECTION (parent, 05:50): this is not a class of lost ownership. Nothing is lost locally because nothing reads the
flag - so the defect is a mechanism that describes an effect it cannot have: a check whose result no consumer reads.
It is the act-key guard story one level down. It gets its own entry and its own decision, it is NOT part of the
effect_source_p branch, and it is not fixed tonight.
WHAT IT SETTLES FOR THE FIX: the attribution has to be carried by the question, and that means the value itself is
carried in 12 entry points, not four wrappers - the wrappers cannot be borrowed as a carrier, which is what my
effect_source_p attempt assumed and why it measured no change. That 12 is the scope, not an estimate.

## 16. The four pre-flight rejects, named (permanently rejected 05:52 on the parent's call)
A fixture that the harness refuses at pre-flight measures nothing and can never turn green without being repaired.
They stay in the DENOMINATOR (a fixture the corpus contains is a fixture the corpus contains) and they are taken out of
the retry queue so they stop costing ~1 minute per pass.
- `chick` - refused at pre-flight; fixture defect, never measured.
- `c16_2902_noatk` - `!! FIXTURE REJECTED (nothing measured) ... c16_2902_noatk_defect_union_must_stay_equipped` (1 cell); see section 7.
- `native_dh_2576` (3 cells) - refused at pre-flight.
- `native_st_overblock` (3 cells) - refused at pre-flight.
8 cells between them (7 distinct after the duplicate), all counted in the 3103, none inside any measured percentage.
Queue now prints `rejected (never retried, still in the denominator): 4` on every pass, so the exclusion is visible.
