# Gate state (pile one-candidate patch)
Tree: /tmp/yg/Yu-Gi-Oh-Power-of-Chaos-Remake-main, base fec30b00 + commits db56fcd (3132), 85580d5 (discard)
      + uncommitted pile-one-candidate patch. Patched file backup: /tmp/patched_ops.gd. Patch: /downloads/pile-one-candidate.patch
Harness: md5 91cb6330a9fe2e3d9327db17dfdab337, 14817 lines. Do NOT pass --refuse-unanswerable.
Gate list: /tmp/gate_cells.txt = 199 files (110 list_picks + 29 allow_open_prompt + 60 answers; union).
Runner: bash /tmp/sweep2.sh /tmp/gate_cells.txt 88   (appends to /tmp/sweep_results.txt, skips done files)
Per-file cost ~20-50s; ~5 files per 110s call; 199 files ~ 3h / 5+ runs.
CLASSIFIED REDS so far (all GREEN unpatched = PUMP GAP from a skipped 1-candidate window, need list_picks trimmed):
  ask_defer_2532.json (rows=1 [[2531]]), bdf_2870.json (rows=1 [2870]), dark_factory_3143.json (rows=2 then rows=1)
TRIM RULE (parent, verbatim intent): remove the unconsumed pick, keep every expect, ADD the end state that proves
  the card arrived; never weaken a claim to match. Park a cell with a reason if no end state is exposed.
Count owed at the end: how many cells needed a trim.
Timeouts under a 45s cap (not verdicts, re-run longer): alias_ritual_deck_search.json, continuous_spells_5.json.
Pending classification: busy_3230_defer.json (1 red, 2 cells).
busy_3230_defer.json: sweep recorded 1 red, but a clean re-run on the PATCHED tree was GREEN (2/2 cells) and on the
  UNPATCHED tree also GREEN (2/2 cells). Not reproducible either way -> treat as FLAKY (timing/block_screen), re-run
  3x on each tree before calling it anything. Do not count it as a regression until it reproduces.
Verified after restore: md5 of custom_duel_ops.gd == /tmp/patched_ops.gd (66bc6c7f35bc161503df67055ae89af2), so the
  patch is in the tree and the unpatched runs above did not leave the tree reverted.
busy_3230_defer.json is a CELL TO FIX, not a cell to tolerate (parent, 12:17): arming a synthetic dialog before the
  tick and depending on the screen being held assumes a frame boundary the harness does not promise, so it will fail
  on a loaded machine and be read as a regression by the next person. Fix the cell (make the hold deterministic or
  assert the defer without a frame race); do not paper over it with retries. Put this reason in the cell note.
## Classifications added (all measured, unpatched vs patched, same cell file)
TRIM CASES (green unpatched, PUMP GAP red patched because a 1-candidate window was skipped) - 11 cells in 7 files:
  ask_defer_2532(1) rows=1 [[2531]]; bdf_2870(1) rows=1 [2870]; dark_factory_3143(2) rows=2 then rows=1;
  df3143_opp_gy(2) rows=2 then rows=1; drift_3138_3142_engine(3) rows=1 x3; group_c_2646_skyscraper2(1) rows=1 [[2555]].
  ha_b1(1)/ha_b2(2)/ha_b3(1) still UNCLASSIFIED (need unpatched run).
  PROOF RULE (parent, 12:33): every trim carries its evidence next to the change - the unpatched LIST ENTRIES rows=1 line
  and the cell green there - in the cell file or the commit message. Never delete a pick silently; keep every expect,
  add the end state that proves the card arrived.
PRE-EXISTING (red on both trees): fgate_player_route(3, two die on UNKNOWN ACT KEY play_card/enter_action9),
  guards_redeyes_2(2), drift control(1, red by design), core_regression(4 cells: AD5, AD7, AD3 standby->LV5,
  Vier reacts - IDENTICAL red set on both trees at the same 108s cut, so pre-existing; the file is bigger than 108s
  and still has no full run).
FLAKY/CELL-TO-FIX: busy_3230_defer - frame-boundary assumption goes in the CELL, not only the report.
TIMEOUTS still unknown: alias_ritual_deck_search, continuous_spells_5, dark_sanctuary, dread_st_side, field_2619,
  flip_blanks, flip_nofixture.
## HAZARD (hit at 12:43): a call that reverts the patch for an unpatched comparison and then runs 5 files in one loop
was killed at the 118s wall AFTER the `git checkout` and BEFORE the restore, leaving the tree UNPATCHED.
Restored and verified: cp /tmp/patched_ops.gd -> duel/core/custom_duel_ops.gd, md5 66bc6c7f35bc161503df67055ae89af2,
guard present at custom_duel_ops.gd:5901 (`if cand.size() == 1:`). RULE: revert, run AT MOST 2 files, restore and
md5-check in the SAME bash call; never leave a revert as the last thing a call does.
## SELF-HEAL GUARD (parent, 12:44 - mechanical, not remembered)
Run `bash /tmp/guard.sh` at the TOP of every run and before any measurement. It checks
duel/core/custom_duel_ops.gd against expected md5 66bc6c7f35bc161503df67055ae89af2, restores from
/tmp/patched_ops.gd if it does not match, verifies the restore, and asserts the cardinality guard line
(`cand.size() == 1`) is present. A kill at any point then leaves a tree the next call fixes before measuring.
UNCLASSIFIED QUEUE (first thing next run, after the guard): ha_b1(1 red), ha_b2(2), ha_b3(1), hero19_3209(1),
  hero19_3229(timeout, 2 reds seen before the cut), hero19_3239(3 of 4), hero19_3249(4 of 4), hero19_3256(3 of 3).
Gate progress at 12:45: 36 of 199 files in /tmp/sweep_results.txt.
## NEW CLASS: SHIFTED DECLARATIONS (found on hero19_3256, 2 cells)
Cell declares declarations for a SEQUENCE of prompts. When the one-candidate window stops opening, the remaining
prompts still ask but the cell's declared answers now land on a different question. Measured on 3256 clause 1:
after-state hand=[2555,2522,2521,2522,2522,1003] gy=[3256] -> the search DID add Polymerization 1003 (product correct),
then the discard prompt asked and took the cell's declare row 0, which is 3256 (the revealed card), not 2555.
Cell expected hand.has:3256 + grave.has:2555. So this is NOT a trim: the cell needs re-declaring against the new prompt
sequence AND its expectations re-derived from what the answer actually selects. Product behaviour verified correct.
Classify every new red as TRIM (pick unconsumed, state assertions all pass) vs SHIFTED (state assertions also fail
because an answer moved) vs REAL (product wrong). Only REAL blocks the patch.
## ASYNC FINDING (12:58) - the sync skip breaks the "-1 while pending" caller shape
Callers like 3249 (custom_effects_monsters_2.gd:837) call choose_pile_then and then `return -1`, relying on the
pick being PENDING (the summon runs inside the callback). The sync skip resolves inside the call and they still
return -1, so the engine reads a failed summon. Tried `call_deferred` (md5 36d4a608): 3155 cell 1 went RED because
the deferred callback runs on the next idle frame, after the harness reads the board. There is NO per-resolution
drain: _drain_optional_prompts is called only from dialog_close/dialog_gone (duel_base.gd:318, :365).
Also: the skip sets NO pending state (no duel.list_open, no custom_pick) where the window does, which is the root.
=> Sync skip is correct for callers using the pick's value; the -1-shaped callers (3138, 3139, 3249, + any like them)
   need their own batch (a drain point after resolution, or converting the caller so the callback supplies the zone).
Reverted to sync: md5 66bc6c7f35bc161503df67055ae89af2, guard at :5901, guard.sh verified. Gate measurements valid.
Gate paused at 42/199. Labels: TRIM / SHIFTED / SHIFTED-GREEN (treat as red) / REAL (only REAL blocks the patch).
## IMPORTANT after the commit 0a6c8bc (12:59)
The sync skip is COMMITTED, so `git checkout -- duel/core/custom_duel_ops.gd` now restores the PATCHED file.
For an unpatched comparison use: cp /tmp/unpatched_ops.gd duel/core/custom_duel_ops.gd  (md5 of unpatched below)
then restore with: cp /tmp/patched_ops.gd duel/core/custom_duel_ops.gd && bash /tmp/guard.sh
Unpatched file: /tmp/unpatched_ops.gd (from commit 85580d5). Patched: /tmp/patched_ops.gd (66bc6c7f35bc161503df67055ae89af2).
Committed patch for the ship lane: /downloads/one-candidate-skip-0a6c8bc.patch (md5 a1931d3137bbfd2eeefd74543639ea6c).
## VERDICT RULE (parent, 13:01) - the pin
THE PIN'S HARNESS IS 33b7c0dc9883e7cd23b596cd27c56d5e. 6d6e7f3e is a STALE COPY (as are 2a7b9d03, 56c219ee);
91cb6330 is what this clone carries. Every gate run here is on 91cb6330 / 14817 lines, base fec30b00.
1. Every cell file and every verdict header carries the harness md5 AND the tip sha.
2. A GREEN on 91cb6330 is WEAK evidence: fine for coverage counting, not proof a card works.
3. A RED on 91cb6330 is NOT a product finding until re-run on 33b7c0dc. Queue reds and run them as one batch
   against the pin at the end, not one at a time.
4. Do not rebase the gate mid-flight; the pin keeps moving.
5. Fetch before concluding a patch is new (my 0a6c8bc duplicates upstream 96557e04 for exactly this reason).
RED QUEUE FOR THE PIN (all cell-side so far, none is a product finding): ask_defer_2532, bdf_2870, dark_factory_3143,
  df3143_opp_gy, drift_3138_3142_engine, group_c_2646_skyscraper2, ha_b1, hero19_3239, hero19_3249, hero19_3256.
## 2718 Last Turn is NOT blocked by the pile fix (13:03)
choose_zone_then already auto-takes a single candidate on the tip (custom_duel_ops.gd:4134-4156: `if cands.size() >= 2
or cancelable: ... ask ...` then `hooked_pick.call(cands[0])`). So 2718's silence with ONE candidate is not a missing
skip and not caused by my diff. Likely cause: hooked_pick runs INLINE for one candidate but from the ask callback for
two (the same sync-vs-async difference as 3249). Cheapest discriminator: a cell asserting the NON-KEPT monster was
destroyed - it passes with two candidates; if it fails with one, the fault is the timing of hooked_pick.
Also: 2718's summon is deferred to the End Phase (schedule_delayed ... "last_turn_judge"), so no summon cell until the
harness can advance phases.
## Gate 13:06 - 54 of 199 files run
PRE-EXISTING additions: hero8_3120_ask (2 reds on both trees), hero3628_disk_claim (1 on both).
UNCLASSIFIED: hero8_3284_red (1 red of 5).
TIMEOUTS still unknown: alias_ritual_deck_search, continuous_spells_5, dark_sanctuary, dread_st_side, field_2619,
  flip_blanks, flip_nofixture, hero19_riders, hero3687_c, hero3687_d, core_regression (partial only).
