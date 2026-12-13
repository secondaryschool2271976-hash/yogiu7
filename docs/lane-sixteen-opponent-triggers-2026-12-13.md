# The sixteen opponent-trigger cards: what is measured, what is not, and what a cell proves

Lane: "the Exodia pieces Trap that activates itself". Date: 2026-12-13.
Tree: github secondaryschool2271976-hash/yogiu7, base commit 42113bd, harness md5 ae6fe174 (19,838 lines), Godot 4.7-stable under xvfb, run with --data=<repo root>.
Status: NOTHING IN THIS LANE IS COMMITTED OR PUSHED. The cells and this document live in the working tree.

## 1. Scope and where the sixteen come from

A census over the card pool for the triggers "during your opponent's turn", "your opponent activates" and "when your opponent" found 22 cards. Six of them are gated on the opponent's TURN itself (2519, 2618, 2685, 2718, 2908, 2952) and cannot be measured until an opponent-End-Phase rig exists; that rig is parked. The other sixteen trigger on "your opponent activates / when your opponent does X", which a duel supplies mostly on the opponent's turn but not only there.

Of the sixteen, three were already listed WORKS in docs/coverage-census-2026-12-09.md: 2521 Bottomless Trap Hole, 2747 Drop Off, 2958 My Body as a Shield. Only 2958 was re-measured here. 2521 and 2747 were not re-measured in this lane.

Measured today with a must-fail twin in the same file: 3040, 3102, 2958, 2951, 2823, 2546, 2614.
Not measured, and section 6 says why for each: 2578, 2601, 3075, 3046 (no shape), 2683 (clause not implemented), 2638 and 2643 (condition depends on a card this clone cannot confirm exists).

## 2. Where the printed text comes from

Every quoted clause below is copied from the text the build itself ships, Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/translations/arabic-cards.json (the Arabic description for that card id). The English in brackets is a gloss for readers of this document, not printed text.

## 3. Status table

| card | trigger (gloss) | gate asserted | resolve keys asserted | twin | verdicts |
|---|---|---|---|---|---|
| 3040 Judgment of Anubis | opponent activates a Spell that would destroy S/T | yes | 4 | yes | claim GREEN asserted+5; twin CONTROL red, 4 failure events |
| 3102 Trap Jammer | opponent activates a Trap during the Battle Phase | yes | 1 | yes | claim GREEN asserted+2; twin CONTROL red, 1 failure event |
| 2958 My Body as a Shield | opponent activates a Spell/Trap or monster effect that would destroy a monster(s) | yes | 2 | yes | claim GREEN asserted+3; twin CONTROL red, 2 failure events |
| 2951 Adhesion Trap Hole | opponent Summons a monster(s) | yes | 1 | yes | claim GREEN asserted+2; twin CONTROL red, 1 failure event |
| 2823 Gravekeeper's Watcher | opponent activates a Spell/Trap or monster effect that would make them discard | yes | 2 | yes | claim GREEN asserted+3; twin CONTROL red, 2 failure events |
| 2546 Dark Paladin - Wave-Motion | opponent activates a Spell Card or effect | yes | 1 | yes (condition twin) | claim GREEN asserted+2; twin CONTROL red, 1 failure event |
| 2614 Millennium-Eyes Restrict | opponent activates a monster effect | yes | 3 | yes (condition twin) | claim GREEN asserted+4; twin CONTROL red, 2 failure events |
| 2578, 2601, 3075, 3046, 2683, 2638, 2643 | see section 6 | - | - | - | UNMEASURED, no cell asserts the clause |

Files: tests/duel_harness/negate_chain_entry_1.json (3102 and 2958, claim and twin in one file), tests/duel_harness/negate_3102_control.json (3040 claim and twin; it also holds the 3102 twin where it was first written, so run the 3102 pair from negate_chain_entry_1.json), tests/duel_harness/lane2_r7.json (2951 claim and two controls, one of them the older role-less cell described in section 5), tests/duel_harness/negate_2823_control.json (2823 claim and twin), tests/duel_harness/negate_2546_control.json (2546 claim and its condition twin), tests/duel_harness/negate_2614_control.json (2614 claim and its condition twin).

