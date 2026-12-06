# Review of the 147 cells outside st_native that declare no claim

Tree: record-only-harness 48eab53 (driver md5 086eba6e00fb76f4702ea1aa92b6037a) plus this branch's driver change, so the tree at this head runs driver md5 12d8382ca2d822075c2cce307923dbb2. Branch record-only-review-154.

Exit rule, implemented and proven (driver md5 5ca28985a0d48d2752cf686520cf7ff7). A run exits 0 if and only if either at least one cell was judged, or every executed cell carries its own record_only marker and every executed cell's marker was actually read; anything else exits nonzero, including a file that was meant to assert and asserted nothing. The exit line prints judged=, record_only=, failed=, cells_read= and record_red= on every run, zeros included, and a machine-readable RECORD_RED_CELLS line names every record-only cell that raised events; if record_red>0 and the names do not agree in count, the run forces a non-zero exit rather than printing a number nobody can check. Four proofs on that driver: kb3039 (three judged claims) EXIT judged=3 record_only=0 failed=0 cells_read=3, rc 0; tr7 (three record-only cells) EXIT judged=0 record_only=3 failed=2 cells_read=3, rc 0, with its own line because one record cell raised events; 2626 Reactor Slime (a judged claim that fails) EXIT judged=1 record_only=0 failed=2 cells_read=1, rc 1, still RED; and a copy of tr7 with one cell's marker removed, which the pre-flight refuses and which exits 1 with judged=0 record_only=2 cells_read=3, so the marker, not a file-level flag, is what buys the pass. A mixed file (ss_3046_3071, one claim and two record cells) EXIT judged=1 record_only=2 failed=0 cells_read=3, rc 0, which shows the two paths do not interfere.

The NO-EXPECTATION-REGISTERED guard fired on record-only cells that carry an empty `"expect": {}` placeholder, because the guard tested for the KEY rather than for a non-empty form. That charged a record cell a failure event for declaring a claim it never made, which is how a record-only cell came to look like a reader that returned without evaluating. The guard now requires a non-empty form, and the record-only cells in god_fix_joey and bth_controls_joey stopped raising it. A cell with no marker and an empty form is still refused by pre-flight PF27, so emptying a claim cannot buy a silent pass. With the guard fixed, three of the four god_fix_joey cells went GREEN under their real claims, and the fourth needed my claim corrected: the face-down Set cell declares three 81s in P1 zones 0-2 by jplace, so `p1.field.0` is 81 by the fixture's own declaration, not 0.

Driver provenance, stated plainly because a driver md5 is how another lane proves which instrument produced a number. This branch edits duel_harness.gd (+17/-8) in two places only: the NOTHING-ASSERTED guard is no longer charged when every executed cell is record-only by its own marker (so an all-record file exits 0 instead of 1 with a red that has no finding), and the exit-reason line names judged cells (_sc_rejected) instead of the failures counter. Cell verdicts come from the same evaluation code in both drivers; what differs is the file-level guard charge and the exit wording. Measurements: the three ab2769 greens were taken on 086eba6e before the change; the other fourteen greens, the 2626 red and every record run in this review were taken on 12d8382c. 2746's saved log carries no harness trailer, but no driver edit landed between its run and this head, so its tree was 12d8382c. 
Population: 147 marked record-only cells = the 154 of the older tree minus 5 that are st_native by act kind and 6 that already carried an uncounted claim.

Counts: 19 claim verified GREEN, 1 claim measured RED as a product finding, 22 claim decided and not applied (no verdict yet), 39 record-only unreadable, 54 record-only name-states-no-outcome, 12 named unsure. Renames: 0.

The one product finding: 2626 Reactor Slime "Normal Summon -> 2 Slime Tokens". Claimed properly by id and zone (2626 in zone 0, Slime Token 1923 in zones 1 and 2), it measures field {0: "2626@500"} with zones 1 and 2 empty - the summon lands and no tokens appear. The cell stays in the corpus red on purpose as the evidence.