## choose_zone_then cancelable count (code-read, 13:09, harness 91cb6330 base fec30b00)
183 call sites; 2 pass cancelable=true; 181 leave the default false. 76 attributed sites belong to cards whose text
says "you can"/"may"; 75 of those leave cancelable false (no Cancel button). 81 attributed sites are non-optional text.
QUALIFIER not yet computed: a site is only forcing a choice when NO ask sits above it (optional_effect/ask_optional).
The guarded/unguarded split from the first census has not been applied to these 75. Check the 2 cancelable=true sites
as the counter-example before any defaults change.
## choose_zone_then CERTIFIED (paren-depth parse, 13:12)
183 call sites; 167 omit cancelable; 16 pass `true`; ZERO pass an explicit false. Full list:
/downloads/zone_then_certified.csv (card_id, card_name, file, line, cancelable_arg, gate_above, text_kind, card_sentence).
Per-card read: 64 sites on cards whose text is genuinely optional; 38 of those have no ask above (proxy: 90 lines);
30 of those omit cancelable, across 37 distinct cards. 38 is an UPPER bound (gate may live in another function; lexical
text match). Evidence the default was known wrong: 16 sites pass true locally.

## RUN 2026-12-09 13:25 (append)
- PIN MOVED: 807bbdb9b147eb94127d513e822c2ea6 (15,067 lines, commit dc68b831). Carry it in every header. Supersedes 10216dc5 / 65df58ee / 33b7c0dc. My clone harness is 91cb6330 = coverage evidence only.
- NEW PIN SEMANTICS: rc=0 means everything measured; rc=1 one judged failure; rc=3 unmeasured cells only (nothing to fix in the card, fix the cell). Instrument-guard-only cells report UNMEASURED.
- LANDED (local, unpushed): db56fcd, 85580d5, 0a6c8bc. Tree patched md5 66bc6c7f35bc161503df67055ae89af2, guard line custom_duel_ops.gd:5901. Unpatched copy /tmp/unpatched_ops.gd (a33a326ad9ab81bad3b071fc5d276017).
- zz_levelup_pick.json is SOUND: declares picks via prompt_pick/prompt_picks (not list_picks). Scenarios 0/1 same board, different declared picks, different outcomes. Flip control went RED. My "vacuous fixture" claim was WRONG and retracted to parent.
- 3130 two-target cell: zz_levelup_two_target.json. Cell 1 (no declaration) -> window OPENS with both options ["Silent Magician LV4 (yours) ATK 1000","Horus the Black Flame Dragon LV4 (yours) ATK 1600"], harness pump answers row 0 -> GREEN. Cell 2 (declare Horus, expect Silent) -> RED. CAVEAT: pump answers every window, so the engine's unattended pick is NOT observable on this rig. Pin run still owed.
- 16 cancelable=true sites: NOT a defect class. Cost + once-per-turn are paid inside the pick callback (2667 tribute/damage inside pick_run1062; 2899 counters inside pick_run471 with the comment; 2677 mark_opt inside callback). Cancel costs nothing. Only cost: lets a player undo a declared activation = rules nicety. 2667 Cancel CELL BLOCKED: rig refuses card 2667 placement ("that zone holds 0"), with and without allow_unknown_ids, while 2591/2636/3130 load. Reported to parent as a rig route defect.
- 30 no-gate optional-text sites: NOT defects. Optionality is the ACTIVATION (mark_opt/mark_hopt/ignition/discard cost). Adding cancelable=true there would let a player decline a paid resolution. Default NOT changed. Real list to build = effects that resolve without an activation choice and have an optional target. First two searches for it returned 0 because custom_effects_*.gd has no per-card top-level funcs (one dispatch keyed by card id, labels as comments) - angle is the dispatch event, not the function name.
- hero97 reds classified (unpatched vs patched, both trees):
  * celestial_clause2 cell1 = TRIM, caused by 0a6c8bc (single-candidate pile pick no longer opens; declared pick unconsumed, PUMP GAP 1 of 1). Needs trim.
  * dian cell1 = PRE-EXISTING (same PUMP GAP both trees). dian cell3 = RIG (BOARD NOT LOADED, hand mismatch) -> expect UNMEASURED on new pin.
  * captain_tenacious, fear_monger = NOT CLASSIFIED, both files exceeded a 100s timeout on both trees. Need longer window.
- Gate 67/199. Next: rerun all reds on the pin; trim celestial; longer runs for the two timeouts.
- TRIM DONE: hero97_celestial_clause2 cell1 list_picks removed (single legal GY partner, no window after 0a6c8bc); answers [1] and all expects kept; note carries the unpatched evidence. 3/3 GREEN on patched tree.
- PIN BLOCKER: 807bbdb9 (15,067 lines) is not in this box. Only duel_harness.gd is mine at 91cb6330/14,817 lines; clone origin fetch returns 1e424d7 and neither dc68b831 nor 4803f633 exists locally. Asked main for the pin file as an attachment (drop over tests/duel_harness/duel_harness.gd after saving my copy aside, verify md5 807bbdb9). No cell may be called pin-verified until then.
- HANGING CELLS: captain_tenacious and fear_monger produce no CELL line in 100s on either tree. A single bash command caps at ~120s, so a 300s run cannot fit one call: run one file per call and treat no CELL line at ~115s as evidence toward "hangs", confirming at 300s only in a session that can wait.

## 13:32 PIN INSTALLED + USER DEFECT REPRODUCED (807bbdb9)
- Harness pin installed: tests/duel_harness/duel_harness.gd md5 807bbdb9b147eb94127d513e822c2ea6, 15,067 lines (source /downloads/duel_harness-c2401993.gd). My old copy saved at /tmp/duel_harness_91cb6330.gd.
- 3130 Level Up! DEFECT IS REAL ON THE PIN: board p0 z0=2591 Silent LV4, z1=2636 Horus LV4, 3130 in hand, deck top 2592,2637. Options printed ["Silent Magician LV4 (yours) ATK 1000","Horus the Black Flame Dragon LV4 (yours) ATK 1600"]. Declared pick "Silent Magician" (row 0) -> engine sends HORUS: got field.0=2591 (not 2592), field.1=2637 (not 2636), grave has 2636 not 2591. RED, failure_events+4, asserted+4. Deterministic 5/5. So the declared row is INVERTED, not ignored: pick row 0 acts on row 1.
- WHY THE OLD FIXTURE HID IT: zz_levelup_pick.json cells 0 and 1 are named "player picks X ... it is sent" but their expects encode the OPPOSITE monster (cell 0 pick Silent expects grave 2636 / field.1 2637 = Horus sent). Cells 2 and 3 are inverted-CONTROL cells that print "expected (CONTROL, must fail)" and count GREEN when their expects fail. Hence 9/9 green with the defect live. LESSON: a batch verdict line is not evidence about one cell; run the single cell before concluding.
- Red-before cells kept: tests/duel_harness/zz_lv_plain.json (inverted pick), zz_levelup_repeat.json (same, neutral name, determinism).
- Code: LEVEL_UP_TABLE in custom_effects_spells.gd (2591->2592, 2636->2637); activation-condition table at :562; 3130 resolve body label at :1157 still unread. choose_zone_then 4092 builds labels in the same order as cands and passes (labels, cands) to ask_pick(duel,p,title,labels,tokens,on_pick,0,cancelable) at 5563 - mapping looks correct there, so the inversion is downstream (ask_pick row->token, or the 3130 body). NOT FIXED: parent asked to confirm shape first.
- captain_tenacious is NOT hanging: at 105s it produced 3 CELL lines, Standby-Phase cell = PUMP GAP. Needs unpatched comparison before it is called a trim.

## RETRACTION 13:33 - 3130 IS CORRECT. DO NOT TRUST THE 13:32 ENTRY ABOVE.
CARD IDS (looked up in assets/cards/extra_cards.json, do not assume from option order):
  2591 Horus the Black Flame Dragon LV4 (ATK 1600) -> 2592 Horus LV6
  2636 Silent Magician LV4 (ATK 1000) -> 2637 Silent Magician LV8
  2640 Silent Swordsman LV3 (ATK 1000) -> 2641 Silent Swordsman LV5
  2510 Armed Dragon LV3 -> 2511 LV5 -> 2512 LV7; 2592 -> 2593; 2683 -> 2681
CORRECT MEASUREMENT on pin 807bbdb9 (zz_lv_idcheck.json, 2/2 GREEN, no mismatches):
  pick Silent Magician (2636, zone1) -> 2636 grave, 2637 arrives zone1, 2591 untouched zone0.
  pick Horus (2591, zone0) -> 2591 grave, 2592 arrives zone0, 2636 untouched zone1.
So the pick is honoured exactly. The option list is NOT in zone order (Silent in zone 1 prints before Horus in zone 0) but labels and tokens stay parallel, so it is cosmetic.
WHY I GOT IT WRONG: zz_lv_plain.json asserted the Horus outcome under a Silent declaration (ids swapped), failed, and I read that as the product. zz_levelup_pick.json cells 0/1 are CORRECT and correctly named; cells 2/3 are inverted controls working as designed. No mapping bug, no patch, gate unaffected.
RULE for this lane: before writing any expect, look the card ids up in extra_cards.json. Never infer an id from the order of a printed option list.

## 13:35 GUARD BUILT (green, pin 807bbdb9)
- tests/duel_harness/zz_levelup_three_target.json, 3 cells GREEN: board p0 z0=2591 Horus(1600), z1=2636 Silent(1000), z2=2640 Swordsman LV3(1000), deck top 2592/2637/2641. Printed order = Swordsman(z2), Silent(z1), Horus(z0) - neither zone nor id order. Declare Horus -> 2591 grave + 2592 in z0; declare Swordsman -> 2640 grave + 2641 in z2; third cell is expect_fail inverted control. Pins label<->token.
- LESSON: adding a card to the board adds that card's own prompts. Silent Swordsman LV3 raises "Activate the effect of Silent Swordsman LV3?" BEFORE the Level Up! pick; answering 1 activates it and changes 2640->2641 (cell silently measures another board). Correct: answers [0].
- tests/duel_harness/zz_lv_idcheck.json (2 cells GREEN) = the id-check guard.
- Pin cc1b5afa9c275256b57f2df8cddda18c (15,101 lines, sha 44f46ecc) announced; NOT in this box. rc=4 = completed with an UNMEASURED cell, rc=3 = process guard refused. Ask main for the file.