Run line:

    xvfb-run -a -s "-screen 0 1280x720x24" Godot_v4.7-stable_linux.x86_64 --path . res://tests/duel_harness/duel_harness.tscn -- --data=<repo root> --scenarios=res://tests/duel_harness/<file>.json [--only=<text>]

## 4. The seven measured cards

Each card is given in the same order: the claim and what it asserts, the twin and what it fails on, the verdict of each, then the printed clauses the cells do NOT cover.

### 3040 Judgment of Anubis (counter trap)

Printed: "عندما يفعّل خصمك بطاقة سحر ستدمر بطاقة(ـات) سحر/ فخ في الملعب: ألقِ بطاقة 1؛ ألغِ التفعيل، وإذا فعلت، فدمّرها، ثم يمكنك تدمير وحش 1 مكشوف يتحكم به خصمك، وإذا فعلت، فألحق بخصمك ضررًا مساويًا لهجوم الوحش المدمَّر في الملعب."
[When your opponent activates a Spell Card that would destroy a Spell/Trap Card(s) on the field: discard 1 card; negate the activation, and if you do, destroy it; then you can destroy 1 face-up monster your opponent controls, and if you do, inflict damage to your opponent equal to the ATK of that destroyed monster.]

Claim: "3040 Judgment of Anubis negates a real Spell chain link, discards a card, destroys the linked card, then optionally destroys an opponent monster and burns its ATK" (negate_3102_control.json). It asserts the card's own gate (expect_can true: a Spell chain link that would destroy S/T, with a card in hand) and four resolve keys: the discarded card reaches P0's GY, the linked Spell leaves P1 zone 5, the opponent's face-up monster is destroyed, and P1's LP drops by that monster's ATK. Measured after-state: 2521 in P0 grave, P1 zone 5 empty, the 3000-ATK monster gone, P1 8000 to 5000.

Twin: "CONTROL 3040 must fail ..." (same file). Same board, same chain link, 2521 Bottomless Trap Hole in the zone instead of the card under test, and the claim's four keys as its expect with expect_fail true.

Verdicts, kept apart: the claim is GREEN with 5 assertions (gate plus four resolve keys). The twin is CONTROL, goes RED as designed, with 4 failure events: no discard, the Spell stays, the monster stays, P1 stays at 8000.

Not covered: declining the optional destroy (the "no" answer to that dialog); the negated Spell being one that would destroy a monster rather than a S/T (the condition arrives as a hand-built ctx flag); the empty-hand case, where the gate must refuse; and the Trap's own post-activation placement, which this rig cannot measure (section 5).

### 3102 Trap Jammer (counter trap)

Printed: "عندما يفعل خصمك بطاقة فخ خلال مرحلة المعركة: ألغِ التفعيل، وإذا فعلت، دمّرها."
[When your opponent activates a Trap Card during the Battle Phase: negate the activation, and if you do, destroy it.]

Claim: "3102 Trap Jammer negates a REAL chain link ..." (negate_chain_entry_1.json). Asserts the gate (expect_can true: a Trap chain link in the Battle Phase, phase 3) and one resolve key: the monster the link names is gone from P1 zone 0.

Twin: "CONTROL 3102 must fail ..." (same file, directly after the claim). Same board, same chain link, 2521 in the zone instead of 3102, the claim's key as its expect.

Verdicts, kept apart: claim GREEN with 2 assertions. Twin CONTROL, goes RED as designed, 1 failure event: the monster is still there at 2000.

This is the best-shaped twin of the four: the only variable is the card under test, and it fails because the monster is still standing, not because the board is broken.

Not covered: nothing in the printed text is left over beyond the condition; but the chain link arrives as a hand-built ctx (section 5, limit 3), and no player response window is proven (limit 1).

### 2958 My Body as a Shield (quickplay spell)

Printed: "عندما يُفَعِّل خصمك بطاقة سحر/فخ أو تأثير وحش سيُدَمِّر وحش(وحوش) في الملعب: ادفع 1500 نقطة حياة؛ ألغِ التفعيل، وإذا فعلت، فدمّرها."
[When your opponent activates a Spell/Trap Card or monster effect that would destroy a monster(s) on the field: pay 1500 LP; negate the activation, and if you do, destroy it.]