Two cells whose names promise an outcome and whose boards first refused them were read rather than guessed: 3046 is a ritual monster (menu normal=false, mask=0x0) so a normal action is refused and it stays in hand; 2882 does spawn its token, id 1920 in the next zone, and freezone reports a free-zone INDEX, not a count. Both now carry real claims and both run GREEN. Note for the build lane: 2882 spawns token id 1920, whose engine name is "Insect Monster Token", while the cell name says Poisonous Snake Token - a naming question, not a defect claim.

| # | file | cell | decision | claim or reason |
|---|------|------|----------|-----------------|
| 1 | ab2769.json | AB3 Abacus battle: 1411 kills 81, log LP | CLAIM (verified GREEN) | `{"p1.grave.has:81": true, "p0.field.0": 1411}` |
| 2 | ab2769.json | AB4 control Abacus battle: 1411 kills 81 without Abacus, log LP | CLAIM (verified GREEN) | `{"p1.grave.has:81": true, "p0.field.0": 1411}` |
| 3 | ab2769.json | AB5 Abacus battle the other way: 81 kills nothing (defender survives) | CLAIM (verified GREEN) | `{"p1.field.0": 1411}` |
| 4 | ab7.json | barrier | RECORD (name states no outcome) | the name is a card nickname (the cell drives 2561 into 2555), so it promises no outcome to assert |
| 5 | ab7.json | claych | RECORD (name states no outcome) | the name is a card nickname (the cell drives 2561 into 2555), so it promises no outcome to assert |
| 6 | ab7.json | barrier_def | RECORD (name states no outcome) | the name is a card nickname (the cell drives 2561 into 2555), so it promises no outcome to assert |
| 7 | bth_controls_joey.json | bth ctl local BTH vs opponent Normal Summon Axe Raider 77 (1700): window opens, answer yes | CLAIM (decided, not applied) | `{"p1.grave.has:77": true, "p1.field.0": 0}` |
| 8 | bth_controls_joey.json | bth ctl local BTH vs opponent Axe Raider 77: answer no, summon stays | CLAIM (decided, not applied) | `{"p1.field.0": 77, "p1.grave.count": 0}` |
| 9 | bth_controls_joey.json | bth ctl no trap: opponent summons Axe Raider, no prompt | CLAIM (decided, not applied) | `{"p1.field.0": 77}` |
| 10 | core_regression.json | cyberjar_flip | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 11 | core_regression.json | axe_feralimp | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 12 | core_regression.json | axe_elf | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 13 | core_regression.json | axe_redeyes | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 14 | core_regression.json | axe_gsos | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 15 | core_resp.json | core_resp target_perspective | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 16 | dh.json | rope | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 17 | dh.json | bubblecrash | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 18 | dh.json | revquiz | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 19 | dh.json | hugerev | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 20 | dna1.json | dna_ui | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 21 | dna_net.json | dna_net owner_first | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 22 | dna_net.json | dna_net other_first | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 23 | dna_net.json | dna_net owner_first_late_20 | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 24 | dna_net.json | dna_net owner_first_late_200 | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 25 | dna_net.json | dna_net same | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 26 | fgate_menu.json | core fusion gate menu hand | RECORD (unreadable) | the cell drives the fusion-gate menu; the only reader is the action mask p0.validated, and the name does not state which bits must be offered - freezing today mask would assert that current behaviour is correct, which nobody has established |
| 27 | fgate_menu.json | core fusion gate menu field mats | RECORD (unreadable) | the cell drives the fusion-gate menu; the only reader is the action mask p0.validated, and the name does not state which bits must be offered - freezing today mask would assert that current behaviour is correct, which nobody has established |
| 28 | flows.json | mf_nomon | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 29 | flows.json | mf_atk | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 30 | flows.json | mf_def | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 31 | flows.json | mf_multi | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 32 | flows.json | sangan_battle | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 33 | fuhma3096.json | F5 observation: 3096 set face-down destroyed | RECORD (name states no outcome) | the name is an abbreviation or a card nickname, not an outcome, so there is no claim to give it |
| 34 | god1.json | god ctl Obelisk 2500 3 tributes, local BTH | CLAIM (decided, not applied) | `{"p1.field.0": 2500}` |
| 35 | god1s.json | god ctl Obelisk 2500 3 tributes, local BTH | CLAIM (decided, not applied) | `{"p1.field.0": 2500}` |
| 36 | god_bth_core.json | core god Obelisk 3 tributes vs BTH | CLAIM (decided, not applied) | `{"p0.field.0": 2500}` |
| 37 | god_bth_core.json | core ctl Axe Raider vs BTH | CLAIM (decided, not applied) | `{"p0.field.0": 0}` |
| 38 | god_bth_joey.json | god ctl Obelisk 2500 3 tributes, local BTH | CLAIM (decided, not applied) | `{"p1.field.0": 2500}` |
| 39 | god_bth_joey.json | god ctl Slifer 2502 3 tributes | CLAIM (decided, not applied) | `{"p1.field.0": 2502}` |
| 40 | god_fix_joey.json | god Obelisk 2500 3 tributes vs BTH (set=0) | CLAIM (verified GREEN) | `{"p1.field.0": 2500}` |
| 41 | god_fix_joey.json | god Slifer 2502 3 tributes vs BTH (set=0) | CLAIM (verified GREEN) | `{"p1.field.0": 2502}` |
| 42 | god_fix_joey.json | god Ra 2501 3 tributes vs BTH (set=0) | CLAIM (verified GREEN) | `{"p1.field.0": 2501}` |
| 43 | god_fix_joey.json | god Obelisk 2500 face-down Set attempt (must not Set) | CLAIM (verified GREEN) | `{"p1.field.0": 0, "p1.hand.has:2500": true}` |
| 44 | god_menu_core.json | core CMENU Obelisk 2500 with 3 tributes: Normal yes, Set must be no | RECORD (unreadable) | the cell drives the Core summon menu; the harness has no reader for a menu mask (p0.validated reads the Fusion deck pile), so which options the menu offered cannot be read from the board |
| 45 | god_menu_core.json | core CMENU Axe Raider 2521? control lvl4 normal+set | RECORD (unreadable) | the cell drives the Core summon menu; the harness has no reader for a menu mask (p0.validated reads the Fusion deck pile), so which options the menu offered cannot be read from the board |
| 46 | god_ra_joey.json | god Ra 2501 3 tributes vs BTH (set=0) | CLAIM (decided, not applied) | `{"p1.field.0": 2501}` |
| 47 | god_set_joey.json | god Obelisk 2500 face-down Set attempt (must not Set) | CLAIM (decided, not applied) | `{"p1.field.0": 0, "p1.hand.has:2500": true}` |
| 48 | ha3.json | knospe_direct | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 49 | ha3.json | knospe_vs_mon | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 50 | ha3.json | bladedge_def | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 51 | ha3.json | phoenix_vs_bigger | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 52 | ha3.json | wildedge_two | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 53 | ha4.json | wildedge_all | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 54 | ha4.json | heroheart_twice | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 55 | jam.json | core two slime tokens tribute lvl6 | RECORD (unreadable) | the cell drives the Core summon menu and the outcome its name states is which options the menu offered; the harness has no reader for a menu mask, only for cards on the board |
| 56 | jam.json | core two sheep tokens tribute lvl6 | RECORD (unreadable) | the cell drives the Core summon menu and the outcome its name states is which options the menu offered; the harness has no reader for a menu mask, only for cards on the board |
| 57 | jam.json | core jam blocks normal summon | RECORD (unreadable) | the cell drives the Core summon menu and the outcome its name states is which options the menu offered; the harness has no reader for a menu mask, only for cards on the board |
| 58 | jam.json | core real monsters control | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 59 | jam.json | core tribute summon via tokens | CLAIM (decided, not applied) | `{"p0.field.0": 21, "p0.grave.count": 2}` |
| 60 | jam.json | joey slime tokens | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 61 | jam.json | joey sheep tokens | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 62 | jam.json | joey real monsters | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 63 | jb5.json | jsig | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 64 | jb7.json | counter | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 65 | jb7.json | reflector | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 66 | jb7.json | rope | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 67 | joey_flute4.json | joey flute activate opt3 | RECORD (unsure - named) | the drive activates the Flute and answers its prompt, but the fixture does not say which card id the answer picks, so "two dragons" or "no lord" cannot be turned into a board claim without inventing the ids |
| 68 | joey_flute6.json | joey flute two dragons | RECORD (unsure - named) | the drive activates the Flute and answers its prompt, but the fixture does not say which card id the answer picks, so "two dragons" or "no lord" cannot be turned into a board claim without inventing the ids |
| 69 | joey_flute6.json | joey flute one dragon | RECORD (unsure - named) | the drive activates the Flute and answers its prompt, but the fixture does not say which card id the answer picks, so "two dragons" or "no lord" cannot be turned into a board claim without inventing the ids |
| 70 | joey_flute6.json | joey flute no lord | RECORD (unsure - named) | the drive activates the Flute and answers its prompt, but the fixture does not say which card id the answer picks, so "two dragons" or "no lord" cannot be turned into a board claim without inventing the ids |
| 71 | joey_regression.json | alt_two_joey | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 72 | joey_regression.json | alt_two_hand_core | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 73 | joey_regression.json | AD3 standby Joey | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 74 | kb3039.json | KB1 Kelbek ATK destroyed by 576: attacker should return to hand | CLAIM (verified GREEN) | `{"p0.hand.has:576": true, "p1.grave.has:3039": true}` |
| 75 | kb3039.json | KB2 control Kelbek DEF survives 5: attacker returns (current behaviour) | CLAIM (verified GREEN) | `{"p0.hand.has:5": true, "p1.field.0": 3039}` |
| 76 | kb3039.json | KB3 deliberate control: plain monster destroyed, no bounce | CLAIM (verified GREEN) | `{"p1.grave.has:81": true, "p0.field.0": 1411, "p0.hand.has:1411": false}` |
| 77 | kitab_cells12.json | 2679 cell A: face-up WMC, 2 own Standby Phases -> activatable, 2000 damage, to GY | CLAIM (verified GREEN) | `{"p1.lp": 6000, "p0.grave.has:2679": true}` |
| 78 | kitab_cells12.json | 2679 cell B control: face-up WMC, 0 Standby Phases -> not activatable | CLAIM (verified GREEN) | `{"p1.lp": 8000}` |
| 79 | kitab_cells12.json | 2679 cell C control: face-up WMC, only opponent's Standby Phases (2) -> not activatable | CLAIM (verified GREEN) | `{"p1.lp": 8000}` |
| 80 | kitab_cells12.json | 2679 cell D: face-up WMC, 1 own Standby Phase -> 1000 damage | CLAIM (verified GREEN) | `{"p1.lp": 7000}` |
| 81 | kitab_joey_setmenu.json | joey set menu: Books vs original spell (face-down own 2907, opp up 2678) | RECORD (unreadable) | the cell drives the Joey set menu; the outcome its name states is which menu options were offered, and the only mask reader (p0.validated) belongs to the fusion gate, so a menu mask cannot be asserted |
| 82 | kitab_joey_setmenu_arm.json | joey set menu: Books vs original spell (face-down own 2907, opp up 2678) after turn-start arm | RECORD (unreadable) | the cell drives the Joey set menu after the turn-start arm; the outcome is which options were offered and no expect key reads a Joey menu mask |
| 83 | kitab_menu_core.json | menu_core | RECORD (unreadable) | the cell drives the Core summon menu; the outcome is which options the menu offered and no expect key reads a Core menu mask |
| 84 | kitab_menu_joey.json | menu_joey | RECORD (unreadable) | the cell drives the Joey summon menu; the outcome is which options the menu offered and no expect key reads a Joey menu mask |
| 85 | native2_joey.json | native card 81 2-tribute control (regression for 0011) | RECORD (unsure - named) | the name says 2-tribute control for a level-4 card and the drive only hands 81 to the summon handler; whether the cell means the summon is refused or that it lands normally is not readable from it |
| 86 | nm_limiter.json | NM1 name_matches('limiter removal') on Limiter Removal 1314 in hand (e UI) | RECORD (unreadable) | the drive calls name_matches on a card in hand; the outcome is a predicate result and no expect key reads a name-match result |
| 87 | nm_limiter.json | NM2 name_matches('limiter removal') on Limiter Removal 1314 in hand (a UI) | RECORD (unreadable) | the drive calls name_matches on a card in hand; the outcome is a predicate result and no expect key reads a name-match result |
| 88 | ojama_plain_joey_ctrl.json | CTRL original 81 attacks original 5 | CLAIM (decided, not applied) | `{"p1.grave.has:5": true, "p0.field.0": 81}` |
| 89 | silent_sw_joey.json | joey lv3 standby, lv5 in hand | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 90 | soul_crossing.json | 2649 lock (opp tributes) | RECORD (unreadable) | the drive reports probe results (lock / can_custom / auto_append) and the harness has no expect key that reads a probe result, so the lock the name states cannot be asserted from the board |
| 91 | soul_crossing.json | 2649 no lock (own tributes only) | RECORD (unreadable) | the drive reports probe results (lock / can_custom / auto_append) and the harness has no expect key that reads a probe result, so the lock the name states cannot be asserted from the board |
| 92 | soul_crossing.json | 2649 tribute summon fires Ra | RECORD (unreadable) | the drive reports probe results (lock / can_custom / auto_append) and the harness has no expect key that reads a probe result, so the lock the name states cannot be asserted from the board |
| 93 | soul_crossing.json | 2649 joey lock | RECORD (unreadable) | the drive reports probe results (lock / can_custom / auto_append) and the harness has no expect key that reads a probe result, so the lock the name states cannot be asserted from the board |
| 94 | spspec2506.json | SP1_special_hook_count | RECORD (unreadable) | the name counts special-summon hook calls; no expect key reads a hook count, only cards, piles, zones, LP, ATK and counters |
| 95 | spspec2506.json | SP2_control_normal_hook_count | RECORD (unreadable) | the name counts normal-summon hook calls; no expect key reads a hook count, only cards, piles, zones, LP, ATK and counters |
| 96 | ss_2648.json | core 2648 menu | RECORD (unreadable) | the cell drives the 2648 menu; the outcome is which options were offered and no expect key reads a menu mask |
| 97 | ss_3046_3071.json | core 3046 flame lord menu | RECORD (unreadable) | the cell drives the 3046 menu; the outcome is which options were offered and no expect key reads a menu mask |
| 98 | ss_3046_3071.json | core 3071 shinato menu | RECORD (unreadable) | the cell drives the 3071 menu; the outcome is which options were offered and no expect key reads a menu mask |
| 99 | ss_3046_3071.json | core 3046 normal action0 | CLAIM (verified GREEN) | `{"p0.hand.has:3046": true, "p0.field.0": 0}` |
| 100 | ss_3046_3071_joey.json | joey 3046 flame lord menu | RECORD (unreadable) | the cell drives the Joey 3046 menu; the outcome is which options were offered and no expect key reads a Joey menu mask |
| 101 | ss_3046_3071_joey.json | joey 3071 shinato menu | RECORD (unreadable) | the cell drives the Joey 3071 menu; the outcome is which options were offered and no expect key reads a Joey menu mask |
| 102 | ss_3046_3071_joey.json | joey 3046 normal k0 | CLAIM (decided, not applied) | `{"p0.field.0": 3046}` |
| 103 | ss_banish_cost.json | core bls menu own gy | RECORD (unreadable) | the cell drives the BLS menu with its own graveyard; the outcome is which options were offered and no expect key reads a menu mask |
| 104 | ss_bls_core.json | core bls L+D gy menu | RECORD (unreadable) | the cell drives the BLS menu with LIGHT and DARK in the graveyard; the outcome is which options were offered and no expect key reads a menu mask |
| 105 | ss_bls_core.json | core bls 2 mons menu | RECORD (unreadable) | the cell drives the BLS menu with two monsters; the outcome is which options were offered and no expect key reads a menu mask |
| 106 | ss_bls_core.json | core bls 2 mons normal act | RECORD (unsure - named) | the name says an action or a tribute attempt on a ritual monster while the board holds no monsters to tribute, so whether the cell means refused or resolved cannot be read from it |
| 107 | ss_bls_core.json | core bls L+D special act10 | CLAIM (decided, not applied) | `{"p0.field.0": 2515, "p0.banish.count": 2}` |
| 108 | ss_bls_joey.json | bls LIGHT+DARK in GY menu | RECORD (unreadable) | the cell drives the BLS menu with LIGHT and DARK in the graveyard on the Joey engine; the outcome is which options were offered and no expect key reads a menu mask |
| 109 | ss_bls_joey.json | bls LIGHT+DARK in GY special act k11 | CLAIM (decided, not applied) | `{"p0.field.0": 2515}` |
| 110 | ss_bls_joey.json | bls 2 monsters tribute attempt k0 | RECORD (unsure - named) | the name says an action or a tribute attempt on a ritual monster while the board holds no monsters to tribute, so whether the cell means refused or resolved cannot be read from it |
| 111 | ss_bls_joey.json | bls 2 monsters tribute attempt k1 | RECORD (unsure - named) | the name says an action or a tribute attempt on a ritual monster while the board holds no monsters to tribute, so whether the cell means refused or resolved cannot be read from it |
| 112 | ss_c16_e.json | 2882 Cobra Jar Flip Summon -> Poisonous Snake Token | CLAIM (verified GREEN) | `{"p0.field.0": 2882, "p0.field.1": 1920}` |
| 113 | ss_cards_c16.json | 2746 Troop Dragon destroyed by battle -> SS 2746 from deck | CLAIM (verified GREEN) | `{"p1.grave.has:2746": true, "p1.field.0": 2746}` |
| 114 | ss_cards_c16.json | 2746 control: no copy in deck -> nothing summoned | RECORD (unreadable) | claim decided ({"p1.grave.has:2746": true, "p1.field.0": 0}) and NOT yet applied: the fixture run timed out before this cell, so no verdict exists |
| 115 | ss_cards_c16.json | 3015 Ojama Trio -> 3 Tokens on the opponent field | RECORD (unreadable) | the claim is readable and the run shows it (opponent zones 0-2 hold token 1924) but the cell leaves a prompt open at scenario end (msg 204, two buttons), so it fails for a reason that is not the tokens: record-only until the drive answers that prompt |
| 116 | ss_cards_c16.json | 2626 Reactor Slime Normal Summon -> 2 Slime Tokens | CLAIM (measured RED - product finding) | `{"p0.field.0": 2626, "p0.field.1": 1923, "p0.field.2": 1923}` |
| 117 | ss_cards_c16.json | 2882 Cobra Jar Flip Summon -> Poisonous Snake Token | CLAIM (decided, not applied) | `{"p0.field.0": 2882, "p0.field.1": 1920}` |
| 118 | ss_cards_c16_joey.json | joey 2709 CPU tributes it for Fiend (Summoned Skull 21) -> SS from deck | CLAIM (decided, not applied) | `{"p1.grave.has:2709": true, "p1.field.0": 2709}` |
| 119 | ss_joey_native_destroy.json | joey native spell destroy on necross | RECORD (unreadable) | the drive is a native-destroy probe that names a cause code (335) and no board outcome, so what the cell means to prove is not readable from it |
| 120 | ss_menu_sweep_core_A.json | A_3tributes | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 121 | ss_menu_sweep_core_B.json | B_3tributes | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 122 | ss_menu_sweep_joey_A.json | A_3tributes | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 123 | ss_menu_sweep_joey_B.json | B_3tributes | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 124 | ss_mrs.json | MRS all st zones full: cannot set | CLAIM (decided, not applied) | `{"p0.hand.has:2606": true, "p0.field.5": 2521}` |
| 125 | ss_mrs.json | MRS real trap window during cpu battle | RECORD (unreadable) | the name claims a trap WINDOW during the CPU battle; the harness has no reader for a window or mask, only for a card being present or absent |
| 126 | ss_mrs.json | MRS battle 2400 bounce | CLAIM (decided, not applied) | `{"p0.hand.has:81": true}` |
| 127 | ss_mrs.json | MRS battle 3200 destroyed | CLAIM (decided, not applied) | `{"p0.grave.has:1411": true, "p1.field.5": 2606}` |
| 128 | ss_mrs.json | MRS set then native activation legality | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 129 | ss_mrs.json | MRS net replication | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 130 | ss_mrs_joey.json | MRS joey battle 2400 bounce | RECORD (unsure - named) | the board puts MRS and the attacker on the same side while the drive attacks from the other; which side is the attacker is not readable, so a bounce or destroy claim would be a guess |
| 131 | ss_mrs_joey.json | MRS joey battle 3200 destroyed | RECORD (unsure - named) | the board puts MRS and the attacker on the same side while the drive attacks from the other; which side is the attacker is not readable, so a bounce or destroy claim would be a guess |
| 132 | ss_mrs_joey.json | MRS joey all st zones full cannot set | CLAIM (decided, not applied) | `{"p0.hand.has:2606": true}` |
| 133 | ss_necross_native_destroy.json | native destroy on Necross (5 pieces) | CLAIM (verified GREEN) | `{"p0.field.0": 2573}` |
| 134 | ss_necross_native_destroy.json | native destroy on normal monster | CLAIM (verified GREEN) | `{"p0.field.1": 0, "p0.grave.has:81": true}` |
| 135 | ss_necross_standby.json | nec standby all 5 pieces turn 2 | RECORD (unreadable) | the cell ticks the standby phase for a Necross board; the name states the setup and the turn, not an outcome, and no reader says what the 5 pieces must do at that tick |
| 136 | ss_prims.json | SS primitives A (hand/grave/banish/deck/face-down) | RECORD (unreadable) | the name lists the summon primitives the cell exercises (hand, grave, banish, deck, face-down), not one outcome, so there is no single claim to give it |
| 137 | ss_prims.json | SS primitives B (extra deck, by_id, token, S/T, trap monster) | RECORD (unreadable) | the name lists the summon primitives the cell exercises (extra deck, by id, token, S/T, trap monster), not one outcome, so there is no single claim to give it |
| 138 | ss_prims_joey.json | SS primitives Joey | RECORD (unreadable) | the name lists the summon primitives the cell exercises on the Joey engine, not one outcome, so there is no single claim to give it |
| 139 | ss_ritual_menu.json | core ritual and ss-only menu | RECORD (unreadable) | the cell drives the ritual and special-summon-only menu; the outcome is which options were offered and no expect key reads a menu mask |
| 140 | ss_ritual_menu_joey.json | joey ritual and ss-only menu | RECORD (unreadable) | the cell drives the ritual and special-summon-only menu on the Joey engine; the outcome is which options were offered and no expect key reads a Joey menu mask |
| 141 | ss_st_events.json | Special Summon from S/T zone presents move+special (Millennium monster 2586 in ST zone 5) | RECORD (unreadable) | the name claims the summon presents a move and a special event; the event reader needs the engine event kind names and the fixture never recorded which kinds it means |
| 142 | swords_woman_joey.json | sw attacks stronger monster | RECORD (unsure - named) | the battle drive names no defender id in the board and the reflected damage depends on both ATK values, which the fixture does not state, so an LP claim would be invented arithmetic |
| 143 | swords_woman_joey.json | control no sw | RECORD (unsure - named) | the battle drive names no defender id in the board and the reflected damage depends on both ATK values, which the fixture does not state, so an LP claim would be invented arithmetic |
| 144 | tr6.json | rope | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 145 | tr7.json | signal | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 146 | tr7.json | counter | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
| 147 | tr7.json | reflector | RECORD (name states no outcome) | the name is a card nickname or a scenario label, not an outcome, so there is no claim to give it |