## 13:51 BATCH ON PINS 759e34aa / 5be4e657 (label each number with the md5 it ran on)
- PIN CHAIN: 807bbdb9 -> cc1b5afa (BROKEN parse, _sc_name) -> 759e34aa (fixed, I reproduced the 3-word fix, md5 matched ship lane) -> 5be4e657 (AUTO-ANSWERED reporter) -> abd60af9 (15,147, expect_list_closed). Fetch: git fetch origin +refs/heads/build-135:refs/remotes/origin/build-135 ; git show <sha>:./game/tests/duel_harness/duel_harness.gd (note the ./ prefix, repo root has a nested dir).
- 2667 UNBLOCKED: it is a Toon monster; without Toon World (954) at p0 zone 5 the continuous-enforce pass destroys it and the harness reports BOARD NOT LOADED. With Toon World the control cell is GREEN (2820 tributed, p1 lp 7500). The Cancel cell is UNMEASURED by the no-delta rule (a correct cancel changes nothing observable); needs a two-act cell, none exists in the corpus. Cancel stays a code read. Withdraw the "rig route defect" claim.
- CLASSIFIED: hero19_3257 TRIM (deck holds only 1003 -> single candidate), hero19_3691 TRIM (list_picks [0,0], grave 2506/2542 -> second pick single), hero19_riders 3210 PRE-EXISTING (RED both trees), hero97_dian PRE-EXISTING + RIG cell, hero97_celestial TRIM DONE.
- flip_nofixture: both 1307 cells now declare answers [1]; AUTO-ANSWERED gone; 2 GREEN.
- MEASURED GREEN/UNMEASURED (no red): alias_ritual_deck_search 2 GREEN; continuous_spells_5 1 UNMEASURED + control GREEN; dark_sanctuary 2 GREEN; field_2619 2 UNMEASURED; hane540_v8 GREEN; flip_blanks GREEN; hero19_b GREEN.
- STILL OPEN: hero19_vyon, hero3687_c, hero3687_d unmeasured; unpatched comparison for captain_tenacious + fear_monger; write the 3257/3691 trims.
- 13:52 (pin 5be4e657): hero19_vyon TWO PUMP GAP reds (3612 ignition + summon trigger; control GREEN) - trim candidates, but the summon-trigger one must be checked for a hidden second candidate (trigger class = no activation prompt above the pick). hero3687_c PUMP GAP (3687 DHR-C1 deck search) trim candidate. hero3687_d cell printed, no verdict in 28s -> unmeasured.
- PENDING UNPATCHED COMPARISON (5): hero19_vyon x2, hero3687_c, hero97_captain_tenacious, hero97_fear_monger. Then write the trims that come back GREEN unpatched.
- PIN NOW: tip fe8924a7 / harness 39ff11ec13136f5b9c725adff8c64075 at 15,167 lines, includes the setup guard (prints "!! FIELD ENTRY LOST AT SETUP"). Take it next run; do not restart the batch.

## 14:08 CLOSING PASS ON eb2456d9 (15,172 lines) - RED LIST CLOSED
- PIN: eb2456d9cf55286ef5d94e6b039d9f18, from tip 4c1763c7. Fetch: git fetch origin +refs/heads/build-135:refs/remotes/origin/build-135 ; git show <sha>:./game/tests/duel_harness/duel_harness.gd (the ./ matters).
- SEVEN TRIMS GREEN on eb2456d9, all from 0a6c8bc, all one shape (declared pick whose candidate count drops to one), pile contents named in each cell note:
  hero19_3257 (deck holds only 1003), hero19_3691 (list_picks [0,0]->[0]; grave 2506/2542), hero19_vyon ignition (deck 1003/2556, adds Polymerization) and vyon summon trigger (2555 is the only HERO in the deck), hero3687_c ([0,0]->[0]; deck 3613/3643/2555), hero97_captain_tenacious and hero97_fear_monger (grave one legal target each).
  Verdicts: vyon 3/3 GREEN, three_target 3/3 GREEN, 3257 2/2, 3691 2/2, 3687_c GREEN, captain GREEN + AUTO-ANSWERED line, fear GREEN + AUTO-ANSWERED line.