Claim: "2958 My Body as a Shield negates a REAL chain link ..." (negate_chain_entry_1.json). Asserts the gate (expect_can true: a chain link that would destroy a monster, with 1500 LP payable), the 1500 LP payment, and the linked monster's destruction.

Twin: "CONTROL 2958 must fail ..." (same file, directly after the claim).

Verdicts, kept apart: claim GREEN with 3 assertions. Twin CONTROL, goes RED as designed, 2 failure events: LP stays 8000 and the monster stays at 2000.

Not covered: the "would destroy a monster(s)" condition is supplied by a ctx flag rather than by a real opponent card resolving; the refusal path at less than 1500 LP; a chain link that would destroy several monsters.

### 2951 Adhesion Trap Hole (normal trap)

Printed: "عندما يستدعي خصمك وحشاً(وحوشاً): خفّض نقاط هجوم ذلك الوحش الأصلية إلى النصف."
[When your opponent Summons a monster(s): halve that monster's original ATK.]

Claim: "2951 Adhesion Trap Hole: halves the ATK of the monster just Summoned" (lane2_r7.json). Asserts the gate (expect_can true on a Summon ctx) and the just-Summoned monster's ATK falling from 2400 to 1200.

Twin: "CONTROL 2951 must fail ..." (lane2_r7.json, directly after the claim). Same board, same Summon ctx, 2521 in the zone, the claim's key as its expect. 2521 cannot activate in this ctx (measured: can_activate false), so nothing resolves and the monster keeps 2400.

Verdicts, kept apart: claim GREEN with 2 assertions. Twin CONTROL, goes RED as designed, 1 failure event: ATK 2400, not 1200.

Not covered: "original ATK" against a monster whose ATK is already modified (the cell uses a plain 2400 monster); a Summon of several monsters at once; and whether the halving persists after the turn.

### 2823 Gravekeeper's Watcher (monster, hand effect)

Printed: "خلال دور أي من اللاعبين، عندما يفعل خصمك بطاقة سحر/فخ أو تأثير وحش يمَكِّنه من رمي بطاقة عند تنفيذه: يمكنك إرسال هذه البطاقة من يدك إلى المقبرة؛ ألغِ ذلك التفعيل، وإذا فعلت، فدّمّر تلك البطاقة."
[During either player's turn, when your opponent activates a Spell/Trap Card or monster effect that would make them discard a card(s): you can send this card from your hand to the GY; negate that activation, and if you do, destroy that card.]

Claim: "2823 Gravekeeper's Watcher negates a real chain link from the hand ..." (negate_2823_control.json). Asserts the gate (expect_can true: a chain_negate link owned by the opponent that would make them discard, activated from the hand) and two resolve keys: 2823 reaches P0's GY and the linked card leaves P1 zone 5.

Twin: "CONTROL 2823 must fail ..." (same file). Same board and link, 2521 in the hand instead of the card under test, the claim's keys as its expect.

Verdicts, kept apart: claim GREEN with 3 assertions. Twin CONTROL, goes RED as designed, 2 failure events: nothing reaches the GY and the linked card stays.

Not covered: the "would make them discard" condition arrives as a hand-built ctx flag (opp_discards); the case where the opponent's effect would not discard is not measured; and the printed "during either player's turn" is not a condition the cell varies.

### 2546 Dark Paladin - Wave-Motion (fusion monster)

Printed (3): "مرة كل دور، عندما يفعّل خصمك بطاقة سحر أو تأثيرها (تأثير سريع): يمكنك إلغاء ذلك التأثير، ثم يمكنك تدمير بطاقة 1 في الملعب."
[Once per turn, when your opponent activates a Spell Card or effect (Quick Effect): you can negate that effect, then you can destroy 1 card on the field.]

Claim: "2546 Dark Paladin - Wave-Motion negates a real Spell chain link ..." (negate_2546_control.json). Asserts the gate (expect_can true: an opponent-owned Spell chain link with this card's once-per-turn slot free) and one resolve key: the linked card leaves P1 zone 5.

Twin: "CONTROL 2546 must fail ..." (same file). Same board and the same card, with the link declared as a Trap instead of a Spell. It is a CONDITION twin, not an attribution twin: the card under test stays on the board and the only variable is the printed condition.

Verdicts, kept apart: claim GREEN with 2 assertions. Twin CONTROL, goes RED as designed, 1 failure event: the linked card stays, because the gate refuses a Trap.

Not covered: the "then you can destroy 1 card on the field" half. On this board the negate leaves no legal opponent target, so the optional destroy never opens and is not asserted. The once-per-turn slot is only shown free at the start, not shown consumed.

### 2614 Millennium-Eyes Restrict (fusion monster)

Printed: "مرة كل دور، عندما يفعّل خصمك تأثير وحش (تأثير سريع): يمكنك استهداف وحش تأثير 1 يتحكم به خصمك أو في مقبرته؛ جهّز ذلك الهدف لهذه البطاقة التي تتحكم بها. تكسب هذه البطاقة نقاط هجوم/دفاع تساوي نقاط هجوم/دفاع ذلك الوحش المجهّز."
[Once per turn, when your opponent activates a monster effect (Quick Effect): you can target 1 Effect Monster your opponent controls or in their GY; equip that target to this card, and this card gains ATK/DEF equal to that monster's.]

Claim: "2614 Millennium-Eyes Restrict equips an opponent's monster to itself and copies its ATK" (negate_2614_control.json). Asserts the gate (expect_can true: field monster, once-per-turn slot free, a free S/T zone, and an opponent monster or GY card) and three resolve keys: the opponent's 3000-ATK monster leaves P1 zone 0, it lands in P0's S/T zone 5 as the equip, and 2614's own ATK becomes 3000.

Twin: "CONTROL 2614 must fail ..." (same file). Same card, same board, with no opponent monster and an empty opponent GY. A CONDITION twin: the only variable is the printed condition, so the gate must refuse.

Verdicts, kept apart: claim GREEN with 4 assertions. Twin CONTROL, goes RED as designed, 2 failure events: nothing is equipped and no ATK is copied.

Not covered: the ATK/DEF copy of a monster taken from the opponent's GY rather than the field; the "monsters with that original name cannot attack and their effects are negated" half of the printed text, which the cell does not touch at all; and the Quick Effect timing, which is the rig limit in section 5 point 1.

## 5. Rig limits, stated as limits

1. The gate is measured, the response window is not. The harness's activate step evaluates CustomCardEffects.can_activate and only resolves when it returns true, so a cell with expect_can true does cover the card's own activation condition. It then calls resolve_chain_link directly. The engine's own response window is never entered, so no cell here proves that a player is offered the card at the right moment in a live duel. A card whose window never opens in play can still read GREEN here.
2. Placement is unmeasurable. The harness does not run the engine's activation bookkeeping for the activated card. After the resolve the Trap is still face-down in its zone (3040's after-state shows field 5 still "3040(fd)"). No cell asserts that a card leaves the field, and the absence of that claim is not evidence that it does.
3. The ctx is hand-built. A cell proves the card behaves on the ctx it is given; it does not prove that the engine builds that ctx from a real opponent's card.
4. A twin whose substitute card cannot activate proves less than it looks. In all five twins the substitute is 2521, which cannot activate in that ctx (measured: can_activate false). So each twin shows that the board alone produces nothing. It does not show that a different card tried to negate and failed. Where a card can be activated in the same ctx without producing the effect, that is the stronger twin and should be preferred.
5. A must-fail cell without role: control prints GREEN. That cell is expect_fail, so the harness takes its failed key back out of the failure count (duel_harness.gd:3709) and the verdict falls through to the default GREEN; with role: control the same run prints CONTROL (goes RED as designed). It also keeps 2951 itself on the board, so it cannot attribute the halving to the card. Count greens by the role field, the bucket and the !! lines, never by the verdict word alone.

## 6. The seven still unmeasured, and why each is unmeasured

These are three different sentences and they are kept apart on purpose. A card nobody has got to, a card that cannot be measured for want of an instrument, and a card that does not work are not the same finding.

### 6a. No shape in the corpus yet (2578, 2601, 3075, 3046)

- 2578 and 2601 cannot be measured with the activate-step shape at all. Their Continuous Spell effect is a trigger on the opponent's chain, and the code says so: custom_effects_monsters_1.gd:894-899 returns false for these two from the S/T zone with the comment that the effect is "a trigger on the opponent's chain (on_millennium_chain), not an ignition". A cell has to drive that hook, which is the same class of problem as the parked opponent-End-Phase rig, not a one-cell job.
- 3075 resolves by setting a pflag on the opponent (must_attack_zone_turn, custom_effects_traps.gd:1483-1485). No scenario-level key asserts a pflag: expect_flag_after exists only as a step key inside standby_probe and resolve_window. Its claim needs a multi-step battle sequence or a probe that reads pflags.
- 3046's Spell Counter is assertable only through the resolve_window step (expect_counters_after, duel_harness.gd:10243), not at scenario level.

None of these four is a card defect. They are cards the corpus cannot measure for want of a shape.

### 6b. The card does not work: 2683 Winged Kuriboh LV6

The printed second clause has NO implementation. The card's code is the Special Summon arm only: gate at custom_effects_monsters_1.gd:292-293, resolve at :660. The clause that has no arm is "when an opponent's monster declares an attack, or when your opponent activates a monster effect on the field: tribute this card; destroy that monster, and if you do, inflict damage equal to its original ATK". Grepping 2683 across duel/core and duel/ returns the SS arm and the id tables and nothing else; a case-insensitive search for "winged kuriboh" returns the LV9 and LV10 arms and this card's SS arm. Its sibling 2682 Winged Kuriboh LV10 has the analogous clause at :960 (opponent's Battle Phase tribute, destroy ATK-position monsters, burn), so the pattern exists in the codebase and LV6's arm is simply missing. Neither 2683 nor 2638/2643 appears in docs/custom-cards-unsupported.md or docs/custom-cards-audit.md. This is a card defect: a player would feel it as "this card does not do what it says".

### 6c. Cannot be verified from this clone: 2638 and 2643 (and 2582, 2618)

Both gates need a face-up card named Shining Sarcophagus: 2638 at custom_effects_monsters_1.gd:871 via _has_shining_sarc, 2643 at :872 via a ctx flag. _has_shining_sarc is _has_faceup_name(duel, p, "shining sarcophagus") at :3969-3970, and _has_faceup_name walks the zones calling CustomDuelOps.name_matches, which is a lowercased substring match.

What I could check: the extra rows in assets/cards/extra_cards.json, which CardDB loads (autoload/card_db.gd:56, indexed at :269). Of 901 rows, 11 mention Sarcophagus in their text, and exactly one card is NAMED with it: 3400 King's Sarcophagus. None is named Shining Sarcophagus.

What I could NOT check: the base card table. CardDB reads it from common/db/cards.json (autoload/card_db.gd:139, :251) and that file is not in this clone: common/ carries bin/ and duel/ only. So a card named Shining Sarcophagus could sit in the base table and this lane would never see it.

The row has been burned by this before: Hero Kid was declared absent on a scan and was in the pool all along, because the scan reimplemented the matcher instead of reading it. So this document claims NOTHING about the card's absence. It says only that the two sources above do not contain it. What would settle it, in order: a tree that has common/db/cards.json, or a probe that enumerates CardDB names from inside the engine. The harness has a scan_names key, but it lives inside _joey_net (duel_harness.gd:19293), not on a general probe path, and it only walks ids 1..3299, so it is not that probe today. Until one of those exists, 2638 and 2643 stay "unverified", not "dead" and not "unmeasurable".

## 7. What a cell must assert to be able to catch a break

- The resolve's effects, as pile and zone keys with exact card ids, not "the card was activated".
- expect_can true, so the card's own gate is a declared claim rather than an accident of the run.
- A twin in the same file, carrying the claim's expect with expect_fail true and role: control.
- Never a static expectation without allow_static_expect: a key that already held before the act is UNMEASURED, not a pass.
- Never a control that keeps the card under test on the board: it cannot attribute the effect to the card.