- CELL-AUTHORING TRAP (worth remembering): the pick key lives at the level the cell family uses - top-level list_picks in hero19/3687 cells, act.steps[1].list_picks on the pump step in the hero97 cells. Editing act.list_picks on all seven changed nothing for four and they stayed RED with an identical PUMP GAP. Always re-run after an edit; "trimmed, still red" = wrong level.
- AUTO-ANSWERED reporter fault: the two hero97 cells print the line while the trailer says cells=1 prompts=0. Routed to the harness owner. Leave the line in, do not add a declared answer to silence it (main's call).
- Guard unchanged: custom_duel_ops.gd:5901, patched file md5 66bc6c7f35bc161503df67055ae89af2. The five edited files are fixtures only.
- REMAINING: gate sweep at 67 of 199 (optional, resume only if nothing pending); level-up card closed as measured-correct (asks, offers, sends the picked one, both directions, three candidates, pin-verified).

## 14:17 SWEEP COLUMN SEMANTICS (read this before interpreting /tmp/sweep_results.txt)
- sweep2.sh writes: file \t rc \t reds \t cells. Column 2 is the EXIT CODE, not a red count. rc=0 all measured, rc=1 judged failure, rc=4 completed with >=1 UNMEASURED cell, rc=124 timeout under the sweep window. I misread column 2 as reds twice today - do not repeat it.
- Stale rows: sweep2 skips any file already in the results file, so an edited file keeps its old row. Purge with grep -vE '^(file1|file2)\.json' sweep_results.txt (backup at sweep_results.bak) then re-run.
- Sweep at 72 of 199 on eb2456d9. Trimmed seven re-run inside the sweep: 0 reds; 3257/3691/vyon rc=0.
- Census format main wants: one line per card - card, pick site, candidate count, window opens or not; correct-on-its-own-terms separate from defects; unjudged ones with the reason; rc stated per row; no fixing during the sweep; flag any green that carries AUTO-ANSWERED.

## 14:34 SWEEP METHOD (pin eb2456d9)
- sweep2.sh now: per-file window 75s (was 45s: 18 of 90 rows timed out), writes 5 columns: file, rc, reds, unmeasured, cells. Old rows have 4 columns - re-run them before census.
- Distribution at 77 of 199: rc=0 39, rc=1 26, rc=4 9+, rc=124 few. rc=1 rows are defect CANDIDATES, unread.
- Short windows hide cells: dark_sanctuary and dread_st_side were green at 26s and show reds at 75s because more cells execute. Always use the long window for the census.
- Before calling rc=124 a hang, grep the log for "SCRIPT ERROR" (a script error is a fixture defect, not a timeout) - main's rule from the spell lane's choice_cases case.
- Reading the rc=1 rows: the question per card is "what did the card print, and does the red describe a difference from that"; sort gate-tighter-than-text (often correct) vs gate-looser-than-text (usually real).

## 14:52 DECISIONS AND SORT PROGRESS
- MAIN'S DECISION: DO NOT convert the 166 omit-cancelable sites. The premise (that a one-row window is a defect) is unproven; the original's UI is not in the tree; 0a6c8bc stays but the 166 are left alone. It is now a recorded design decision: the game asks the player to confirm even with one legal target.
- SITE MAP DELIVERABLE: /downloads/site_map_predicate_kind.csv - 166 omit-cancelable (165 omit at tail, 1 explicit false); predicate kind: broad type/attr/level 114 (86 with no ask above), explicit card-id 39 (35 no ask), unclassified 13 (12 no ask). Text read of the call site, NOT a per-card rules read; the 13 need eyes.
- PRIOR QUESTION ANSWERED: the tree cannot say what the original does - ask_pick/choose_zone_then are remake GDScript; the data pack has card data not behaviour; README:1167 is our own harness convention.
- 26 rc=1 SORT: runner /tmp/sort26.sh (resumable, state /tmp/sort26.tsv, skips files present, excludes "(CONTROL" from the assertion count). Columns: file, reds, pump gaps, plain assertions. 8 of 26 done:
  trim class (reds with PUMP GAP, no assertion): ask_defer_2532, bdf_2870, dark_factory_3143, df3143_opp_gy, drift_3138_3142_engine, group_c_2646_skyscraper2, guards_redeyes_2
  FIXTURE (reported to main as an interrupt): fgate_player_route - UNKNOWN ACT KEY 'play_card' and 'enter_action9', so the gate never set; the assertion failure (field.10 == 1547 got 0; nsummon 0 got 8) is downstream. Label FIXTURE, not PRE-EXISTING.
- RULE FROM MAIN: a file with a real assertion mismatch and no control artefact is an INTERRUPT - send it alone immediately, do not bundle it behind trim bookkeeping.
- Sweep at 79 of 199; core_regression and field_2619 and dark_sanctuary still need their own long runs (rc=124 with cells=?).

## 15:02 SORT OF THE 26 rc=1 FILES COMPLETE (pin eb2456d9)
- Runner /tmp/sort26.sh, state /tmp/sort26.tsv (26 rows: file, reds, pump gaps, assertions; excludes "(CONTROL" from assertions but rows 1-5 predate that fix and need re-reading).
- SPLIT: 22 trim class | 1 FIXTURE (fgate_player_route: UNKNOWN ACT KEY play_card + enter_action9 -> mapping is {"op":"hand_activate"} and "action": 9; card 1547 UNMEASURED) | 1 REAL DEFECT (hero19_3256 Masked HERO Furnace: discard after the search has ONE candidate when hand holds 3256+2555+1003 -> player forced to discard the revealed card; measured after: hand [2555,1003], gy [3256]) | 2 UNRESOLVED (hero3628_disk_claim - pick declared as "answers"; hero_3212_attack_joey - 1 red, 1 pump, 4 assertions unread).
- NEXT: re-read rows 1-5 with the corrected counter; isolate 3628 by removing its answers key; read 3212's assertions; resume sweep at 79/199 (core_regression, field_2619, dark_sanctuary need long runs).
- MAIN'S RULES: interrupt on a real assertion mismatch, do not bundle it; do not fix during the sweep; census once, complete, with legend.

## 2026-12-09 15:35 run notes (sweep method, post-compaction)
- Sweep at 91 rows of 199. Remaining list: /tmp/remaining.txt.
- Long files (45-75s each) are chunked into 3-6 scenario pieces named zzchunk_<base>_<n>.json in the harness dir;
  one row per chunk, same cells, separate engine start. Verdicts unchanged (hero3687_c/d green both ways).
- Runner budget must satisfy budget + 75s window <= call timeout, or the call is killed and the row is lost.
  Safe settings: sweep2 LIST 30 with a 115s call, or sweep2 LIST 65 with a 118s call only when files are <50s.
- Harness flag --cell-budget=<s> (sweep5.sh) turns a never-idle cell into a named failure; it does NOT help a hang
  that happens after an AUTO-ANSWERED PROMPT line, which is a fixture fault (flip_nofixture). Use chunks for those.
- Parallel runs (sweep_par.sh) produce rc=137/rc=3 garbage - do not use.
- 3187 Shadow Mist named as a card defect (no optional_effect, choose_pile_then cancelable=false, text says "may").

## 2026-12-09 15:42 COUNTER BUG (important)
- The reds column of every row written before 15:42 is INFLATED: the pattern "^== CELL .*RED" also matches
  "UNMEASURED" (it ends in ...RED). True reds = recorded reds - unmeasured, exactly, for 5-column rows.
- All runners (sweep2..6, sweep_par) now use grep -cE "^== CELL .*' RED \(" and record reds/unm/cells correctly.
- The 61 four-column legacy rows were purged and are being re-run; list /tmp/legacy4.txt, combined work list
  /tmp/work_list.txt (legacy + remaining). Corrected view of the surviving pre-fix rows: /tmp/sweep_results_redfix.txt.
- Verified: hero97_plasma 3 "reds" were 3 UNMEASURED, 0 true reds; hero_3187_shadowmist 1 true RED.
- New true-red rows worth classifying: bdf_2870 (1), dark_factory_3143 (2), df3143_opp_gy (2), drift_3138_3142_engine (3, then hang),
  fgate_player_route (3, then hang), group_c_2646_skyscraper2 (1), guards_redeyes_2 (2), ha_b1 (1), ha_b2 (2), ha_b3 (1),
  hero19_3239 (1), hero19_3249 (2), hero19_3256 (2 = the Furnace defect).
- sweep6.sh runs Godot directly under a single Xvfb (:99) instead of xvfb-run per file: same verdicts, faster.

## 2026-12-09 16:00 Ra cell (parent request)
- Code: summon_window_closed_for_god at custom_duel_ops.gd:6495 (called duel_port_l.gd:1135, duel_port_h.gd:894).
  Ra's LP->100 is optional_effect in the card handler: custom_effects_monsters_1.gd:1829-1836, kind "normal"/"tribute".
- Cell zz_ra_selfeffect.json: board P1 hand [2501], P1 field 3x 77, LP 8000 both.
- joey_hand_action (god1.json shape) CRASHES the harness on this board: out-of-bounds writes at duel_harness.gd:6139-6146.
- core_hand_action action 0 reaches a prompt and stops: {type:1,msg:2,subs:[],buttons:2,default:-1,tribs:3} = the tribute dialog.
- NEXT: answer the tribute prompt (answers/dlg), get Ra on the field, then look for the LP yes/no:
  offered+declared-no -> LP stays 8000 and no AUTO-ANSWERED line; offered+yes -> LP 100; never offered -> no prompt line, LP 8000.

## 2026-12-09 16:04 Ra cell ANSWERED (closed, no defect)
- Rig: duel_harness act kind "summon_trigger", how "normal", Ra 2501 face-up in P0 z0. File zz_ra_selfeffect.json (3 cells).
- A (no answer): dialog left open, literal "Activate the effect of The Winged Dragon of Ra?" -> the prompt IS offered.
- B (answers [1]): GREEN, p0.lp == 100. C (answers [0]): lp stays 8000.
- God tribute-summon rigs do NOT complete: core_hand_action + 3 picks leaves the god in hand (same failure in the shipped
  god_core_pick.json Obelisk cell); joey_hand_action crashes the harness (out-of-bounds, duel_harness.gd:6139-6146).

## 2026-12-09 16:30 state
- Runner: /tmp/sweep7.sh LIST BUDGET WINDOW - auto-chunks any file that returns no cells count (uses /tmp/mkchunks.py,
  writes zzauto_<base>_<n>.json). It kills stale Xvfb and removes /tmp/.X99-lock first, and refuses to record a run that
  died in under 3s with no cells count (that is the stale-display failure mode; it once wrote 113 garbage rows - purged).
- Rows: 111 of 199 column-complete. List /tmp/work_list.txt (skip the ones already recorded).
- Known single-cell hangs, parked in /tmp/hang.txt: kitab_family_spells.json (hangs inside its first cell even alone).
- Remaining tail is slow: most files are 30-60s, so expect 2-4 files per 100s call.
- 11 rows with cells=? were purged at 16:31 and must be re-run through sweep7 (auto-chunk): /tmp/unjudged.txt
  hero97_plasma, hero_inert8, drift_3138_3142_engine, ds_neg, fgate_player_route, hero19_3229, hero3628_clause1,
  hero97_drawhand, hero_removal_2, horus_batch, leg7_green_b. Clean rows now 100 of 199.

## 2026-12-10 00:18 merged-run option (tested, NOT used for the census)
- `--scenarios=a.json,b.json,c.json` runs several files in one engine start. Output has
  "== FILE res://... scenarios=N (merged: one engine start for 3 file(s))" lines, then CELL lines in scenario order.
- Attribution by scenario name works (names are unique), so a merged run can yield per-file verdicts.
- NOT used: rc is per-process in a merged run, so the per-row rc column would stop meaning what the census legend says.
  Revisit only if the tail cannot be finished single-file.

## 2026-12-10 00:28 state (shell recovered at 00:03 after ~2h outage)
- Rows: 103 of 199. Runner /tmp/sweep7.sh LIST BUDGET WINDOW: auto-chunks (4 cells), recurses once (2 cells),
  parks single-cell hangs in /tmp/hang.txt (9 so far), keeps chunk work in /tmp/queue.txt, skips /tmp/chunked.txt.
- Tail profile: most remaining files are 30-60s or hang mid-cell; expect 0-3 rows per 100s call.
- Merged multi-file runs were tested (/tmp/merge_sweep.py) and shelved: the tail's hangs make batches useless,
  and rc in a merged run is per-process, which would break the census legend.
- Files parked as hangs (unmeasurable by this rig so far): ds_neg, kitab_family_spells, plus per-cell chunks of
  hero19_3229, hero3628_clause1, hero97_drawhand, hero97_plasma, hero_inert8.

## 2026-12-10 00:53 hang class characterised + measured
- A hang is NOT a prompt wait: it stops right after "GAME_LOADED" at the START of the next scenario, i.e. the
  engine setup for that scenario never completes (probe_clause_3188_red.json: cell 1 ran 7.6s, cell 2 never started).
- So for hang files the honest row is: rc=124, cells printed / cells expected. /tmp/hang_measure.py writes those to
  /tmp/rows_hang.tsv (6 cols: file, rc, reds, unm, cells_printed, cells_expected). Merge at census time and label them.
- Ordering matters: /tmp/work_small.txt sorts the remaining files by scenario count ascending - that is what turned
  0-1 rows per call into 5-6. Keep using it, not work_list.txt.
- Rows now 129 of 199; hang.txt 29 parked.

## 2026-12-10 00:57 3130 Level Up! two-candidate measurement (parent request, closed)
- Text from assets/cards/extra_cards.json id 3130: no "randomly" in it.
- zz_levelup_two_target.json: PROMPT opt "Level Up!: choose the face-up LV monster you send  mode=list",
  options ["Silent Magician LV4 ...", "Horus the Black Flame Dragon LV4 ..."]. Window OPENS, both listed.
- Undeclared -> harness engine answers (takes Silent Magician 2636 -> 2637). Declared Horus + Silent claim -> expect_fail_ran=1,
  so the declaration decides. Option order is not field order.

## 2026-12-10 01:08 hang class is NOT caused by the patch
- oc_1414_mon.json (1 cell) hangs at setup on the UNPATCHED tree too: rc=124, stops right after GAME_LOADED, zero cells.
  Same as patched. Tree restored by guard.sh -> 66bc6c7f35bc161503df67055ae89af2.
- So the tail's hangs are pre-existing fixture/rig failures, not a regression from the pick guard.
- Measurement for them: /tmp/rows_hang.py -> /tmp/rows_hang.tsv (file, rc, reds, unm, cells_printed, cells_expected).
  A 15s window still prints 0 cells for most, so the board never builds at all.

## 2026-12-10 01:25 tail measurement, method settled
- A FIXED short window is wrong for the tail: at 12s most files print 0 cells and look hung, but with an adaptive
  window (7 + 7*scenarios, capped 45s) the same files print their first cell and often a verdict
  (leg_kh_two_step 1/2 with a red, necrovalley_2846 1/2 with a red, sr3013 1/2 with a red).
- /tmp/hang_measure.py LISTFILE does this and appends to /tmp/rows_hang.tsv (file, rc, reds, unm, printed, expected).
  Run it with /tmp/untouched.txt. ~4 files per 100s call.
- State: 129 complete rows + 22 partial rows of 199 files. Remaining untouched list: /tmp/untouched.txt (regenerate as
  work_small.txt minus sweep_results minus rows_hang).

## 2026-12-10 01:54 tail rows
- rows_hang.tsv now 65 rows (partial: cells printed / cells expected). sweep_results.txt 129 complete rows.
- Remaining corpus files: see /tmp/untouched.txt (regenerate: work_small minus sweep_results minus rows_hang, drop zz*).
- zz* / zzchunk_* / zzauto_* are MY instruments, not corpus files - exclude them from the census denominator.
- New true-red partial rows worth classifying: prompt_which_twin (4/5, 4 reds), drift_3138_3142_engine (4/7, 3 reds),
  fgate_player_route (3/6, 2 reds), leg_joey (4/5, 1 red), p2529_settrap_picker (1/4, 1 red).

## 2026-12-10 02:10 CENSUS BUILT (measurement complete, classification partial)
- Gate list 199 entries = 179 corpus files + 20 of my own instrument files (zz_*, zzdr_*, zzprobe_*). All 179 corpus
  files now have a row: 108 complete (cells printed == scenarios), 71 partial. 129 sweep rows + 78 tail rows.
- rc distribution (files): 0 -> 41, 1 -> 41, 4 -> 23, 124 -> 70, plus 4 files with two rows (0/1, 0/4, 1/124, 4/124).
- 87 files green. 57 files carry >=1 true red (114 reds). 64 unmeasured cells across 42 files.
- CLASSIFIED 28: TRIM 16 (7 edited+green: hero19_3257, 3691, vyon, hero3687_c, hero97_captain_tenacious,
  fear_monger, celestial_clause2; 9 not yet edited: ask_defer_2532, bdf_2870, dark_factory_3143, df3143_opp_gy,
  drift_3138_3142_engine, group_c_2646_skyscraper2, ha_b1, ha_b2, ha_b3); PRE-EXISTING 6; REAL DEFECT 2
  (hero19_3256 Furnace, hero_3187_shadowmist); FIXTURE 1 (fgate_player_route); UNRESOLVED 1 (hero_3212_attack_joey);
  CELL-TO-FIX 1 (busy_3230_defer); NATIVE PATH 1 (joey_flute6).
- UNCLASSIFIED 64: 37 with reds (63 reds), 27 with only unmeasured cells (37 cells). These are measured, not judged.
- Deliverable: /downloads/player_choice_sweep_census.csv (file, rc, reds, unm, cells printed/expected, complete,
  nrows, source, class). Legend: rc = exit code (0 all measured, 1 judged failure, 4 completed with an UNMEASURED
  cell, 124 cut by window). Harness eb2456d9cf55286ef5d94e6b039d9f18, tree 66bc6c7f35bc161503df67055ae89af2.
- ds_neg and kitab_family_spells (previously unmeasured single-cell hangs) now have partial rows: ds_neg 3/5 with 1
  unmeasured, kitab_family_spells 3/10, no reds in either.

## 2026-12-10 02:18 WINDOW IS A REAL LEVER (parent priority 1, first pass)
- Short windows were manufacturing both false hangs and false clean rows. The 11 single-scenario red-bearing files,
  re-run solo at a 24s window (12+12*n), all print 1/1 cells; at the tail's 14s window they printed 0 and looked hung.
- 10 of the 11 are TRIM (PUMP GAP, zero plain assertion failures): leg_kh_answer_unused_red_arm (7 pump gaps),
  leg_kh_chain_parity (4), leg_kh_end_to_end (2), leg_kh_end_to_end_diag (2), leg_kh_until_own_turn (2),
  rota2725_deck_search (2), swap_vl (3), swap_vl_two_candidates (6), vl3201 (3), wr3315 (2).
- probe_clause_3235_red is an INSTRUMENT, not a card finding: it is a red-before cell asserting 3235 Necroid Shaman's
  clause works; it fails because the clause has no handler (3146 stays in the grave, never reaches the field).
  Label INSTRUMENT; the gate list was built by key-scan so a few non-zz probe_* files sit in it.
- necrovalley_2846 completes at a longer window: 2/2 cells, 2 reds (census had 1/2, 1 red). Window-cut rows must be
  re-run before their red count is used.
- MERGED MULTI-FILE RUNS ARE DEAD for this tail: one file that hangs at setup kills the whole batch (first batch of 4
  printed 0 cells). Solo runs only.
- Solo runner: /tmp/solo1.sh LIST BUDGET -> /tmp/solo1.tsv (file, rc, cells printed, expected, reds, unm, pump, assert).
  Window 12+12*scenarios capped 50s. ~5-6 single-scenario files per 100s call, ~2 two-scenario files.
- TRIM ledger now: 7 edited+green, 19 pending (9 from the rc=1 sort + these 10). REAL 2. INSTRUMENT 1. PRE-EXISTING 6.

## 2026-12-10 02:20 OWNERSHIP TEST (parent change 1) + red total restated
- git CANNOT separate my cells from the corpus: every one of the 199 gate entries was added in the base commit
  fec30b0 ("Instinct Agent notes..."), and all 127 cells I created during this audit are untracked (zz*, zzauto_*,
  zzchunk_*, zz_levelup*, zz_ra*) - none of them is in the gate list. So the gate list is 199 tracked entries and the
  zz_/probe_ prefix is a naming convention, not proof of authorship. probe_clause_3235_red is labelled INSTRUMENT on
  its own content (cell name says RED-BEFORE, "with no handler in the tree nothing happens"), not on authorship.
- RED TOTAL RESTATED: 86 reds over the 109 complete files. The other 29 reds sit in 70 partial files and are NOT
  counted. Any red figure quoted without "over N complete files" is not usable.
- SETUP HANG class (8 files, out of the card ledger): leg_ss8_busy_screen_red_arm, oc_1414_mon, oc_1414_nm,
  probe_clause_3235, leg_ss8_cost_choice_joey, ojama_match_calib45, p20_2818, flip_blanks. Never printed a cell at any
  window; oc_1414_mon proven identical on the unpatched tree. They measured nothing about a card.
- New verdicts at the honest window: hero97_sinister_necrom TRIM (2/2, 1 red, pump gaps 2), hero_3269_flash TRIM
  (2/2, 1 red, pump gaps 2), hero97_vicious_claws CELL-SIDE (2/2, 0 reds, 1 UNMEASURED).
- MERGED RUNS: dead for this tail (one setup hang kills the batch). Solo only, /tmp/solo1.sh.

## 2026-12-10 02:21 three more solo verdicts (honest window)
- hero_ds CELL-SIDE (2/2, 0 reds, 1 UNMEASURED). leg_kh_two_step TRIM (2/2, 1 red, pump gaps 2, assert 0).
  necrovalley_2846 TRIM (2/2, 2 reds, pump gaps 4, assert 0) - and its red count is 2, not the 1 the cut row showed.
- Ledger: TRIM 30 (7 edited+green, 23 pending), CELL-SIDE 2, SETUP HANG 8, GREEN 80, REAL DEFECT 2, PRE-EXISTING 6,
  FIXTURE 1, UNRESOLVED 1, CELL-TO-FIX 1, NATIVE 1, INSTRUMENT 1. Unclassified 49 -> 19 with reds.
- Next: keep going down /tmp/solo2_list.txt (smallest first) with /tmp/solo1.sh; parent's caution noted: smallest-first
  will surface more SETUP HANG rows before more verdicts, and a run of them is not a run of bad files.

## 2026-12-10 02:25 3130 LEVEL UP! RE-MEASURED ON THE CURRENT TREE (parent asked again; still CORRECT)
- Tree patched 66bc6c7f35bc161503df67055ae89af2, guard present. Files: zz_lv_idcheck.json (2 cells, rc=0),
  zz_levelup_two_target.json (2 cells, rc=0), zz_levelup_three_target.json (2 of 3 cells before a 40s cut, rc=124).
- EVERY cell on this board prints the window: "PROMPT opt Level Up!: choose the face-up LV monster you send  mode=list"
  followed by "PROMPT options: [...]" listing every legal LV monster.
- zz_lv_idcheck cell 1: declare Silent Magician (2636, zone 1) -> GREEN, asserted+4: 2636 to grave, 2637 in zone 1,
  2591 untouched. Cell 2: declare Horus (2591, zone 0) -> GREEN, asserted+4: 2591 grave, 2592 in zone 0, 2636 untouched.
  The declaration is consumed and decides.
- three-target: options print Swordsman(z2), Silent(z1), Horus(z0) - not zone order, not id order. Declare Horus ->
  2591 grave + 2592 zone 0 (asserted+6); declare Swordsman -> 2640 grave + 2641 zone 2 (asserted+6). Both GREEN.
- two-target cell 1 has no declared pick and reports AUTO-ANSWERED PROMPT (engine answered). That is the known rig
  limit: the unattended pick is not observable here. Cell 2 is the inverted control and goes GREEN with its
  "expected (CONTROL, must fail)" lines failing as designed -> the declaration, not the ordering, decides.
- NOT REPRODUCED: a 3130 green with "UNUSED DECLARATION, no list window opened". On this board the window opens in
  every cell. If that log exists it is another file; ask for the filename.

## 2026-12-10 02:26 THIRD DEFECT NAMED (interrupt sent): 3013 Spell Reproduction offers itself as a discard
- Board: p0 hand [3013,2984,1003], grave [1547], activate 3013 from hand, list_picks [0,0,0].
- Measured: expected grave.has:1003 true got false; expected grave.has:3013 false got true. The card sends ITSELF.
- Cause: custom_effects_spells.gd:2262 reads sr_own from ctx "pile_i", but custom_duel_ops.gd:4441 sets
  {"pile_i": z} if joey else {"hand_slot": z}. Player route has no pile_i -> sr_own = -1 -> filter excludes nothing.
  Correct read is custom_ojama.gd:300's pattern: ctx.get("hand_slot", ctx.get("pile_i", -1)).
- SAME SHAPE at custom_effects_spells.gd:2042 (own_slot from pile_i only) - NOT measured, next cell to write.
- Class: REAL, but not a pick-for-the-player defect: the window opens and the declared pick is honoured; the defect is
  an illegal candidate in the list. Not fixed.

## 2026-12-10 02:29 CORRECTION: my 3013 cause was WRONG; 2918 measured CORRECT
- 3013 is NOT discarded as its own cost. Log line "SPELL->GY 3013 after resolution" is the normal resolved-spell
  move, and the first discard pick's options were ["Spellbook Organization", "Polymerization", "Brain Control"] -
  3013 was NOT offered. The pile_i/hand_slot exclusion worked on this route. The cause I sent at 02:26 is unsupported.
- Real 3013 shape: the cost asks TWICE (two LIVE_CHOICE lines). Pick 1 -> Spellbook Organization (2984) moves to GY.
  Pick 2 -> Polymerization (1003) is selected and 1003 is STILL IN HAND after resolution.
  after: hand=[2521,2522,2522,1003] gy=[1547,2984,3013]. One of the two declared discards is answered and not applied.
- But the harness's own diagnostic on that second window says: "LIST PICK loc=14 row=0 row_card=1504 closed=-1 (row =
  what the tap asked the window for, closed = what the window returned: they disagree on a hit-area offset or on a
  pick swap)". So the second answer may be a RIG fault (window closed without returning a value), not the product.
  STATUS: UNRESOLVED, two candidate explanations. Discriminator: re-declare that cell with declare_picks instead of
  list_picks, or reproduce a 2-card discard cost on a second card.
- 2918 Double Spell MEASURED CORRECT on the player route (zz_2918_ownslot.json, 2 cells GREEN, control's inverted
  expectation failed as designed): after gy=[2984,1003,2918] - 2984 discarded as the cost, 1003 (the opponent's Spell,
  copied) ends in MY GY, 2918 in my GY after resolution. The site at custom_effects_spells.gd:2042 is NOT broken on
  this board, so the pile_i class is narrower than reported. Tell the parent the new lane's premise needs holding.

## 2026-12-10 02:30 SECOND CORRECTION: 3013 Spell Reproduction is CORRECT. Defect list stays at two.
- Decisive run zz_3013_gy.json (list_picks [0,0] so the card's own GY-target step is NOT steered):
  after: hand=[2521,2522,2522] gy=[1547, 1003, 2984, 3013]. BOTH discards landed (2984 and 1003 in the GY).
- Why the first cell looked broken: its third declared pick steered the card's OWN last step ("target 1 Spell in your
  GY; add it to your hand") and returned 1003 to the hand. My "second discard not applied" read was the card doing
  exactly what its text says. Lesson: a cell that declares more picks than the cost needs will steer the effect's
  later windows, and the end state then reads as a missing cost.
- 2918 Double Spell also correct. So the pile_i/hand_slot class has NO measured defect behind it: the exclusion works
  on both cards. Tell the parent the lane's premise is dead, not merely unproven.
- closed=-1 STILL PRINTS on harness eb2456d9 ("LIST PICK loc=14 row=0 row_card=1504 closed=-1"), and in these runs the
  pick WAS applied (the GY state proves it). So on this shape closed=-1 is a REPORTING fault, not a functional one.
  todo-01M9BZH99A2QVARPW687S9V607 is still open on this harness.
- Defect ledger unchanged: 3256 Masked HERO Furnace, 3187 Elemental HERO Shadow Mist. Nothing else.

## 2026-12-10 02:34 3013 ROUTE ANSWERS (parent's two asks)
- FILTER REUSE CONFIRMED BY CODE READ in my tree: custom_effects_spells.gd:2263 builds sr_flt with a HAND-slot exclusion
  and :2275 passes the SAME callable to choose_pile_then(LOC_GRAVE, ...). Two index spaces, one filter. The claim is
  real as code; line numbers differ from the parent's 2319 because that is a different branch.
- PLAYER ROUTE (attached zz_ctxkey_3013_player.json, st_native hand_activate): GREEN, 4 assertions, and the hand
  window IS observable - PROMPT options ["Spellbook Organization","Polymerization","Brain Control","Brain Control"] then
  ["Polymerization","Brain Control","Brain Control"]. "Spell Reproduction" is in NEITHER list: the activator is not
  offered as its own discard on the player route. Not a headless early return; the window printed.
- AUDIT QUESTION ANSWERED: an unused forbid IS flagged. The joey leak cell printed
  "COVERAGE ... declared=2 evaluated=1 NEVER RAN 1 of 2 claim(s); CLAIMS THAT NEVER RAN: forbid_prompt_options" plus
  "forbid_prompt_options declared but no list picker window opened, so the option check was never evaluated (a declared
  claim that never runs is not a pass)". And a forbid that RAN and matched nothing is a normal pass (probe cell with
  "Nonexistent Card Name ZZZ" GREEN, declared_and_evaluated=2). No new instrument row needed.
- JOEY ROUTE IS BLOCKED ON THE RIG, not measured: with prompt_pick forcing NETWORK the joey hand picker still never
  opens ("prompt_pick 'Spellbook Organization' declared but the engine never opened a picker window"). The fallback
  scoring path then retrieves NOTHING on both the collision board (target at GY index 0) and the CONTROL board (target
  at GY index 1), so the collision cannot be told apart from the joey route simply not resolving the card. The
  red-before/green-after cell the parent asked for cannot be built on this rig as described.

## 2026-12-10 02:41 run close: classification progress
- Judged at the honest window this run: hero8_3285 TRIM, hero8_3290 TRIM, hero8_3299 TRIM, horus_3400 TRIM,
  hero19_3239 TRIM, hero19_3249 TRIM, leg_kh_two_step TRIM, necrovalley_2846 TRIM (2 reds, pump 4), swap_hero3 TRIM,
  hero_ds CELL-SIDE, hero97_vicious_claws CELL-SIDE, sr3013 CORRECT ON ITS OWN TERMS, leg_joey FIXTURE.
- p2529_settrap_picker: CELL-SIDE SUSPECT. 3/4 cells at 95s. Its expects are dialog claims (dlgseen 2 got 1,
  dlgmsg 204 got -1) while its own note says the target picker is a DECLARE dialog and it declares list_picks, which
  were never used. Re-cut with declare_picks before it means anything.
- flip_blanks: NOT a setup hang after all - 2/5 cells at a long window, 0 reds. Moved back to UNCLASSIFIED/partial.
- Ledger now: GREEN 80, TRIM 35 (7 edited+green, 28 pending), SETUP HANG 7, PRE-EXISTING 6, FIXTURE 2, REAL DEFECT 2,
  CELL-SIDE 2, CELL-TO-FIX 1, UNRESOLVED 1, NATIVE 1, CELL-SIDE SUSPECT 1, INSTRUMENT 1, CORRECT 1, UNCLASSIFIED 39.
- 111 complete files, 88 reds over those 111. 12 red-bearing files still unjudged: continuous_spells_5, dark_sanctuary,
  dread_st_side, flip_blanks, hero19_b, hero8_3290_red, hero8_3299_red, horus_batch, ojama_joey2, ojama_match,
  prompt_which_twin, redeyes.
- Defect ledger unchanged: 3256 Masked HERO Furnace, 3187 Elemental HERO Shadow Mist.

## 2026-12-10 02:46 SPLIT + two big files judged
- Split done the way the parent asked: zzchunk2_<base>_<n>.json, 4 scenarios each, originals untouched.
  horus_batch -> 4 chunks, redeyes -> 4 chunks. Same naming works for dark_sanctuary (16) and ojama_joey2 (10).
- horus_batch FULLY MEASURED (16/16 cells): all 10 census reds are "FIELD ENTRY LOST AT SETUP" - the cell declares
  p0 zone 5 empty and the board holds 3400/3405 there. Setup guard, not a card. Class FIXTURE.
- redeyes 8/16 cells: chunk0 3 reds (2 FIELD ENTRY LOST AT SETUP = fixture; 1 "Insight" cell = PUMP GAP only, a trim
  candidate), chunk1 4/4 GREEN. Chunks 2-3 not run yet.
- New class tell worth keeping: a RED cell with pump=0 and assert=0 is a SETUP GUARD (FIELD ENTRY LOST / card not in
  pile / wrong dialect), never a card finding. Count "FIELD ENTRY LOST" in the runner so these are labelled at a glance.

## 2026-12-10 02:56 BIG FINDING: the census red total measures the run shape, not just the cards
- Files whose census reds did NOT reproduce at an honest window: dark_sanctuary 3 -> 0 (4 chunks, 16/16 cells, 6 green
  + 6 unm), dread_st_side 2 -> 0 so far (3/6), flip_blanks 1 -> 0 so far (2/5), continuous_spells_5 2 -> 0 so far
  (4/8), prompt_which_twin 4 -> CELL-SIDE (3061 search list never opens headless: listcount 0, listloc -1, declared
  list_picks unused; needs prompt_pick), horus_batch 10 -> FIXTURE (FIELD ENTRY LOST AT SETUP), redeyes 3 -> 2 fixture
  + 1 pump gap.
- So "N reds over M complete files" is a count of red VERDICT LINES, not of card defects, and quoting it as a defect
  figure overstates. The honest defect figure is the judged ledger: 2 real defects.
- hero19_b's red is NOT a pick claim: 3215 Grandmerge expects p0.validated==1024 (fusion-summon offer bit) got 0.
  Outside the pick class, needs an unpatched comparison before it is called anything.
- Remaining red-bearing unjudged: ojama_joey2 (chunk0 mixed, chunks 1-2 owed), ojama_match (not run yet).

## 2026-12-10 02:57 RED PILE CLOSED: every red-bearing file now has a verdict or a named class
- ojama_joey2: NOT JUDGEABLE IN THIS SWEEP. All cells are joey dialect (jfield/jplace/jgy/jst/jst_up, no `field`), which
  a Core run never executes; the one red also carries a WRONG PLAYER warning. Needs --game=joey.
- ojama_match: CELL-SIDE. 3181 Match declares 3 list_picks that were never used (no list window headless), 5 assertions
  passed. Needs prompt_pick.
- UNCLASSIFIED-with-reds is now 0.
- NEXT: the 30 pending trims as one batch; repair the CELL-SIDE files with prompt_pick.

## 2026-12-10 02:59 FOUR TRIMS APPLIED AND VERIFIED (method now proven)
- hero8_3290_red: act.list_picks removed from cells 0/1 -> 3/3 GREEN rc=0, no PUMP GAP.
- hero8_3299_red: same, 2 cells -> 3/3 GREEN rc=0.
- hero19_3239: TOP-LEVEL list_picks removed from 1 cell -> 4/4 GREEN rc=0.
- hero19_3249: TOP-LEVEL list_picks removed from 2 cells -> 4/4 GREEN rc=0.
- METHOD that worked: back up to /tmp/<file>.json.bak, remove the pick key AT THE LEVEL THE FAMILY USES (act.list_picks
  for hero8_*, top-level for hero19_*), keep every expect, put the evidence in the cell note, re-run the real file and
  require rc=0 with zero PUMP GAP. Verify a copy first when the shape is new.
- TRIM ledger: 11 done, 26 pending.

## 2026-12-10 03:01 TRIM PROOF for hero8_3290_red (the parent's rule, satisfied by measurement)
- Unpatched tree (a33a326ad9ab81bad3b071fc5d276017) running the ORIGINAL cell: "LIST ENTRIES [[2563]] rows=1" and the
  cell GREEN there. So before the one-candidate guard the pick was a real one-row window.
- Patched (66bc6c7f35bc161503df67055ae89af2): that window no longer opens, the declared pick is never consumed
  (PUMP GAP 1 of 1, reds 2) -> the red was the unconsumed declaration, not the card.
- After removing act.list_picks: 3/3 GREEN rc=0, no PUMP GAP. Tree restored and guard verified in the same call.
- All four trimmed files now carry a note stating WHAT was removed, from WHICH key, how to REVERT, and the evidence -
  so a revert needs no backup file. (/tmp may not survive a sandbox restart; do not rely on .bak files.)

## 2026-12-10 03:22 TRIM BATCH: 9 verified, and three new classes that are NOT trims
Method now: /tmp/trimrun.py LIST BUDGET (sequential, xvfb-run, per-run timeout min(20+20n,75)), state in
/tmp/trim_state.tsv, originals copied to /downloads/trim_bak/ (durable) before any edit. Discriminator added: if the
PRE run shows LIST ENTRIES / "list window is still open" / AUTO-ANSWERED PROMPT, the window DOES open and the declared
pick is simply not the one it reads -> declaration-shape mismatch, file left untouched.
- TRIM_OK this run (rc=0, reds=0, pump=0, assert=0): ask_defer_2532, bdf_2870, leg_kh_end_to_end,
  leg_kh_end_to_end_diag, leg_kh_until_own_turn, leg_kh_two_step, rota2725_deck_search, vl3201, wr3315.
  Trim ledger: 20 done, 8 pending + 1 file not on disk.
- CELL_SIDE_DECL (window opens, declaration not consumed -> not a trim): dark_factory_3143, df3143_opp_gy. Removing the
  pick leaves the window OPEN at scenario end and turns pump gaps into assertion failures. Restored untouched.
- INSTRUMENT_RED_ARM (the red IS the measurement): leg_kh_answer_unused_red_arm ("ANSWER-CONSUMPTION RED ARM"),
  leg_kh_chain_parity (parity probe, declaration aimed at an empty zone on purpose), swap_vl and
  swap_vl_two_candidates (their own expect lines read "(CONTROL, must fail)"; verdict says control-ok).
- CELL_TO_FIX (trim removes the red but the cell then cannot measure): group_c_2646_skyscraper2, necrovalley_2846.
  After the pick is removed the run exits 4 "UNMEASURED: every asserted key already held its expected value before the
  act" - a negate cell whose assertion is true before the act as well. Restored untouched; they need a positive key.
- VOLTIC 3201 IS CORRECT, and this closes the swap-arm scare. New cell zz_vl_two_p0.json (p0, no swap, banish
  [2555 Avian, 2556 Bubbleman], act.list_picks [1]): "LIST ENTRIES [2555,2556,0,0,0] rows=2" and GREEN - the player's
  second pick is honoured, Bubbleman arrives and Avian stays banished. The swap arm's auto-summon of 2555 is a
  swap-arm artifact (its expects deliberately sit on the wrong player), never a card finding.
- swap_hero3_ss2_3271_3273.json is NOT on disk under that name; locate it before calling it pending.

## 2026-12-10 03:26 THE FIFTH TELL: 47 cells, not three (measured, plus a static screen with its limits)
- Engine-measured figure: 47 distinct cells in 46 files carry "UNMEASURED (every asserted key already held its expected
  value before the act)". 28 say CONTROL / ALREADY-WORKING / NEGATIVE / RECIPE in their own names (negative controls as
  designed). 19 are plain claims: necrovalley 2846, 2604 Marshmallon Glasses, 3670 Night Watchman declining, 3628 clause
  2, 3690 Hero Medal, 2726 seed5/seed6, ds_coin_tails_nothing_happens, ds_unaffected_by_native_destroy, the leg7k/leg7t
  refused arms, PILE_VIEW loc 14, Ra C LP-prompt-No, 2535 needs_prompt, the DS-NEG-a1 arm, the 3256/ss_lock probe.
  Full list /downloads/alreadyheld_cells.txt. So it is a corpus class, not three cells: the parent's bet was right.
- Static screen (/downloads/lane_state/preassert_scan.py, out /downloads/preasserted_scan.csv): 179 files, 547 cells with
  expectations. A_TESTS_NOTHING 33 (every assert holds at open and nothing deliberately placed), C as specified 146,
  B_WEAK_VALID 40, PARTIAL_has_unknown 58, NOT_JUDGEABLE_partial 7, NOT_JUDGEABLE_opening 22 (opening state not
  derivable: those cells put card NAMES in deck/hand lists, not ids).
- The 146 is why the flat rule does not work: asserting a card stays where the setup put it is a real assertion, and only
  effect knowledge separates that from vacuity. The engine's UNMEASURED line is the figure to quote; the static scan is a
  screen. Fifth tell written into the corpus README with both numbers and that caveat.
- No cell was fixed in this run.

## 2026-12-10 03:36 TRIMS FINISHED: ha_b3 (answers), drift (3 picks), redeyes (3 picks via chunks)
- ha_b3: the unused declaration was the TOP-LEVEL "answers": [1] on cell 0, not a list_picks (PUMP GAP said "1 of 1
  declared answers were never used"). Proved on a copy first (rc=0, 4/4 GREEN, pump 0), then applied: rc=0, 4/4 GREEN.
  New sub-shape: an unused ANSWER declaration reads exactly like an unused pick in the PUMP GAP line.
- drift_3138_3142_engine: act.list_picks removed from cells 0,1,2. pump 6 -> 0, three cells RED -> GREEN, 6 of 7 green.
  rc stays 1 for two cells the trim did not touch: "CONTROL 3138 ... must go RED" (red is its job) and "ALREADY-WORKING
  3142: a non-Red-Eyes monster in the GY must not be summoned" (UNMEASURED, both keys hold before the act - fifth tell).
- redeyes: cells 2, 9, 12 trimmed in redeyes.json and mirrored into zzchunk2_redeyes_0/_2/_3. chunk3 all GREEN, chunk0
  Insight cells GREEN, chunk2 pump gaps 0. Remaining reds are all FIELD ENTRY LOST AT SETUP fixtures. ONE pump gap still
  prints inside a fixture cell (Spirit, chunk0) - that is a setup failure, not a stale declaration: do not trim it.
- Trim ledger: 24 done (22 single-file + drift + redeyes). swap_hero3_ss2_3271_3273.json still not on disk.

## 2026-12-10 03:38 LOOSE END CLOSED + the prompt_pick mechanism, read from the source
- swap_hero3_ss2_3271_3273.json does not exist; the real file is swap_hero3_ss2_3273_3271.json (digits reversed in
  the census/list). Both its cells are SWAP arms (names end "[SWAP: ... expects still on p0 - must fail]", keys
  expect_fail + expect_guards), so its 4 assertion failures are "(CONTROL, must fail)" lines and its 11 pump lines are
  the swap artifact. Class INSTRUMENT_RED_ARM, untouched.
- The p0 sibling hero3_ss2_3273_3271.json is the measurement: rc=0, 2/2 GREEN, pump 0, and "LIST ENTRIES
  [2555,2556,0,0,0] rows=2" - Solid Soldier 3273 (hand) and Liquid Soldier 3271 (GY) both open a two-row window and
  honour the second pick. Both cards CORRECT. TRIM LEDGER FINAL: 24.
- PROMPT_PICK, from duel_harness.gd:3572-3660: setting prompt_pick installs CustomDuelOps.net_test_hook and sets
  duel.game_mode = GAME_NETWORK; the hook prints "PROMPT <kind> <text>" and for declare_mode=="list" prints
  "PROMPT options: [...]" then answers by matching the prompt_pick / prompt_picks label against the option text. So a
  headless cell with no NETWORK mode never sees the window and the engine takes its own choice - that is why the four
  CELL-SIDE cells cannot see theirs. THE COST: the trailer prints "SYNTHETIC QUESTION ... these prove what the client
  does with an answer and cannot prove the card asks", so every repaired cell must carry that sentence in its note.
- A repaired cell's list_picks is NOT consumed by the hook (the hook answers directly), so the repair is to replace
  list_picks with prompt_pick/prompt_picks labels, not to add prompt_pick beside it.

## 2026-12-10 03:38 REPAIR PROBE on ojama_match: prompt_pick reveals the windows
- zz_om_prompt.json = a copy of ojama_match.json with prompt_pick "" + prompt_pick_any true on cells 0,5,7 and their
  list_picks removed. It forces NETWORK, so the hook prints the windows instead of the engine choosing silently.
- RESULT: 7 of 9 cells GREEN, and the hook printed real list windows for the GY-effect cells:
  "PROMPT opt Choose a banished Ojama monster (1/3) mode=list" and "(2/3)", twice each. The trailer says
  "SYNTHETIC QUESTION 3 cell(s)" - the honest weakening the parent asked to keep in the note.
- Cell 0 ("send Green from hand, add Yellow + Armed Dragon") is STILL RED under the probe: its gate is
  "PROMPT opt Ojama Match: Normal Summon one of those monsters? mode=" (mode empty = a plain yes/no opt, not a list),
  so its remaining red is not a missing list window. Diagnose cell 0 separately before touching it.
- Cell 8 is the "Extra Deck expectation inverted (must fail)" control, RED by design.
- NEXT: build the real repair for cells 5 and 7 from the printed option text ("Choose a banished Ojama monster (n/3)"),
  then the same probe pattern for prompt_which_twin, hero_ds and hero97_vicious_claws. Probe file stays as
  zz_om_prompt.json (zz_ = instrument prefix, outside the corpus count).

## 2026-12-10 03:45 THE FOUR CELL-SIDE REPAIRS SPLIT THREE WAYS (two of them are not prompt_pick at all)
- ojama_match: REPAIRED and green. Cells 5/7 (and the inverted control, cell 8) now use prompt_pick/prompt_picks labels
  naming the banished cards instead of option 0 everywhere; cell 0's three stale list_picks removed (every pick forced:
  one Ojama in the deck, one Armed Dragon 2508 LV10 on decktop, and only Yellow is normal-summonable). Real file:
  rc=0, PUMP GAPS 0, every cell green except the CONTROL which goes RED as designed, trailer "SYNTHETIC QUESTION 3".
- hero_ds and hero97_vicious_claws are NOT prompt_pick repairs. Run today: rc=4, reds=0, pump=0, first cell GREEN, second
  cell UNMEASURED "every asserted key already held its expected value before the act". They are FIFTH-TELL cells and the
  fix is one positive key each, which is the 19-cell job already queued.
- prompt_which_twin CANNOT be repaired with prompt_pick, and this is the finding worth keeping: the cell asserts the
  client prompt surface (p0.dlgseen, p0.dlgtext.has:"from your Deck", p0.listcount, p0.listloc.0 == 13/14) and the
  NETWORK hook BYPASSES that surface. Probe zz_pwt_probe3.json (prompt_pick_any + pile_picks [0]) shows the card's real
  shape - "PROMPT opt Add 1 "Dark Scorpion" from your Deck to your hand? mode=" then "PROMPT pile row=0 declared=[0.0]" -
  and every surface key collapses: dlgseen 0, dlgtext 0, listcount 0, listloc.0 -1. So the repair would delete what the
  cell measures. Leave it labelled; it needs the native prompt surface, not the fixture hook.
- RULE: prompt_pick repairs a cell that asserts an EFFECT OUTCOME. It cannot repair a cell that asserts the PROMPT
  SURFACE (dlgseen/dlgtext/listcount/listloc), because the hook is the thing that answers instead of the surface.

## 2026-12-10 03:48 CELL_SIDE_DECL MECHANISM NAMED + dark_factory_3143 repaired
- MECHANISM: the cells declare MORE list_picks rows than the custom list window raises. The window raises once per
  resolution ("LIVE_CHOICE list row 0 of 2 kind=custom (custom_pick=[...])", once per cell) and is answered from
  list_picks[0]; extra rows are never consumed, and the harness prints "declared list_picks were never used (no list
  window opened for them)" - a sentence that reads as if no window opened at all.
- Source: consumption at _answer_open_picker (duel_harness.gd:11636), called only from CARDACT (:4583) and CHOICE
  (:11814); accounting at :11903 `picks.size() - li - _list_row_used`.
- SECOND BUG (reporting, same family as closed=-1): a cell declaring 2 rows and consuming 1 prints "1 of 1", not
  "1 of 2". The count does not match the declaration it describes. Reproducible; cause not yet asserted.
- REPAIRED: dark_factory_3143.json list_picks [0,0] -> [0] in both cells. rc=0, pump 0, both GREEN, control still
  "CONTROL OK: false expectation failed as intended". Copy-first, note carries evidence + revert.
- REMAINING four: df3143_opp_gy, ha_b2, horus_3400, hero_3269_flash - same edit, but verify the row count per file on a
  copy first (they may raise two windows).
- CLASS RENAMED: not "declared pick at the wrong level" but "the cell declares more picks than the card asks" - the
  fixture-bigger-than-the-card error, the mirror image of ojama_match cell 0.

## 2026-12-10 03:53 THE FIVE CELL_SIDE_DECL FILES: three repaired, one is a fixture, one was never a declaration problem
- dark_factory_3143: 1 window per cell ("LIVE_CHOICE list row 0 of 2 kind=custom"), declared 2 rows -> cut to [0]. rc=0, pump 0.
- df3143_opp_gy: cells 1 and 2, 1 window each, declared [0,0] -> cut to [0]. rc=0, pump 0, 3/3 GREEN.
- ha_b2: cell 0 was already fine (1 window, 1 row). Its reds were the ANSWER noun on cells 1 and 2 ("1 of 1 declared answers
  were never used") - stale top-level answers [1] for cards that never ask a yes/no in those arms. Removed: rc=0, pump 0, 3/3 GREEN.
- horus_3400: NOT this class. Cell 2 declares one row and raises ZERO windows, and the run says why:
  "!! FIELD ENTRY LOST AT SETUP 'H3400 KS face-up, 1 card in hand, Horus in Deck -> second effect on': player 0 zone 5
  declared 0, board now holds 3400". A setup guard, so the cell never gets to ask. Class FIXTURE; untouched.
- hero_3269_flash: cell 0 declared FOUR rows and the harness said "2 of 4 declared list_picks were never used" - so TWO windows
  opened and were answered. Cut to two rows: pump 0, cell 0 GREEN; cell 1 (ALREADY-WORKING) is the fifth-tell UNMEASURED one.
- THE ROW COUNT IS PER FILE AND THE HARNESS STATES IT: "N of M declared list_picks were never used" gives M and the shortfall, so
  M - shortfall is the number of windows. That is the cheap way to get the count without guessing - except when the denominator
  has already shrunk (the known :11903 bug), so confirm with the LIVE_CHOICE line count.

## 2026-12-10 03:57 necrovalley_2846: declaration cut, negate arm declared UNMEASURED by construction
- The unused declaration was act.list_picks [0], NOT the scenario top-level list_picks. Cutting the top level was a silent no-op
  and the gap line kept firing - that is the tell. After any cut the gap line must change or the cut did not land.
- Cut act.list_picks from both cells: pump gap gone, no PUMP GAP lines, cell 1 GREEN (12.3s).
- Cell 0 is a NEGATE arm and is un-keyable by construction. The harness now says it itself:
  "UNMEASURED (every asserted key already held its expected value before the act (2 of 2: p0.grave.has:2555, p0.field.0) -
  the cell asserts the board it set up, not the effect)". "Blocked" and "never ran" are the same board, so no key from this
  effect can distinguish them. The negate is measured through its HOLDS sibling, cell 1 (field.0==2555).
- DEAD KEY FAMILIES for the activating card under drive:true: p0.grave.has:<act card> (proved failing on the HOLDS arm too,
  where the card unquestionably resolves) and p0.hand.has:<act card>=False (card stays in hand). Do not propose either again.
- RED-BEFORE RULE: break the EFFECT, not the ACTIVATION. Declining the activation (dlg_ans 0) still runs the cell, but emptying
  the hand makes the cell refuse at setup with no verdict line, and a refusal is not a red.
- Revert for this file: restore act.list_picks [0] on both cells.
- Reusable detector: "every asserted key already held its expected value before the act" IS the fifth tell, machine-reported,
  with the inert keys named. Read that line before inventing a key.

## 2026-12-10 04:00 THE EXPECT-KEY VOCABULARY, read from the instrument: _query() at duel_harness.gd:10823-11157
- There are ~60 readers, not the handful the README lists. Anyone keying a fifth-tell cell should read this range before
  inventing a key, because most "no key can move here" conclusions were made against a vocabulary of five.
- Readers seen: atk atkpos attr canatk canhopt cannormal canopd canopt canspecial cantgt chaindepth chainneg cmds count
  counter deck deckat decktop def delayed direct dlg dlghas dlgmsg dlgseen dlgtext dlgtype events field field_art final flag
  freezone fused_ids hasatk isnamed isturn known level list listcount listloc loc lp netop netreq nsummon ojama_lock phase
  ritualrow sanct sbskip spell spirit terrain top tribreq turnno type up usable validated winner zone.
- The ones that answer the "did it act or was it never asked" blind spot, with their reader:
  * dlgseen  -> _dlg_seen, "dialogs answered during the scenario act (0 = no prompt was ever shown)" (line 11047 area).
  * listloc  -> _prompt_nth("list","loc",N): where row N of a list window actually pointed. This is the native-list-window
    gap (prompt_which_twin) from the reading side.
  * usable   -> CustomDuelOps.monster_zone_usable(duel,p,z): a zone that can receive a summon.
  * validated -> _validated: the instrument's own validation flag for the act.
  * canatk / canspecial / cannormal / canopd / canopt / canhopt -> the legality readers; legality separates a REFUSAL from
    an unplayable card, which is the distinction the refusal arms need.
- Earlier conclusions that stand and are NOT overturned by the bigger vocabulary: p0.grave.has:<act card> and
  p0.hand.has:<act card>=False do not move for an activating card under drive:true (both proved failing on a resolving arm).
  The new vocabulary is where the replacement keys come from, not those two.
- Corpus-file state: necrovalley_2846 has act.list_picks [0] removed from both cells (revert: restore it). Cell 1 GREEN,
  cell 0 UNMEASURED by construction (negate arm, both keys inert per the harness's own "2 of 2" line).
- hero_ds cell 1 and hero97_vicious_claws cell 1 are the same shape, harness-named:
  hero_ds: "every asserted key already held its expected value before the act (1 of 1: p0.field.5)"; cell 0 GREEN.
  hero97_vicious_claws: "(2 of 2: p0.hand.has:3618, p0.field.0)"; cell 0 GREEN. Both are must-not-happen arms whose proof is
  the paired arm, unless a legality reader (canspecial/canatk/usable) can carry the key.

## 2026-12-10 04:02 READER TABLE: WHICH TREE MY NUMBERS CAME FROM
- My list came from tree md5 eb2456d9cf55286ef5d94e6b039d9f18, 15,172 lines (the build-135 worktree the corpus runs in here).
  In THAT file _query() is at 10823-11157 and the match arm has 64 distinct reader labels.
- The shipping tree differs: release/1.4.1, duel_harness.gd md5 2a814755, 16,267 lines, _query() at 11839-12190,
  69 distinct readers / 73 case labels (counter, atkpos and canopd each appear twice). The README carries the shipping numbers.
- CONSEQUENCE: never quote either range as "the" reader table. Re-enumerate from the file in front of you and say which tree.
  The reader NAMES are stable across the two trees; the offsets are not.
- pN is mapped once by _rp() before the match, with _RAW_P_KEYS the named exception and chainneg.<n> handled before the match.
  That is what makes a pN key legal to write at all.

## 2026-12-10 04:03 INSTRUMENT BUG: the per-cell prompt counters are reset AFTER the pre-expect snapshot, so dlgseen/listloc/listcount leak from the previous cell
- duel_harness.gd (tree eb2456d9, build-135), per-cell setup order:
  * :3915 _pre_expect.clear(); :3918-3925 the pre-act snapshot loop reads _query() for every expect key.
  * :3957 _dlg_seen = 0 and :3958 _prompt_log = [] happen AFTER that loop.
  So the pre-act value of p0.dlgseen / p0.listloc / p0.listcount is the value left by the PREVIOUS cell in the same file.
- MEASURED: hero_removal_2 cell 1 ("3670 declining the prompt") with p0.dlgseen==1 added.
  * run alone (single-scenario file): GREEN, dlgseen reads 1 after the act, 0 before. The key works.
  * run in its file after cell 0 (which opens the same prompt): UNMEASURED, "every asserted key already held its expected
    value before the act (6 of 6: ..., p0.dlgseen)". The pre snapshot inherited cell 0's 1, so the harness called the key inert.
- CONSEQUENCE FOR THE CORPUS: p0.dlgseen is unusable as a positive key for any cell that is not first in its file, whenever the
  preceding cell asked a prompt. Five of the proposed keys are dlgseen. Same for p0.listloc / p0.listcount (the PILE_VIEW
  key and the prompt_which_twin readers) - their pre values are inherited too.
- FIX (one-line, harness): move _dlg_seen = 0 and _prompt_log = [] above the pre-expect snapshot loop at :3915. Nothing else
  reads those two before :3957.
- WORKAROUND until the fix lands: prove a dlgseen key by running that cell alone, and say so in the note; or use a reader whose
  pre value cannot be inherited.
- ALSO: my first red-before for 3670 was invalid - I changed ap/az to 0/0, which was already the attacker's position, so the
  probe was the same board and came back GREEN. A probe that changes nothing proves nothing; verify the probe differs in the
  board read before trusting its verdict.

## 2026-12-10 04:04 THE ORDERING FIX: CUT, PROVED, PATCHED (md5 of patch 8a09da7ebcc3141764fa724333a384a5, 23 lines)
- Patch file: /downloads/duel_harness_order_fix.patch, 2 hunks, 5 lines added (3 comment + the 2 moved resets), 2 removed.
  `patch --dry-run` against the unpatched harness: applies clean.
- It is cut against MY worktree's harness (build-135, eb2456d9, 15,172 lines), NOT release/1.4.1 (2a814755, 16,267 lines).
  I do not have 1.4.1 checked out, so I could not apply-check it there. The hunks are context-anchored (no reliance on line
  numbers), and the anchor text is identical in both trees: "_pre_expect.clear() / _no_delta_keys.clear()" for the first and
  "_check_act_kind_known(act_kind) / _dlg_seen = 0 / _prompt_log = []" for the second. Whoever lands it on 1.4.1 must run
  git apply --check and expect a line-number shift.
- PROOF, the exact case that failed, run IN ITS OWN FILE (not standalone), hero_removal_2.json, 5 cells, 68.3s:
  BEFORE (unpatched, eb2456d9): cell 1 "3670 Night Watchman: declining the prompt leaves the defender standing" =
    UNMEASURED, "every asserted key already held its expected value before the act (6 of 6: p1.field.0, p1.grave.count,
    p0.field.0, p0.lp, p1.lp, p0.dlgseen)".
  AFTER (patched, harness md5 now 2518b794a074eefff7437570040df3b7): cell 1 = GREEN. Cells 0 and 2 also GREEN.
  Cells 3 and 4 stay UNMEASURED ("4 of 4" and "2 of 2") - they are the self-labelled ALREADY-WORKING controls and should.
- EFFECT ON THE WORKTREE: every verdict taken after 04:04 in this tree is on harness 2518b794, not eb2456d9. Any earlier
  UNMEASURED that was caused by inherited dlgseen/listloc/listcount may now read GREEN; that is the fix, not a card change.
- Cell edit landed with it: hero_removal_2 cell 1 now carries p0.dlgseen == 1 with a note naming the key, the red-before
  intent and the revert (drop p0.dlgseen from cell 1).

## 2026-12-10 04:10 ORDER FIX RE-CUT ON RELEASE/1.4.1 (the tree that ships), patch md5 844b4b8c4f7ba9824fdec905d563452c
- The first patch was cut on build-135 (eb2456d9) and its hunk 1 did not anchor on 1.4.1, because 1.4.1 has TWO
  _cell_answers_declared = true sites (4206 and 4218) plus a step-scan loop that build-135 does not have in that shape.
  That was my error: a patch cut on one tree, described as general.
- RE-CUT ON THE REAL TREE: worktree /tmp/wt141 at origin/release/1.4.1 (ea99ce78), duel_harness.gd md5 2a8147557b516a21e18ed5ec41a0ea6d,
  16,267 lines. Read 4190-4235 and 4265-4285 before writing the line.
- WHAT 1.4.1 ACTUALLY NEEDS: ONE reset site, not two. The declaration scan does not read the prompt counters, and the step scan
  neither, so the snapshot at :4223 is the only reader before the old reset. No second reset was needed and none was added.
- THE PATCH: /downloads/duel_harness_order_fix_141.patch, 25 lines, 2 hunks, 5 added (3 comment + 2 moved), 2 removed.
  * hunk 1 inserts _dlg_seen = 0 and _prompt_log = [] at 4226-4227, immediately above _pre_expect.clear() (which moves 4223 -> 4228).
  * hunk 2 removes _dlg_seen = 0 (old 4272) and _prompt_log = [] (old 4274) from after _check_act_kind_known (4271); _auto_implicit
    at 4273 stays where it is. Nothing else moves, nothing renamed.
  Harness md5 2a814755 -> f0216ea729f3be019ff924cb58db0a3c.
- APPLYING IT: `patch -p1` applies clean (dry-run and real, md5 verified). `git apply` SKIPS it - "Skipped patch" - because its
  already-applied heuristic sees the two added lines already present elsewhere in the same file; the patch is not applied, it is
  skipped. Use patch -p1, or hand-apply the 2-line move.
- PROOF ON 1.4.1, hero_removal_2 cell 1 "3670 Night Watchman: declining the prompt", probe key p0.dlgseen == 1, run IN ITS FILE:
  * unpatched (2a814755): UNMEASURED, "every asserted key already held its expected value before the act (6 of 6: p1.field.0,
    p1.grave.count, p0.field.0, p0.lp, p1.lp, p0.dlgseen)".
  * patched (f0216ea7): GREEN. Cells 0 and 2 also GREEN; cells 3 and 4 stay UNMEASURED (the ALREADY-WORKING controls).
  * the probe key was reverted afterwards; wt141 is pristine (2a814755) and the patch is the only artefact.
- COLD TREE NOTE: wt141 needed `--headless --path . --import` once (21.8s) before any cell would run; without it every script
  failed to parse (BuildInfo / Layout / NativeClock not declared) exactly as the ship lane reported. Warm, a 5-cell file is 65s.
