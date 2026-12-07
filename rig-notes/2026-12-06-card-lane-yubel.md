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

## Ritual Spells: the reported defect, reproduced and counted (2026-12-07, base e393845, harness md5 69ff8afd32a0d0e1c20fea077b5e349f)

Worktree wt2 = e393845 + branch card-fix-yubel (Yubel touches no ritual code). Fixtures and logs in /downloads:
probe_ritual_missing.json + ritual_missing_named.log, probe_ritual_named.json + ritual_wrong_available_first.log,
probe_ritual_tribute.json + ritual_tribute_and_3053.log. All three fixtures are attached, not pushed.

### 1. Wrong monster (the defect he described): 4 of 4 extra-card ritual Spells
Shape: the monster the Spell's own text names is NOT in hand; one different legal ritual monster is. Correct = no summon.

| Spell | names | in hand instead | measured |
|---|---|---|---|
| 2904 White Dragon Ritual | 2966 | 3084 | summoned 3084 (2700) |
| 3018 Incandescent Ordeal | 3046 | 2966 | summoned 2966 (1900) |
| 3047 Shinato's Ark | 3071 | 3046 | summoned 3046 (2400) |
| 3083 Contract with the Dark Master | 3084 | 3071 | summoned 3071 (3300) |
| 669 Black Luster Ritual | 363 | 364 | NO summon (correct); 669 to grave, 364 stays in hand |

5 of 5 RED. 669's cell reads RED only because it asserted the Spell stays in hand; the no-wrong-monster half held.
Cause (read, not patched here): sync_ritual_table_core / _joey in extra_card_effects.gd scan the hand for ANY
ritual monster when the preferred id is missing, and the tail invents id 3129 when the list is empty.

### 2. Named monster present: 5 of 5 GREEN
Decoy ritual monster FIRST in hand, named monster behind it: 2904->2966, 3018->3046, 3047->3071, 3083->3084,
669->363 (3000 ATK). The decoy stayed in hand every time. The preference is right; only the fallback is wrong.

### 3. No tribute is paid: 5 of 5
Hand [spell, named, 2556 lv4, 2566 lv4] -> after: [2556, 2566, 2521, 2522] in all five (2904, 3018, 3047, 3083, 669).
Monster on field, Spell in grave, both tribute materials still in hand. 669 needs level 8+, had 8 levels available, paid 0.
5 of 5 RED, 2 failure events each.

### 4. 3053 Contract with the Abyss ("any DARK Ritual Monster") is measurably wrong, not merely untestable
A second DARK ritual monster exists: 364 Fiend's Mirror, base table (common/db/cards.json), kind=ritual, dark, lv6.
- hand [3053, 2966 LIGHT, 364 DARK], no 3084 -> NOTHING summoned, 3053 to grave, both monsters still in hand. RED.
- hand [3053, 364 first, 3084 second] -> summoned 3084, 364 stayed in hand, no prompt under auto-answer.
So the hardcoded single-id mapping refuses a legal DARK ritual monster and never offers the choice.

### Ownership
The ritual fix belongs to the ritual lane (it is patching the same function). This lane measured and handed over the
table, the two code locations, and the 3129 invented-id fallback; it did not patch. Standing check: re-run these cells
against that lane's patch, from a lane that did not write it.

## Re-run of the same ritual cells on build-100 b6ae2a2e (2026-12-07)

Fresh worktree at b6ae2a2e, harness md5 2fa5003418c48bd485ffd5a53c43c38e, 11970 lines. Same fixture JSON,
no edits. Logs /downloads/ritual_b100_rerun.log (17 cells) and /downloads/ritual_b100_tribute82.log.

- Wrong monster: 5 of 5 RED, identical ids to e393845 (2904->3084, 3018->2966, 3047->3046, 3083->3071, 669->no summon).
- Named monster present: 5 of 5 GREEN, identical.
- 3053 DARK-only: RED, nothing summoned with 364 Fiend's Mirror in hand. two-DARK: 3084 taken.
- Tribute: 5 of 5 RED, unchanged. Hand after every cell is [2556, 2566, 2521, 2522] with the monster on the field
  and the Spell in the grave, so the 2556+2566 material never leaves the hand.

Replicated the ritual lane's own 669 cell on this build with their material [669, 363, 82, 82] (82 = Castle of Dark
Illusions, dark lv4): before [669,363,82,82,2521,2522], after [82,82,2521,2522], field 363@3000, GY [669]. 2904 with
[2904,2966,82,82]: after [82,82,2521,2522], field 2966@1900. So on b6ae2a2e their material also pays nothing here.
Their reported end state (hand [465,301], GY [82,82,669]) cannot be reached from a hand of [669,363,82,82] - 465 Skull
Red Bird and 301 Sword of Dark Destruction are neither in that hand nor the declared deck top - so their board differed
from mine in a way the summary does not show. Open item: get their exact fixture cell JSON before anyone calls the
free-summon result a base difference.

## Independent check of the ritual lane's patch, build-100 tip 605eff2e (2026-12-07)

Fresh worktree /tmp/wt6 at 605eff2e, harness md5 2fa5003418c48bd485ffd5a53c43c38e. Same 10 cells, no edits.
Log /downloads/ritual_605eff2e_rerun.log, fixture /downloads/probe_ritual_605.json.

- Named-present 5 of 5 GREEN, unchanged: 2904->2966, 3018->3046, 3047->3071, 3083->3084, 3053->3084, decoy stays in hand.
- Missing-named 5 of 5: the FIELD IS EMPTY in every one. 3084, 2966, 3046, 3071 and 364 all stay in hand. The
  substitution hole is closed; the 4-of-4 wrong-monster result no longer reproduces on 605eff2e.
- Those five still print RED, and the red is now only this: the Spell is consumed into the graveyard with nothing
  summoned (my cells assert the Spell stays in hand). Residual behaviour, not the reported defect. Needs its own cell
  and its own ruling before anyone calls it fixed or broken.
- Withdrawn from this lane's earlier report: "no tribute is paid" as a separate product defect. It is the answer-gate
  hole - these cells answer the type-9 dialog (auto_answer -1 / dlg_ans 1) instead of clicking the tribute cards, and
  answering the dialog resolves the ritual with zero tributes. Fix item 2, not a ritual-lane item.

## Player-path refusal check (2026-12-07, build-100 tip 605eff2e)

Two cells, generic act kind "activate" (the player route) instead of st_native hand_activate, named monster absent:
- 2904 with [2904, 3084, 2556, 2566], 2966 absent: act REFUSED (can_activate=false), Spell stays in hand, GY empty, field empty. GREEN.
- 669 with [669, 364, 2556, 2566], 363 absent: same refusal, same GREEN.
So the grave entry seen in the hand_activate cells was the harness forcing an activation the game's own gate refuses.
The spell-to-grave item is CLOSED: not a defect. Log /downloads/ritual_playerpath.log, fixture probe_ritual_playerpath.json.

## HERO_IDS membership fix (2026-12-07, base 605eff2e, harness md5 2fa5003418c48bd485ffd5a53c43c38e)

Branch card-fix-hero-ids at 519e2bcb, patch /downloads/hero-ids-fix-605eff2e.patch.

Census: 77 Elemental HERO monsters in the shipped card data, 46 in HERO_IDS, 31 missing. All 31 are genuine
misses, checked per card record: 6 main-deck effect monsters (3187, 3201, 3206, 3212, 3214, 3227) and 25 Fusions
(3182, 3183, 3184, 3188, 3200, 3202-3205, 3210-3211, 3213, 3215-3216, 3220-3226, 3228, 3235, 3250, 3251).
The Fusions are misses because HERO_IDS already carried 23 Fusions; the list never excluded them. 77 in both
HERO_IDS and ELEMENTAL_HERO_IDS now.

2646 Skyscraper 2 - Hero City and 3108 A Hero Emerges were NOT deleted. They stay for the plain "hero" lookup,
which the list comment says is why they are there. The defect was one list answering two lookups: name_matches
("elemental hero") now requires is_monster, so an Elemental HERO effect cannot be offered a Spell or Trap.

Cells probe_hero_ids.json, all RED before / GREEN after:
- HI-A 3315 destroyed by battle, 2646 in GY: before, a list window opened offering the Spell; after, it stays in GY.
- HI-C same with 3108 (Trap): before offered, after stays.
- HI-B same with 3187 Shadow Mist: before, never offered; after, offered and added to hand.
Regression traps_hero_ids.json HI1/HI2/HI3 3 of 3 GREEN, 0 failure events.

Cell gotcha for the next lane: on an ai_battle cell the effect's list window needs "list_picks", and declaring
"answers" for a yes/no the effect never asks makes the cell RED on an unused-answer pump gap, not on the claim.

## Elemental HERO effect monsters: what responds to Normal Summon (2026-12-07, base 605eff2e)

Census of the 77 Elemental HERO monsters: 5 normal (2555, 2557, 2558, 2561, 2566), 24 effect, 48 Fusion.
A `match cid:` arm scan gives 24 of 77 with an arm of their own, but that measures the wiring style, not the card:
3273 Solid Soldier works with no arm (traps_hero_ids.json HI2, green). Do not quote the arm count as "does something".

Measured, probe_eh_stock.json, 24 cells, card on the field + second HERO at zone 1 + HEROs in hand + Stratos in GY
+ Shadow Mist on deck top, Normal-Summon trigger driven, control assert = the card is still in zone 0:
- 4 of 24 asked a question: 3158 Ocean, 3159 Stratos, 3271 Liquid Soldier, 3273 Solid Soldier.
- 20 asked nothing and changed nothing. Most have no Normal-Summon trigger in their own text (battle damage,
  hand effect, attack declaration, piercing, immunity), so this is NOT a fires/does-nothing count.
- probe_eh_summon.json is the same 24 with an empty board and empty hand: 2 asked (3158, 3159), 0 changed.

Open candidate, not yet measured: 3174 Blazeman says "If this card is Normal or Special Summoned: You can add 1
'Polymerization' from your Deck to your hand" and asked nothing. The probe deck had no Polymerization, so it is
either missing or had no legal target. Give it a Polymerization and re-drive before calling it anything.
Next: one cell per card on its own trigger, then the 48 Fusions through the fusion path.

## 3174 Blazeman: on-summon search does not fire (2026-12-07, base 605eff2e)

Cell EH-3174B, probe_3174_blazeman.json: 3174 on the field, Normal-Summon trigger driven, Polymerization on top of
the deck. RED both ways - with 1034 and with 1003 the deck still holds the card, the hand is unchanged, and no prompt
is asked. Control EH-CTRL in the same run: 3273 Solid Soldier fires on the same probe shape and Stratos 3159 reaches
the field (field {0: 3273@1300, 1: 3159@1800}), GREEN. So the instrument works and the card does nothing.

Text: "If this card is Normal or Special Summoned: You can add 1 'Polymerization' from your Deck to your hand."
Status: measured defect, not fixed. Fix belongs with the HERO effect work, not this lane's HERO_IDS patch.

## CORRECTION: Blazeman is NOT dead; the cell was (2026-12-07)

The section above calling 3174 Blazeman a measured defect is WRONG and superseded by this one.

The cell log said "PROMPT LEFT OPEN at scenario end" and I read an unanswered optional prompt as silence. Blazeman has
a handler at custom_effects_monsters_2.gd:891, it fires on Normal Summon, and it asks "add Polymerization?". The cell
declared no answer, the prompt stayed open, nothing was added, and the expect failed. A diagnostic cell with 1003
buried second in the deck prints the same PROMPT LEFT OPEN. Effect fires; the cell did not answer it.

Standing lesson for every lane on this harness: an unanswered prompt and a dead effect both show as RED with an
unchanged board. The PROMPT LEFT OPEN line is the only thing that separates them. Check it before calling a card
dead. Every "quiet" cell in the 20-of-24 Elemental HERO probe has to be re-read against that line.

What survives as a real finding: the Blazeman handler searches id 1003 only, hardcoded. 1003 and 1034 are both
"Polymerization" in the card data and the code treats them as a pair elsewhere (Wroughtweiler's filter accepts
either). With only 1034 in the deck Blazeman asked nothing - the cell declared an answer and the harness reported it
unused. Fix: search both ids. Not patched yet.

## Blazeman 3174: both Polymerization ids (2026-12-07, fixed, green)

Fix: the on-summon search now takes 1003 or 1034, the same pair Wroughtweiler's Polymerization filter accepts.
custom_effects_monsters_2.gd, in on_summon_or_flip.

Red-before: with 1034 in the deck the card asked nothing and the cell's declared answer went unused (EH-3174A).
Green-after, probe_3174_fixed.json, 3 of 3 GREEN:
- EH-3174E 1034 in the deck -> 1034 reaches the hand (deck loses it).
- EH-3174F 1003 in the deck -> 1003 reaches the hand.
- EH-CTRL2 3273 Solid Soldier, same probe shape -> Stratos 3159 still lands in zone 1. Control green.

## Elemental HERO effect census: what one summon-shaped cell can measure

Base: 605eff2e (build-100 tree), harness X11, engine md5 e7c4a51257d1382cf6342e4c1aae3e8d.
Fixtures committed on card-fix-hero-ids at 7817f852, attached as a patch, not pushed to this branch.

### The 24-cell reread does not answer "does the card do something"

probe_eh_reread.json, 24 effect monsters, one stocked board, answers [1] and list_picks [0].
Run: executed=24, asserted=23, 1 GREEN (3271), 23 RED, failed=47 guards=45.

Classified by board delta and PROMPT LEFT OPEN, only three changed the board:
- 3158 Ocean: GY [3159] -> hand gets 3159, GY emptied.
- 3159 Stratos: deck 40 -> 39, hand gets 3159. The deck held a copy of the field card (see below), so the added
  card is the field card's copy; the add branch itself fired.
- 3271 Liquid Soldier: field zone 2 gets 3159@1800 out of the GY.
Every other cell left the board byte-identical and printed PUMP GAP "1 of 1 declared answers were never used"
plus "declared list_picks were never used (no list window opened)". No prompt opened, so the effect never reached
a decision point: the fixture's deck is 40 filler Traps plus one deck_top 3187 and its board is fixed, so a search
for Polymerization finds none. 3174 Blazeman is the proof: GREEN when 1003 or 1034 is on top of the deck, inert
here where the deck holds neither. This cell cannot be read as "2 of 24 work".

### The trigger each card's own text names

- Normal Summon trigger: 2556 (draw 2, needs an empty hand and board), 2562 (gemini re-summon), 3159, 3174,
  3271, 3273. Six of the 24.
- Standby Phase: 3154 (add Polymerization), 3158 (return a HERO).
- End Phase: 3153 (burn).
- Battle or damage: 3149 (piercing), 3157, 3269, 3270, 3201, 3272.
- Continuous, no activation: 2570 (unaffected by Traps), 3152 (ATK gain).
- Hand, GY or other event: 3166 (discard from hand), 3175 (GY no-Tribute Summon), 3187 (Special Summon or sent to
  GY), 3206 (cannot be Normal Summoned), 3212 (opponent declares an attack), 3214 (ignition, reveal a Fusion),
  3227 (quick effect, discard).
A summon-shaped cell can only ever measure the first six. The other 18 need their own trigger route.

### Normal Summon class, measured

- NS-3174 GREEN: field 3174, 1003 on top of the deck -> hand gets 1003, deck 36 -> 35.
- NS-3273 GREEN: field 3273, 2556 in hand -> 2556 Special Summoned from the hand into zone 1.
- NS-3271 GREEN (second run, list row 0 declared): GY 2556 -> field zone 1, the GY list window opened and the
  declared row was used. The first run was RED only because no list_picks was declared; the card fired in it too.
- NS-2556 GREEN (second run): hand cleared, 2555 on top of the deck -> hand [2555, 2521], the two drawn cards.
- 3159: covered by the seed_deck40 pair below.
- 2562 Neos Alius: untested. It is a gemini, so it needs a second Normal Summon, not this cell shape.
So 5 of the 6 Normal Summon cards fire and ask. Nothing in this class is inert.

### Standby route works

CLASS-STANDBY 3154 Woodsman GREEN: field 3154, phase 1, 1003 on top of the deck -> hand gets 1003. The phase key
drives the Standby handler, so the rest of that class can be measured card by card.
End Phase, battle-damage and hand-or-GY routes: not measured. The harness has ends, bat and hand_act keys, but no
cell of mine has used them yet, so the route is unproven for those three classes.

### The deck holds a copy of the field card (fixture artifact, not a game bug)

The harness builds a player's deck as filler + declared hand + declared field cards + deck_top (duel_harness.gd
mkdeck). So a deck search by a card that is itself on the field finds its own copy, and choose_pile_card
(custom_duel_ops.gd:5190) scores by ATK, so the copy wins over a weaker declared top card. Stratos 3159 (1800)
beats Avian 2555 (1000) and Bubbleman 2556 (800), which is why both 2555 and 2556 on top handed back 3159.
seed_deck40 keeps field cards out of the deck. probe_ro_deckpath.json, 3 of 3 GREEN on both drivers:
- RO-E1: 2555 on top -> hand 2555, field {0: 3159@1800}.
- RO-E2: 2556 on top -> hand 2556, field {0: 3159@1800}.
- RO-E3: 2555 and a second 3159 declared in the deck -> hand 3159, not 2555 (the scored pick), field unchanged.
Rule from here: every deck-search cell uses seed_deck40, and an existing filler-path cell that reads red gets
re-run with seed_deck40 before anyone calls the card broken.

### Record-only driver, 38c6c795

- RO-B (Blazeman 3174, no answers declared in either slot) prints PROMPT LEFT OPEN, no CHOICE line, no PUMP GAP
  and no DLG GUARD line. Its prompt is the ask_optional yes/no, which is not the custom-prompt path the guard sits
  on, so there was no charge to lose. X11, not headless.
- The auditor's guard_undeclared_prompt.json (md5 408276095817de54c18a68b0008389c2) on 38c6c795 prints, in order:
  PUMP GAP "custom prompt ... answered 0 by default", LIVE_CHOICE dialog 0, DLG GUARD "answered 0 with NO declared
  answer for it (fallback)", then UNDECLARED GUARD, and the cell is RED with its three expects passing.
  Trailer dlg_fallback_cells=1 dlg_fallbacks=1. The guard still charges.

### Correction: the Standby route is NOT proven, and my first cell could not have proven it

The paragraph above says the phase key drives the Standby handler. It does not. Control run, same cell twice, only the phase differs
(probe_eh_phase_ctl.json, 2 of 2 GREEN):
- phase 1: before deck 36 decktop 1003, after hand gains 1003.
- phase 2 (Main Phase): identical, hand gains 1003.
So the add was never phase-gated in that cell. The reason is in the harness: the summon_trigger act runs a Standby tick itself
(duel_harness.gd:6141 calls CustomEffectsMonsters1.on_standby_tick inside that branch), so any summon_trigger cell fires 3154's
Standby effect whatever phase the cell declares. The earlier cell proved the handler runs, not that the Standby phase drives it.

The dedicated route does not fire it either. act kind standby (kind standby, p 0, turn_p 0, answers [0]) with 3154 on the
board and 1003 on top of the deck: no board delta, PUMP GAP "1 of 1 declared answers were never used", expect hand.has:1003 false.
Same with answers [1]. Its control (2557 on the board instead of 3154) is unchanged as it should be, so the pair says nothing about
the route beyond "the cell did not reach the handler". probe_eh_class_ep.json.

End Phase, same shape: act kind m2_phase with which=ep, 3153 Lady Heat plus a second HERO on the board, answers [0] and then [1].
M2PHASE state shows lp 8000 and the same board, declared answer unused, expect p1.lp:7600 false. 3153 does have a handler in
on_end_phase (custom_effects_monsters_2.gd:2083, gated on pl == turn_p), and the act does call on_end_phase (duel_harness.gd:5457),
so the gap is in what my cell hands that function, not in a missing card handler. Control with no Lady Heat: unchanged, as expected.

Status of the class routes, end of night:
- Normal Summon: proven, five of six cards fire and ask.
- Standby, End Phase, battle damage, hand-or-GY: NOT proven. Each needs its own driver work before it can measure a card.
- Battle damage and hand-or-GY: no cell of mine has driven bat or core_hand_action at all.
The Fusions pass has not started.

### Second correction: the 6141 attribution is wrong, and the standby route is m2_phase

The correction above says the summon_trigger act runs a Standby tick at duel_harness.gd:6141. That is wrong: 6141 sits inside the
standby act branch, not the summon branch. Line numbers in this tree: 5456 is the m2_phase branch (it calls Monsters2's
on_standby_tick, or Monsters2's on_end_phase when which is ep) and 6141 is the standby act branch (it calls Monsters1's
on_standby_tick). The auditor's read of the file puts the same two call sites at 5723 and 6408 in the tree they read.

That also explains the dedicated standby cell with no mystery: the standby act calls Monsters1's tick, and 3154's handler lives in
Monsters2's on_standby_tick (custom_effects_monsters_2.gd:2002), so that act can never reach it. The route that does call it is
m2_phase with which other than ep. Tomorrow's standby cell uses m2_phase, not the standby act.

Still open, and deliberately not attributed: why the summon_trigger cell added Polymerization in both phase 1 and phase 2. The
summon_trigger branch runs on_summon_or_flip and the choice pump, so the cause is not a Standby tick in that branch. Recorded as an
open question, not as a finding.

End phase: the turn-player fix goes into the driver tonight, so the end-phase class should unblock by morning.

### End Phase class PROVEN on the fixed driver

Driver: record-only-harness tip d9391ad6, md5 211189c221fe1199c4395b90b06c346b, 12,216 lines. X11.
Fixture probe_ep_3153.json, act kind st_native with one step op end_phase and tp declared.

- EP-3153 GREEN: board p0 zone 0 Lady Heat 3153 and zone 1 2557, both face-up. The step prints
  "END_PHASE step: turn_player raw engine 0 -> 0 (byte 0x4 -> 0x4, phase bits kept)", the hooks run, and P1 lp goes
  8000 -> 7600, which is 200 for each of the two face-up Elemental HEROes. The step's own expect and the cell expect
  both pass.
- EP-3153 CONTROL GREEN: same step, same tp, no Lady Heat (2557 only). P1 lp stays 8000. The control can fail and does
  not: the burn is the card's, not the step's.

So the End Phase class route works once the turn player is declared, and 3153 Lady Heat is the first card measured
outside the Normal Summon class. Its answer is not optional, so no declared answer was needed.

Still open for the morning: the auditor's undeclared end-phase cell, which must show the gate still false and still
charged. Standby via m2_phase with which other than ep. Battle damage and hand-or-GY routes. The Fusions.

### Standby route reaches the handler (measured, not yet green)

Last run of the night, on d9391ad6: act kind m2_phase with which=sp, 3154 Woodsman on p0 zone 0, 1003 on top of the
deck, answers [0]. The route DOES reach Woodsman: the log prints "dialog #2 opened with no declared answer; answered 0
by default" and then the DLG GUARD line, and the cell is RED only because the question was answered 0 (declined) - the
hand never got 1003. Its control (2557 instead of 3154) opens nothing. So m2_phase with which other than ep is the right
route for the Standby class; what is missing is the declaration the dialog reads, not the route.

Fixture probe_sp_3154.json, log /tmp/sp3154.log on the box, not committed.

Also, from the auditor: the end_phase branch passes the step's `p` as turn_p to all four on_end_phase calls, and `tp`
only sets the engine byte. So a cell whose board must be the turn player declares p as well as tp. That is why the
earlier p0 cells gated false with tp absent, and it is the shape every phase cell from here uses.

### Driver guard from d9391ad6 onward

A run refuses to start if any other Godot process is alive: "HARNESS REFUSED: N other Godot process(es) alive before the run.
Nothing ran, no number produced." No cells and no CENSUS line, so it reads like a crash. Always pkill -f duel_harness.tscn before a
cell, and never record a refusal as a cell or as a red. The CENSUS line also carries a new prompt_open field on this driver, so a
count taken here is not directly comparable with one taken on f4e39128.

### The auditor's four end-phase cells, measured

Driver record-only-harness d9391ad6, md5 211189c2, engine md5 e7c4a512, X11, pkill before the run, no refusal.
CENSUS executed=4 judged_passed=3 judged_rejected=0 prompt_open=1. Fixture probe_ep_no_tp.json.

What each cell actually puts on the board, checked before reading the verdict:
1. NO tp: 3153 on P1 zone 0, P0 empty. Step op end_phase with p 0 and no tp. Prints "END_PHASE step WITHOUT tp: turn player
   left at raw engine 0", the gate reads false for the P1 card, and both LPs stay at 8000. GREEN, 3 asserts.
2. NO tp CONTROL: 3153 on P0 zone 0, which is the player the step names. Same WITHOUT tp line, the gate fires and P1 lp goes
   to 7800. GREEN. So without tp the gate still fires when the board belongs to the step's player: the fix changed nothing here.
3. WITH tp: 3153 on P1 zone 0, step p 0, tp 1. Prints "END_PHASE step: turn_player raw engine 0 -> 1 (byte 0x4 -> 0x5,
   phase bits kept)". The byte moves, the hook still receives turn_p = the step's p, so the P1 card's gate stays false and both
   LPs stay at 8000. GREEN. This is the cell that shows tp and p are different things.
4. Prompt cell: the card on the board is 3074, not Lady Heat, on P0 zone 0, nothing declared. It prints PROMPT LEFT OPEN at
   scenario end and is counted open_prompt_charged=1 in the trailer; there is no live pump on this path, so the charge half
   cannot be produced here. Recorded as PROMPT LEFT OPEN, NOT A DEAD CARD, not as a red.

None of the four read differently from what the auditor predicted, and all four are first-time measurements on this driver.

### The four end-phase cells, as a measured statement (not three greens)

Driver d9391ad6, md5 211189c2. The pair is what carries the result: without tp the gate still fires when the board belongs to
the step's player (cell 2, P1 lp 7800), so the driver fix changed nothing for that case, and cell 3 is the only one that shows
the byte moving (0x4 -> 0x5) while the hook's turn_p stays the step's p, so the card on the other player still does not burn.
Cell 1 is the same fact from the other side: card on the other player, no tp, nothing moves.

Cell 4 was not clean the first time and that was a declaration error, not a card result. With allow_open_prompt and
expect_guards 1 on the same cell it is GREEN: 3074 Little-Winguard on p0 zone 0, the end-phase prompt stays open, both LPs 8000,
3 asserts. The card is Little-Winguard and the cell name now says so.

### Standby class PROVEN on d9391ad6

Route: act kind m2_phase with which=sp (any value other than ep), which calls Monsters2's on_standby_tick - the module 3154's
handler is in. The standby act cannot reach it because that act calls Monsters1's tick.

- SP-3154 GREEN, probe_sp_proof.json: 3154 on p0 zone 0, 1003 on top of the deck, answers [1,1]. The expects name both ends -
  hand HAS 1003 and deck does NOT - so a stale board print cannot satisfy them. That matters here: the M2PHASE state line prints
  BEFORE the pump answers, so it still shows the old hand; the add lands when the dialog is answered.
- SP-3154 answers [1,0] also GREEN (probe_sp_pair.json): the second dialog is not the add's gate.
- Clean control GREEN, probe_sp_ctl3.json: 2557 on the board instead of Woodsman, nothing declared, no prompt opens, 1003 stays
  in the deck and never reaches the hand.

Why the first standby attempts read RED: the pump consumes the answers array in order, one entry per dialog the effect opens.
One entry was used by the activation dialog and the second dialog was then charged as a fallback (DLG GUARD, answered 0), so the
card declined. A cell on this route declares one answer per dialog, not one answer.

### Battle class PROVEN (3149 Bladedge) and Hand class PROVEN (3166 Captain Gold)

Driver d9391ad6, md5 211189c2, X11. Both runs 2 of 2 GREEN.

Battle, probe_bat_3149.json, act kind st_native with steps next_turn (n 2, phase 2) then attack (p 0, z 0, dz 0):
- BAT-3149: 3149 Bladedge 2600 ATK attacks 2557 Burstinatrix (1200/800) in defense. "attack result lp0=8000 lp1=6200",
  p0 field zone 0 still 3149, p1 field zone 0 empty. 1800 piercing is exactly 2600 - 800.
- BAT CONTROL: 2555 Avian 1000 ATK attacks the same defender. Defender destroyed, "lp1=8000", Avian survives. No piercing,
  so the damage in the first cell is the card's.
The declaration that matters: the attack step needs bp_ans 0 for the to-Battle-Phase dialog. Without it the board was already
right and the cell still read RED, charged on that dialog - the same declaration trap as the standby route.

Hand, probe_hand_3166.json, act kind st_native with one step hand_activate card 3166:
- HAND-3166: hand [3166] plus fillers, 2645 Skyscraper on top of the deck. After: hand loses 3166 and gains 2645, GY gains
  3166, deck 36 -> 35. The discard and the search both landed.
- HAND CONTROL: 2557 in the hand instead. It has no hand ignition, the step runs with mask 0x11, and nothing moves: 2557 stays
  in the hand and 2645 stays in the deck.

Class routes now proven: Normal Summon, End Phase, Standby, Battle, Hand. GY effects (3175 Necroshade and the like) are a
separate route and are still unproven.

## Fusion pass (driver d9391ad6, md5 211189c2)

Census first, on the stored text (`descriptions.eng`) of every `monster_kind == fusion` card in the Elemental HERO set:
48 Fusions, not 47. The 48th is 3183 Wake Up Your Elemental HERO, whose English name does not start with
"Elemental HERO", so a name-prefix census reads 47 and misses it. The 77 total (48 Fusion + 24 Effect + 5 Normal)
is the same set either way.

Effect text, with the material line and the summon condition stripped:
- **1 inert**: 3146 Mudballman. Stored text is materials plus "Must be Fusion Summoned and cannot be Special
  Summoned by other ways." and nothing else. That is the real card, not a data gap.
- **47 with effect text.** Each one names its own trigger; there is no single route that measures them.

Measured this run, two cells, both green:

| cell | board | result | clause |
|---|---|---|---|
| 2559 Flame Wingman 2100 attacks 2557 Burstinatrix 1200 in attack position | lp1 8000 -> 5900 | 900 battle + 1200 burn | on battle destroy, burn = destroyed monster's ATK |
| 3146 Mudballman 1900 CONTROL, same defender | lp1 8000 -> 7300 | 700 battle, no burn | inert: damage is battle damage only |

The two cells together are what makes the inert reading worth something: same board, same defender, same attack
step, and the only difference in the life-point total is the card's own effect. 3146 is not "untested"; it is
measured and does nothing beyond battle damage, which is what its text says it should do.

**Untested and labelled so**: the other 46 Fusions with effect text. Each needs a cell on its own trigger
(on-Fusion-Summon, on-Special-Summon, continuous ATK, battle destroy, End Phase shuffle, Quick Effect). None of
them is claimed working or broken here. The one that matters most for this lane is 2563 Neos Kluger, because
Yubel is its material.

Fixture: probe_fu_2559.json (2 cells). Log: fu1.log. Branch card-fix-hero-ids, attached, not pushed as a
separate branch tip; notes commit on origin/reference.

## Fusion register (driver d9391ad6, md5 211189c2)

The register the parent asked for: per Fusion, its trigger class, whether the class route is proven on this
driver, and whether the card's own clause exists in code at all. Class evidence below; the code read is a
text-and-handler read, not a duel.

Class routes measured this run, each with a control that can fail:

| class | cell | result | control |
|---|---|---|---|
| battle-destroy | 2559 attacks 2557 in attack position | lp1 5900 (900 battle + 1200 burn) | 3146 same board: 7300, battle damage only |
| continuous-atk | 3200 Escuridao, 2 E-Heroes in GY | effective ATK 2700 | same card, empty GY: 2500 |
| protection | 3148 Phoenix Enforcer 2100 attacks 3149 Bladedge 2600 | 3148 survives, lp0 7500 | 3146 same attack: destroyed, lp0 7300 |
| battle-piercing | 3151 Plasma Vice 2600 vs 2557 in defense | lp1 6200 | 3146 same attack: lp1 8000 |
| end-phase-shuffle | 3222 Aqua Neos through end_phase | zone empty (returned to Extra Deck) | 3146 same route: still on the field |
| on-special-summon | 2560 SS trigger, deck top 3217 | clause fires and 3217 reaches the hand | NOT CLEAN, see below |
| on-fusion-summon | none | no card in this class has a handler, so there is nothing to measure | n/a |

on-special-summon is the one class route I am not claiming. Every attempt put 3217 in the hand in BOTH the
card cell and the Wildedge control, with the deck also holding a copy, so the deck-top declaration delivers a
copy into the hand independently of the effect. That is a fixture artifact of the same shape as the 3159 filler
path: the effect's own add is visible in the trace (hand gains, deck loses) but the control cannot separate it.
The class needs a deck-only declaration before it is claimed. probe_fu_ss.json is committed as the record of
that, not as a green.

Code read, 48 cards: 24 present, 7 partial, 16 absent, 1 inert-correct.

- present: the card id has its own branch (`cid == N`, `acid == N`, or a match label) in
  custom_effects_monsters_1.gd, custom_effects_monsters_2.gd or the ops/extra tables.
- partial: the card is handled only by a shared list (the contact-fusion End Phase return, or the contact-fusion
  recipe check) and its own printed ignition clause has no branch.
- absent: the id appears only in the HERO_IDS/ELEMENTAL_HERO_IDS constants, the material maps, the deck lists,
  or a proof/test file. Nothing implements the clause.
- inert-correct: 3146 Mudballman, which prints no effect, measured inert above.

| id | name | class | clause in code | evidence |
|---|---|---|---|---|
| 2559 | Elemental HERO Flame Wingman | battle-destroy | present | monsters_1:2332 |
| 2560 | Elemental HERO Flame Wingman - Infernal Rage | on-special-summon | present | monsters_1:1918-1919 |
| 2563 | Elemental HERO Neos Kluger | battle-destroy | present | monsters_1:2181 |
| 2564 | Elemental HERO Neos Knight | continuous-atk | present | monsters_1:1645/2872 |
| 2565 | Elemental HERO Shining Flare Wingman | battle-destroy | present | monsters_1:2332/2875 |
| 2567 | Elemental HERO Tempest | ignition | present | monsters_1:829/1199 |
| 2568 | Elemental HERO Thunder Giant | ignition | present | monsters_1:831/1208 |
| 2569 | Elemental HERO Thunder Giant - Voltic Thunder | on-special-summon | present | monsters_1:1932-1933 |
| 3145 | Elemental HERO Steam Healer | battle-destroy | present | monsters_2:1635 |
| 3146 | Elemental HERO Mudballman | inert | inert-correct | monsters_2:3 (comment: no effect besides its Fusion Summon) |
| 3147 | Elemental HERO Mariner | other (direct attack) | present | monsters_2:2311 |
| 3148 | Elemental HERO Phoenix Enforcer | protection | present | monsters_2:2177 + ops:2108 |
| 3150 | Elemental HERO Wildedge | other (multi-attack) | present | monsters_2:2350 + card_effects:969 |
| 3151 | Elemental HERO Plasma Vice | battle-piercing | present | monsters_2:2344 + ops:79 |
| 3182 | Elemental HERO Sunrise | continuous-atk + on-special | absent | none (registry line only) |
| 3183 | Wake Up Your Elemental HERO | continuous-atk + battle | absent | none |
| 3184 | Elemental HERO Darkbright | battle-piercing | absent | none |
| 3188 | Elemental HERO Rampart Blaster | battle-piercing | absent | none |
| 3200 | Elemental HERO Escuridao | continuous-atk | present | monsters_2:2257 |
| 3202 | Elemental HERO Inferno | other (battle ATK) | present | monsters_2:1383-1388 |
| 3203 | Elemental HERO Terra Firma | ignition | present | traps:70/425 |
| 3204 | Elemental HERO The Shining | continuous-atk | present | monsters_2:2264 |
| 3205 | Elemental HERO Wild Wingman | ignition | absent | none |
| 3210 | Elemental HERO Glow Neos | end-phase-shuffle + ignition | partial | EP list only (monsters_2:90) |
| 3211 | Elemental HERO Magma Neos | end-phase-shuffle | present | monsters_2:177 + EP list |
| 3213 | Elemental HERO Nova Master | battle-destroy | absent | none |
| 3215 | Elemental HERO Grandmerge | continuous-atk | absent | none |
| 3216 | Elemental HERO Shining Phoenix Enforcer | protection + continuous | present | monsters_2:2271 |
| 3220 | Elemental HERO Shining Neos Wingman | continuous-atk + on-special | present | monsters_2:2277 (ATK only) |
| 3221 | Elemental HERO Storm Neos | end-phase-shuffle | present | monsters_2:182 |
| 3222 | Elemental HERO Aqua Neos | end-phase-shuffle + ignition | partial | EP list only |
| 3223 | Elemental HERO Dark Neos | end-phase-shuffle + ignition | partial | EP list only |
| 3224 | Elemental HERO Grand Neos | end-phase-shuffle + ignition | partial | EP list only |
| 3225 | Elemental HERO Chaos Neos | end-phase-shuffle + ignition | partial | EP list only |
| 3226 | Elemental HERO Flare Neos | end-phase-shuffle + continuous | present | monsters_2:2283 + EP list |
| 3228 | Elemental HERO Marine Neos | ignition | absent | none (comment only at monsters_2:88) |
| 3235 | Elemental HERO Necroid Shaman | on-special-summon | absent | none |
| 3250 | Elemental HERO Great Tornado | on-fusion-summon | absent | none |
| 3251 | Elemental HERO Clay Guardian | on-special + protection | absent | none |
| 3260 | Elemental HERO Absolute Zero | continuous-atk | present | monsters_2:2238 |
| 3261 | Elemental HERO Air Neos | continuous-atk + end-phase | absent | none (test asserts it is NOT in the EP list) |
| 3262 | Elemental HERO Brave Neos | continuous-atk | present | monsters_2:2249 (Neo-Spacian half documented gap) |
| 3263 | Elemental HERO Core | ignition + battle | absent | none |
| 3264 | Elemental HERO Cosmo Neos | on-special + end-phase | partial | contact-fusion attr check only (monsters_2:146) |
| 3265 | Elemental HERO Divine Neos | ignition | absent | none |
| 3266 | Elemental HERO Electrum | on-fusion-summon + continuous | absent | recipe only (EXTRA_FUSION_N) |
| 3267 | Elemental HERO Gaia | on-fusion-summon | absent | recipe only (EXTRA_FUSION_N) |
| 3268 | Elemental HERO Nebula Neos | on-special + end-phase | partial | none |

The 16 absent ones, named as defects rather than shrugs: 3182 Sunrise (continuous ATK + on-SS search, and the
attack-declare destroy), 3183 Wake Up Your Elemental HERO, 3184 Darkbright (pierce + defense switch + destroy),
3188 Rampart Blaster, 3205 Wild Wingman, 3213 Nova Master (draw on battle destroy), 3215 Grandmerge,
3228 Marine Neos (the random discard), 3235 Necroid Shaman, 3250 Great Tornado, 3251 Clay Guardian,
3261 Air Neos (its printed End Phase return is not in CONTACT_FUSION_EP_RETURN and hero14_recipes_test.gd:54
asserts it must not be), 3263 Core, 3265 Divine Neos, 3266 Electrum, 3267 Gaia.

on-fusion-summon is a class-level finding, not three separate ones: 3250, 3266 and 3267 all print
"When/If this card is Fusion Summoned", and no code path anywhere fires a fusion-summon trigger (grep for
fusion_summon / on_fusion in the effects modules returns nothing). The class cannot fire for any card.

Fixtures: probe_fu_classes.json (6 cells, green), probe_fu_atk.json (2 cells, green), probe_fu_ss.json
(2 cells, red on a fixture artifact, kept as the record). Logs: fu2.log, fu3.log, fu10.log.
Branch card-fix-hero-ids, attached, not pushed.

## Air Neos and the test that asserted a defect (driver d9391ad6, md5 211189c2)

The lesson to keep: a test can assert a defect and look like diligence.

`custom_effects_monsters_2.gd:88` carried a comment that is correct for the two cards it names, Marine Neos (3228)
and Shining Neos Wingman (3220): neither prints an End Phase return, so neither belongs in
CONTACT_FUSION_EP_RETURN. The list matched the comment. `hero14_recipes_test.gd:54`, landed in c34bff03 with the
contact-fusion recipes, asserted that 3261 Air Neos, 3264 Cosmo Neos and 3268 Nebula Neos were NOT in the list,
and those three do print it. The assertion was not about the two cards the comment is about, and it held the gap
shut: a reader checking the suite would see the absence covered.

Fix, measured:
- CONTACT_FUSION_EP_RETURN gains 3261, 3264, 3268.
- The test now asserts what the comment means: the three that print it are in the list, 3220 and 3228 are not.
- Red-before: 3261 on the field through end_phase stayed there (got 3261, expected 0).
- Green-after, four cells on d9391ad6 with the change: 3261 leaves the field; 3264 leaves; 3268 leaves; 3220
  control stays (that control can fail, because a list that swallowed 3220 would move it).
- HERO14R fails=0, including the two rewritten checks by name.

Not in this change: the riders. Cosmo Neos "destroy all cards your opponent controls" and Nebula Neos "banish
all cards face-down" are effects, not a list entry, and are still unimplemented. 3261 Air Neos has no rider.

Fixtures: probe_airneos.json (4 cells). Logs: air1.log (red-before), air2.log (green-after).
Branch card-fix-hero-ids, attached, not pushed as its own branch tip.

## Fusion-summon hook (branch card-fix-fusion-hook 1d3c6b6b, based on build-100 342fbed0)

Shipped harness: build-100 tree, tests/duel_harness/duel_harness.gd md5 2fa5003418c48bd485ffd5a53c43c38e, 11,970
lines. Engine image common/duel/yugi_image.bin md5 e7c4a51257d1382cf6342e4c1aae3e8d.

The hook, three pieces, and the signal is beside kind, never instead of it:
- `CustomDuelOps.is_fusion_summon(p, z, cid)`: true when bit 14 of the zone entry is set (the engine's own Fusion
  Summon mark) or when a recorded fusion check exists for that player and card.
- `CustomCardEffects.on_summon_or_flip` raises the signal (zflag `fusion_summoned`) and dispatches
  `CustomEffectsMonsters2.on_fusion_summon`, leaving `kind` untouched so 2560 Infernal Rage (gated on
  `kind == "special"`) keeps working.
- `CustomEffectsMonsters2.FUSION_SUMMON_IDS = [3250, 3267]` with the two printed clauses: Gaia halves one
  opponent monster's ATK and gains that much until the End Phase; Great Tornado halves the ATK and DEF of every
  face-up opponent monster.

Measured on the shipping harness, native fusion through Fusion Gate (engine path, `_k_fusion_consume`, not the
custom choke point):
- 3267 red-before: Bladedge 3149 stays 2600 against a Fusion Summoned Gaia (expected 1300). RED.
- 3267 green-after: Bladedge 2600 -> 1300 and Gaia 2200 -> 3500. GREEN, both ends asserted.
- 2559 control on the same route: Bladedge stays 2600, nothing added. GREEN. That control can fail, because a
  hook that fired for every fusion would move it.
- HERO14R fails=0 on the same tree.

Not clean, and not claimed:
- 2560 regression cell: the search does still fire (3217 moves from the deck to the hand after a native fusion),
  which is the fact that matters, but the cell is not clean two-ended: the deck search opens two list windows and
  the pump's declared rows do not line up, so the add arrives through a fallback. It needs its own pass before it
  is quoted as a regression green.
- 3250 Great Tornado has no recipe in either table: the native validation returns 0 for it and ExtraCardEffects has
  no entry, so the card cannot be Fusion Summoned at all today. Its clause is written but unmeasured. That is a
  separate defect (missing recipe) and it precedes the hook for that card.

Fixtures: probe_fu_hook.json (3267, 2559 control, 2560), probe_fu_diag.json (recipe probes).
Logs: fu_hook_3267_red_before_build100.log, fu_hook_3267_green_build100.log.

## Recipe census: 16 of the 48 Fusions cannot reach the field by any route

Shipping tree build-100 342fbed0, harness md5 2fa5003418c48bd485ffd5a53c43c38e.

Method, three sources, one verdict per card:
1. The engine's own validation, probed per card with that card's printed materials (`fusion_list`, which calls
   f563e50 and prints result=1 when the engine can fuse it).
2. EXTRA_FUSION_RECIPES and EXTRA_FUSION_N in extra_card_effects.gd (18 and 2 cards).
3. CONTACT_FUSION_RECIPES in custom_effects_monsters_2.gd (12 cards).

Summonable: 32 (18 custom recipe, 2 four-plus custom recipe, 12 contact fusion). Note that none of the 48 rests on
the engine's native table alone: every card the engine accepts is also in a custom recipe, which is why the native
probe and the custom tables agree.

**NO ROUTE, 16 cards**: 2563 Neos Kluger, 3182 Sunrise, 3183 Wake Up Your Elemental HERO, 3184 Darkbright,
3188 Rampart Blaster, 3200 Escuridao, 3202 Inferno, 3203 Terra Firma, 3204 The Shining, 3205 Wild Wingman,
3213 Nova Master, 3215 Grandmerge, 3216 Shining Phoenix Enforcer, 3235 Necroid Shaman, 3250 Great Tornado,
3251 Clay Guardian.

Five of those sixteen have a working handler and can never be summoned to use it: 2563 (Neos Kluger pre-damage
burn), 3200 (Escuridao +100 per E-Hero in GY), 3202 (Inferno +1000 vs WATER), 3203 (Terra Firma tribute),
3204 (The Shining +300 per banished). Their code is dead until they have a recipe.

Two caveats, stated rather than smoothed over:
- 2563's probe used Neos + Yubel and the Yubel name did not resolve to an id, so its materials were incomplete. It
  is in the no-route list because no custom recipe exists for it, not because the probe proved the engine lacks one.
- 3216 and 3183 have no probe line: 3216 needs 2559 already on the field as a material (a two-step board), and 3183
  takes a Fusion Monster as material. Both need a staged cell before the census is complete; until then they are
  listed as no-route only on the absence of a custom recipe.

Fixtures: probe_rc_0..3.json (12 cells each), probe_fu_recipe_census.json. Logs: rc0..rc3.log, census1.log.

## The fusion drive: what it is, and the census it closes (build-100 342fbed0)

The instrument is the port's own fusion routine `f5703c0` (`duel/core/duel_port_l.gd:130`, commented
as the fusion of card 0x60b), driven through the harness's `fgate2` action: face-up Polymerization
1003 in p0's spell zone, the two materials tapped from hand, then the routine stepped and its
position answer supplied. It is not a hand-fed id pair; the routine does its own material lookup
(`f563e50` per Fusion Monster in the Extra Deck).

Two greens say the instrument works, on the two kinds of recipe:
- 2559 Flame Wingman (specific pair Avian 2555 + Burstinatrix 2557, recipe in EXTRA_FUSION_RECIPES):
  field zone 0 = 2559@2100, both materials leave the hand.
- 3260 Absolute Zero (category recipe "1 HERO + 1 WATER" that EXISTS): field zone 0 = 3260@2500
  from Avian 2555 + Bubbleman 2556.

The materials land in BANISH, not the GY, in both greens, in a fresh process with a single cell
before them. Do not read that as a Polymerization defect: the routine being driven is the Fusion
Gate routine, and Fusion Gate banishes its materials. An earlier reading of this as state leakage
between cells (`state["fusion_gate"]` surviving from a prior cell) was wrong and is retracted -
3260 was the first cell of its own process and still banished.

Against that instrument, all eight category-material Fusion Monsters fail with nothing consumed:
field unchanged, 1003 still face-up, gy and banish empty, no material leaves the hand.
3200 Escuridao (Avian + Necroshade 3175), 3204 The Shining (Avian + Sparkman 2566),
3213 Nova Master (Avian + Heat 3152), 3251 Clay Guardian (Avian + Stratos 3159),
3250 Great Tornado on two separate pairs (Avian + Air Hummingbird 3242, Burstinatrix 2557 + 3242),
3182 Sunrise (Avian + Burstinatrix), 3215 Grandmerge (Avian + Clayman 2558),
3216 Shining Phoenix Enforcer (Phoenix Enforcer 3148 face-up + Sparkman 2566 in hand, staged board),
3183 Wake Up Your Elemental HERO (Flame Wingman 2559 face-up as the Fusion Monster material +
Avian 2555 in hand, staged board).

So the sixteen have no route for a reason that is now measured at both ends: no recipe in code
(the recipe census read), and no fusion through the engine's own routine (this drive). 3250 is
confirmed twice on two different legal pairs, so its `result=0` was the card, not the probe.

## 3250 Great Tornado gets a recipe (build-100 342fbed0 + hook, harness md5 2fa50034)

The census said the card could never reach the board, so the recipe is the fix and the hook's clause
(already on this branch) is the effect it was waiting for.

`extra_card_effects.gd`: `3250: [9001, 9047]` - 1 "Elemental HERO" + 1 WIND - with `SPEC_WIND := 9047`
and `((prop >> 29) & 7) == 6` in spec_match, beside the existing SPEC_WATER (3) and SPEC_EARTH (5).

Measured with the fusion routine drive, both cells in one process, same run:
- negative control: Clayman 2558 (EARTH) + Burstinatrix 2557 (FIRE), both HERO, neither WIND. The
  routine bails at its own lookup (a15fe0=0x0, a1340d=2, no material list). No fusion. GREEN, and
  this cell can fail: if SPEC_WIND matched anything, it would have fused.
- green-after: Avian 2555 + Air Hummingbird 3242 with the new recipe. Routine opens the pick
  (a16104 nonzero, a16106=6, mats 072f,0492), field zone 0 = 3250@2800, both materials banished. GREEN.

Red-before for the same pair already existed on this harness (poly4: 3250 red on Avian+3242 and on
Burstinatrix 2557+3242). Checked for a duplicate route first: 3250 had no recipe in
EXTRA_FUSION_RECIPES, none in EXTRA_FUSION_N, and no other code path naming it, so this is not a
second route to a card that already fused.

## The eight specific-pair recipes (build-100 342fbed0 + hook, harness md5 2fa50034)

Red-before on the tree as it stood (no recipes for any of the eight), then green-after with the
recipes added, same eight cells, same process shape, one run each:

| Fusion | materials | red-before | green-after |
|---|---|---|---|
| 2563 Neos Kluger | Neos 2561 + Yubel 3230 | RED, no material list | 2563@3000, materials banished |
| 3184 Darkbright | Sparkman 2566 + Necroshade 3175 | RED | 3184@2000 |
| 3188 Rampart Blaster | Clayman 2558 + Burstinatrix 2557 | RED | 3188@2000 |
| 3202 Inferno | Heat 3152 + Lady Heat 3153 | RED | 3202@2300 |
| 3203 Terra Firma | Ocean 3158 + Woodsman 3154 | RED | 3203@2500 |
| 3205 Wild Wingman | Wildheart 2570 + Avian 2555 | RED | 3205@1900 |
| 3235 Necroid Shaman | Wildheart 2570 + Necroshade 3175 | RED | 3235@1900 |
| 3216 Shining Phoenix Enforcer | Phoenix Enforcer 3148 face-up + Sparkman 2566 in hand | RED | 3216@2500, 3148 leaves the field |

Every red is the routine bailing at its own lookup (a15fe0=0x0, a1340d=2, no material list, nothing
consumed); every green shows the material list (a16106=6) and both materials leaving. Duplicate-route
check before writing: none of the eight had a recipe, none is in EXTRA_FUSION_N, and the only code
naming them is the handler bodies and the HERO_IDS lists.

What this does NOT prove: that their clauses work. 2563's pre-damage burn, 3202's +1000 vs WATER,
3203's Tribute clause and 3216's +300 per HERO in GY have never run on a legal board. The recipe makes
them reachable; measuring them is the next step, not something this run claimed.

## The clean two-ended 2560 cell (build-100 342fbed0 + hook, harness md5 2fa50034)

Infernal Rage 2560 Fusion Summoned natively through Fusion Gate 1547 on the field (Avian 2555 +
Burstinatrix 2557 tapped from hand), with 3217 Favorite Hero on top of the deck. GREEN,
failure_events=0, no PUMP GAP, both list windows answered by a declared row.

Both ends: deck 38 with decktop=3217 before; after, hand=[2522, 2521, 2522, 2522, 3217] and
deck=37 with decktop=2522, so 3217 left the deck and arrived in the hand. The fusion end moved too:
field zone 0 = 2560@2100 and both materials in banish.

The earlier version of this cell was RED for a reason that was not the card: it declared
`list_picks: [3217]`, a card id where the harness reads a 0-based row, so window #1 rejected the row
and window #2 defaulted to row 0 - the card arrived by fallback and the cell could not prove it. Two
other things were learned fixing it: `deck_only` puts the card in the opening hand rather than the
deck, which is why one attempt never fused at all (no Fusion Gate on the field), and a `has:` expect
must be written as a boolean (`"p0.hand.has:3217": true`) - written as 1/0 it compares a bool against
a float, prints "!! expected ... got true" and fails the cell on a read that actually passed.

## Clause batch: 3216 green, and the Damage Step route is broken (harness md5 2fa50034)

3216 Shining Phoenix Enforcer, summoned by its own new recipe, two cells in one process:
- empty grave -> reads its printed 2500. GREEN.
- Avian 2555 in the grave, one Elemental HERO -> reads 2800. GREEN.
The only difference between the cells is the grave, so the +300-per-HERO clause is the card's and the
control can fail. This is the first clause in the lane measured on a board the card reached legally.

3202 Inferno's +1000 against WATER has NO verdict, and the cause is the instrument rather than the
card. The only Damage Step route the harness offers is the ds_seq act's damagecalc step, and on this
driver that handler aborts before any return: "ABORTED: the handler died before any return (a GDScript
error aborted it), so the act may not have run at all - NOT a PASS", with no GDScript error printed.
A refused route is not a red. 2563's pre-damage burn sits behind the same route, so it is blocked the
same way. 3203's Tribute clause is a different shape and has not been attempted.

Fixture mistakes on the way there, recorded so they are not repeated: ds_seq steps reject sp/sz as
unknown keys (they come from the act's p/z), and a has: expect must be a boolean, not 1/0.

## The Damage Step route is NOT broken - my fixture used the wrong act (md5 2fa50034)

Correction to the entry above. ds_seq is a Joey-only act that reads each step's "do" and "card"; my
step had neither, so the handler died on a missing key and reported ABORTED. The Damage Step lives in
p16_steps with a step of {"op": "damagecalc", "p": <player>, "z": <zone>, "dz": <def zone>}, and it
works. A route named broken on the strength of a fixture that never addressed it is exactly the kind of
claim this lane is supposed to catch.

Measured on that route, two cells each, one process:
- 3202 Inferno: battles Clayman 2558 (EARTH) -> 2300, its printed ATK, clause silent. Battles Bubbleman
  2556 (WATER) -> 3300, the Damage Step +1000 applied. Both GREEN.
- 2563 Neos Kluger: control 3235 Necroid Shaman, a Fusion Monster with no battle clause, attacks the
  same Flame Wingman 2559 and the opponent's LP stays 8000. 2563 attacks it and the pre-damage burn
  takes that monster's 2100 ATK off the opponent: LP 5900. Both GREEN.
Three of the four clauses now have a legal-board measurement with a control that can fail: 3216, 3202,
2563. 3203's Tribute clause is the one left.

## 3203 Terra Firma has no clause in the code (checked on the hook branch)

Searched duel/ for 3203: the only hits are the two recipe-adjacent ones I added and two reads in
custom_effects_traps.gd belonging to "Terra Firma Gravity" (3313), which asks whether you control
Terra Firma. There is no handler for Terra Firma's own Tribute clause anywhere in the tree, so it is
not "a working handler nobody can reach" like 2563's burn and 3202's +1000 - it is a clause that was
never written. Nothing to measure on a legal board until a handler exists; the recipe makes the card
summonable, which is the prerequisite.

## The NewLadder boot error is build-100's, not this branch's

Every run in this lane prints "Parse Error: Identifier NewLadder not declared" at game.gd:1075/1076,
then assets.gd fails to compile and the game autoload fails to instantiate. It is present in the
red-before run taken on the pristine build-100 base a835fbd6, before any recipe in this lane existed,
so nothing here introduced it and pushing this branch carries nothing new.

Inside the tree: game/core/new_ladder.gd exists and declares class_name NewLadder, but the worktree's
.godot/global_script_class_cache.cfg does not list NewLadder, so the class never registers and the
autoload cannot resolve it at parse time. Consistent with new_ladder.gd failing to compile for its own
reason, which is not investigated here and is not claimed - it is a next-lane item, and a real one: a
tree whose game autoload cannot instantiate cannot boot the game, even though the duel scene runs and
the measurements above are sound.

Base: this worktree was created from 342fbed0 and the branch commits sit on top. origin/build-100 has
since moved ahead and now contains dcffd80e (3250) and 6c7935af (the eight recipes); HEAD does not
contain the current build-100, and the hook plus the fixtures are what is not in build-100 yet.

## 3203 Terra Firma: the Tribute clause, written and measured (md5 2fa50034)

The clause did not exist, so this one is red-before against the unmodified tree, then the handler,
then the same cell green, then two controls that would fail if the clause fired when it should not.

Red-before: 3203 face-up with Avian 2555 beside it, the effect invoked on 3203. ATK reads its printed
2500 and Avian is still on the field - the clause does nothing, which is the right reason for a red.
At this point the act was refused outright (can_activate: false) because 3203 was not registered in
CustomEffectsMonsters2.IDS at all, so CustomCardEffects.can_activate never consulted the monster table
for it.

Handler, in custom_effects_monsters_2.gd:
- can_activate: legal only on the field and only when another face-up monster you control is in
  CustomDuelOps.ELEMENTAL_HERO_IDS.
- resolve: pick that monster (choose_zone_then), take its effective ATK BEFORE the Tribute, tribute it,
  then add_stat_mod(duel, p, z, atk, 0, true) - until the End Phase.
- and 3203 added to IDS. Without that line the arms are dead code: a handler can exist and still never
  be consulted, which is the same failure the census found on the recipe side.

Green-after: 3203 reads 3500 (2500 + Avian's 1000), Avian 2555 is in the GY, the dialog answered.
Controls, both GREEN: Wretched Ghost of the Attic 562 beside it (a monster, not a HERO) leaves the
clause illegal and the board untouched; and 3203 alone has nothing to Tribute, so it is illegal too.

Fixture note: this clause opens a target dialog, so the cell must declare answers: [1]. With no
declared answer the pump picks 0 and the Tribute never happens - a red that says nothing about the card.

### Which 3203 red is which (correcting two file names)

Three runs, in order, and the names in /downloads did not follow them:
1. clause_3203_red_before_2fa50034.log - the true base-tree red. No arms, no IDS entry:
   can_activate FALSE, the act REFUSED, board untouched at 3203@2500 with 2555@1000 beside it.
2. clause_3203_arms_without_IDS_2fa50034.log - the arms added, 3203 still absent from IDS:
   can_activate FALSE again, act refused, same untouched board. This is the run that proves the
   registration is what gates the arms; without the IDS line they are dead code.
3. clause_3203_registration_missing_2fa50034.log - MISNAMED. This is AFTER the IDS fix: can_activate
   TRUE, the target dialog opens, and the cell fails only because no answer was declared (PUMP GAP,
   answered 0 by default, nothing Tributed). It shows the dialog needs answers [1]; it says nothing
   about registration. Read run 2, not this file, for the registration evidence.

## 3235 Necroid Shaman: destroy then revive, on the real summon route (md5 2fa50034)

Printed clause: "When this card is Special Summoned: Target 1 monster your opponent controls; destroy that
target, then Special Summon 1 monster from your opponent's Graveyard to their side of the field."

Route: the card is Fusion Summoned for real, through Fusion Gate 1547, from Wildheart 2570 + Necroshade
3175 - the recipe shipped in .108 - so the trigger fires on a summon that happened rather than on a
hand-fired hook. The harness's summon_hook act calls CustomEffectsMonsters1.on_summon_or_flip directly and
therefore never reaches the Monsters2 arm at all; a cell built on it can never see this clause, which is
worth knowing before anyone writes the next summon-trigger cell.

Red-before, on the tree with the handler reverted (git checkout, run, re-apply): 3235 on the board at
1900, the opponent's Flame Wingman 2559 still on their field, Avian 2555 still in their GY. Three
assertions failed. Green-after: 2559 in their GY, 2555 revived on THEIR side (zone 1, the zone the engine
frees), 3235@1900 on ours.

Two controls, both GREEN, each catching a different failure:
- A, empty opponent GY: the destroy still happens and nothing is revived. Four assertions.
- B, opponent GY holding only Mudballman 3146, which prints "Must be Fusion Summoned and cannot be
  Special Summoned by other ways": the destroy happens, the revive is refused by the card, 3146 stays in
  the GY, their field stays empty, and p0.field.1 == 0 proves nothing appeared on our side. Six assertions.

Three things this cost, recorded so the next clause is faster:
1. is_monster() is false for Fusion Monsters (ctype >= 0x15), so a "find a monster in the GY" loop written
   with it skips them entirely; the predicate used here is "not a Spell and not a Trap".
2. A free_monster_zone() >= 0 guard before special_summon_from_pile silently skipped the revive, because
   the zone the destruction freed is not free yet at that instant. special_summon_from_pile already
   defers itself; the guard was the bug.
3. The first cell revived Mudballman, which the card itself refuses - a fixture that would have read as a
   clause failure. The revivable material is Avian.

## 3184 Darkbright, clause 2 of 3: change to Defense Position after it attacks (md5 2fa50034)

Printed clause: "If this card attacks, change it to Defense Position at the end of the Damage Step."

Red-before, base tree at 124279a0, no arm: 3184 on p0 zone 0 attacked p1 zone 0, the battle-end hook ran,
and the card was still in Attack Position. One assertion failed (p0.atkpos.0 expected false, got true) -
the clause is absent, not merely miswired. Control in the same file: Flame Wingman 2559 attacks the same
way and must stay in Attack Position; GREEN before the fix and after it, so the assert can tell the two
cards apart.

Green-after, arm added to CustomEffectsMonsters2.on_battle_end (acid == 3184 -> change_position(def_pos 1,
face_up 1)): the same two cells, both GREEN, failure_events 0.

Where it sits: this is the battle-end hook, not the end of the Damage Step itself. In this engine the two
coincide for a single attack, and on_battle_end is the only hook that runs after the damage step; a cell
that reads the position mid-Damage-Step would still see Attack Position. Recorded rather than smoothed
over, because the card text names the Damage Step.

No IDS entry needed: on_battle_end is called on both monster files unconditionally, so this is a triggered
arm, not an ignition effect (learning 6 in the lane notes).

## 3184 Darkbright, clause 1 of 3: piercing damage against a Defense Position monster (md5 2fa50034)

Route: a real battle, not a hook. `ai_battle` with turn_p 1 puts the AI on the attacker's side (the pattern in
p20_battle_dmg.json); 3184 sat on p1 zone 0 and attacked p0's face-up Defense Position monster. Piercing is
decided in the engine port at duel_port_f.gd:508, which calls CustomCardEffects.has_pierce, so a list entry in
CustomEffectsMonsters2.has_pierce is a product change and not a bookkeeping one.

Board used: card 33, whose printed stats on this build are ATK 600 / DEF 1500 - read with field_stats, not
assumed. 3184 (2000 ATK) therefore pierces for 500.

Red-before, 3184 absent from the list: the defender was destroyed and p0.lp stayed 8000, expected 7500. One
assertion failed; the control in the same file (card 37, 2300 ATK, no piercing clause) destroyed the same
monster and left p0.lp at 8000 - GREEN before the fix and after it.

Green-after, 3184 added to the list: p0.field.0 empty and p0.lp 7500, both cells GREEN, failure_events 0.

Two fixture mistakes on the way, both worth keeping:
1. The first control was Flame Wingman 2559, whose own battle-destroy effect inflicts damage equal to the
   destroyed monster's ATK. It read 7400 and would have let "some damage happened" pass for piercing. The
   control has to be a monster with no damage clause of its own.
2. The first expectation was 6600, computed from the p20_battle_dmg.json cell name "33 (DEF 600)". That
   name is wrong: 600 is card 33's ATK, its DEF is 1500. The red run read 8000, so the red was right for the
   right reason, but the number in the cell was not; field_stats settled it before the green run.

## 3184 Darkbright, clause 3 of 3: destroyed by battle, then destroy 1 monster the opponent controls (md5 2fa50034)

Printed clause: "If this card is destroyed by battle and sent to the Graveyard: Target 1 monster your opponent
controls; destroy that target."

Route: a real battle. `ai_battle` with turn_p 1, the AI's card 37 (2300 ATK) attacking 3184 (2000 ATK) on p0.
That path runs duel_port_m's post-battle routine, which is where on_destroyed(by_battle=true) is fired for a
battle destruction. Two routes that look right and are not: `battle_destroy` calls _m_battle_destroy, which
only writes the destination pointers and never calls on_destroyed, and CustomDuelOps.destroy_zone (what the
`prot` act uses, and what the handler itself calls on its target) does not call on_destroyed either - it just
removes the card. A clause gated on on_destroyed cannot be measured through either one.

Red-before, handler absent: 3184 destroyed by battle, the opponent's monster still there. Green-after, arm in
CustomEffectsMonsters2.on_destroyed: the destroyed card goes to the GY and the opponent's only monster is
destroyed by the clause. Both cells GREEN in the green run, failure_events 0.

Controls: the no-clause control (2559 destroyed by the same battle) leaves both opponent monsters in place,
GREEN in the red run and in the green run - it is the direction that catches the clause firing for a card that
does not have it. The single-legal-target control (one opponent monster, nothing to protect) fails in the red
run and passes in the green run, so it catches "did nothing because it needed two candidates".

NOT measured, and this is the open piece: the two-opponent-monster cell, where the clause opens its target
dialog and the player picks. With the handler present the dialog opens ("اختر الهدف") and nothing is destroyed
until it is answered, which is correct behaviour; the harness could not answer it inside the ai_battle frame
loop. Three attempts, all leaving the dialog open at scenario end: top-level "answers": [1], act "dlg_ans": 1,
and act "list_ans": 1 with "dlg": true. So "destroyed the wrong monster" has no verdict on this build - the
bystander assert exists in the fixture design but no run has evaluated it. It needs either an act that can
answer a choose_zone target dialog inside the battle drive, or a driver change, which is the parent's call.
The blocked cell is not in the shipped fixture (probe_clause_3184_destroy.json holds the two controls only);
its evidence is the two_target_dialog_unanswered log.

One more route note: the predicate reads raw_id rather than is_monster(), which is false for Fusion Monsters,
and a Fusion Monster is a legal target for this clause.

Summary line for 3184, in the register's words: clause 3 is effect-measured and targeting-unmeasured. The
destroy fires on a real battle and the no-clause control leaves both opponent monsters standing; whether it
destroys the monster the player picked has no verdict, because the target dialog cannot be answered inside the
battle frame loop. The harness item that would close it belongs to the auditor, not this lane.

## Yubel set completion, unit 1: 3230's End Phase tribute-or-destroy (2026-12-07)

Base: card-fix-fusion-hook 47762116 (build-100 342fbed0 + the fusion hook + the HERO clauses). Driver: harness
md5 2fa5003418c48bd485ffd5a53c43c38e, 11,970 lines, X11, --data=/tmp/pckdata/data, engine md5 e7c4a512.
Fixture: tests/duel_harness/yubel_3230_ep.json, 4 cells, act kind st_native with one `end_phase` step
(the proven route: the step's `p` is the turn player the four on_end_phase hooks receive).

Code: custom_effects_monsters_2.gd, on_end_phase, in the `if pl == turn_p:` chain after 3074 (Little-Winguard).
Mandatory clause: with another face-up monster to offer, ask_optional("Tribute 1 other monster?") -> yes runs
choose_zone_then over the controller's other face-up monsters and tribute_zone; no destroys 3230. With nothing
to offer there is no question and 3230 destroys itself.

Red-before (pristine 47762116, no edits): Y0-A, Y0-B, Y0-C all RED on the board - 2555 stayed in zone 1 and
3230 stayed on the field; Y0-D (opponent's End Phase) GREEN. Log y3230_red2.log.
Green-after: 4 of 4 cells GREEN, 10 asserts, guards 0. Y0-A: 2555 -> GY, 3230 stays. Y0-B: 3230 -> GY alone.
Y0-C: answered no, 3230 -> GY, 2555 stays. Log y3230_green2.log.
Controls: Y0-B is the "must not tribute when there is nothing to tribute, must destroy instead" direction;
Y0-C is "must destroy when it cannot/will not tribute"; Y0-D is the "not the opponent's End Phase" direction
and it can fail (an arm without the pl == turn_p gate destroys 3230 there).
Regression: yubel_battle.json 3 of 3 GREEN on the same tree (y3230_regr.log).

Pushed: code + fixture on card-fix-fusion-hook 7ff0f633. Patch 0001-3230-Yubel-End-Phase-...patch in /downloads.

Still open in this set: 3230's "when destroyed, except by its own effect: SS 1 Terror Incarnate" (not named in
the order, belongs with 3231 because it needs 3231's summon procedure); 3231 entirely; 3232's hand SS on attack
declaration and its add-or-Set clause; 3233 entirely; 3234's summon procedure.

## Yubel unit 2a: 3231's battle protection (2026-12-07)

Base 7ff0f633. Code: custom_duel_ops.gd YUBEL_BATTLE_IDS gains 3231 (the comment is rewritten to say what the
list now covers and what is still missing), and custom_card_effects.gd on_damage_calc's pre-damage reflect arm now
tests `zone_id(def) in [3230, 3231]` instead of `== 3230`. Both cards print the same reflect sentence.

Fixture yubel_3231_battle.json, 2 cells, act ai_battle turn_p 1, P1's 2556 Bubbleman (800) attacking P0's monster.
- Red-before on the pristine tree: T1 RED on all three board facts (3231 in the GY, P0 lp 7200, no reflect).
- Green-after: 2 of 2 GREEN. T1: 3231 survives, P0 lp 8000, P1 lp 7200, attacker ATK 800.
- T2 control (can fail): the same board with Ojama Green 2999, a plain 0-ATK vanilla - destroyed by battle, P0 lp
  7200, nothing reflected. It is green before and after, which is what makes T1's change the card's.
Pushed card-fix-fusion-hook 865dad1d.

## Yubel unit 2b: 3231's End Phase destroy-all-other-monsters (2026-12-07)

Code: custom_effects_monsters_2.gd on_end_phase, beside the 3230 arm. Mandatory, no prompt: destroys every other
monster in every occupied monster zone of both players.

Fixture yubel_3231_ep.json, 2 cells, st_native end_phase step.
- Red-before: U1 RED (2555 and 2556 both stayed on the field and out of the GYs).
- Green-after: 2 of 2 GREEN. U1: 3231 stays in zone 0, both other monsters go to their owners' GYs.
- U2 control: the same board with the step's turn player set to 1 - nothing is destroyed. It can fail, because an
  arm without the turn-player gate wipes the board in the opponent's End Phase too.
Pushed card-fix-fusion-hook 03707927.

Still open after this run: 3231's leave-the-field summon (needs a "left the field" hook that does not exist yet),
3230's destroyed-except-by-its-own-effect summon of 3231 (same hook, other direction), 3231/3234's summon
procedures, 3232's hand Special Summon on attack declaration and its add-or-Set clause, 3233 entirely.

## Yubel unit 3: the left-the-field hook, 3231 summons 3234 and 3230 summons 3231 (2026-12-07)

Base 03707927 (units 1, 2a, 2b already on card-fix-fusion-hook). Driver harness md5 2fa5003418c48bd485ffd5a53c43c38e,
11,970 lines, X11. Engine md5 e7c4a512. Data root /tmp/pckdata/data (the dir that holds common/duel/yugi_image.bin).

The hook. CustomEffectsHorus.on_left_field already existed but is Horus-shaped (returns unless the removal was an
opponent's card effect and not in the Damage Step), so it could not carry either Yubel clause. Added
CustomEffectsMonsters2.on_left_field(duel, p, left_cid), called from:
- CustomCardEffects.on_destroyed (every destroy, battle or effect - the only path a battle death reaches);
- CustomDuelOps banish_zone, bounce_zone, spin_zone, tribute_zone, send_zone_to_gy.
Not called from destroy_zone: destruction is reported through on_destroyed by the engine ports, and calling both
would fire the clause twice for one death.

3231: on_left_field -> ask_optional -> _yubel_ss_from_hand_deck_gy(3234). Location is the player's when more than one
of GY/hand/Deck holds a copy (ask_pick, mandatory, so a closed window reopens); with one candidate it summons it.
The pile filter is raw_id, never is_monster(): 3234 is a Fusion Monster and is_monster() is false for those.

3230: the clause lives in CustomEffectsMonsters2.on_destroyed (destroy-and-sent-to-GY, not leave-the-field). "Except
by its own effect" is carried by state yubel_own_destroy = [3230, turn_number], set immediately before each
destroy_zone in the End Phase tribute-or-destroy arm and consumed on read by on_destroyed. Turn-stamped so a stale
mark cannot suppress a later, genuine destruction.

Fixture tests/duel_harness/yubel_summon.json, 4 cells.
- W1: 3230 on p0 z0, 3231 in the GY, native_destroy z0, answers [1] -> 3231 arrives in zone 0, 3230 in the GY.
- W2 CONTROL: 3230 alone, its own End Phase clause destroys it (nothing to tribute) -> 3231 must NOT appear.
- W3: 3231 on p0 z0, 3234 in the GY, native_destroy z0, answers [1] -> 3234 arrives in zone 0.
- W4 CONTROL: Avian 2555 in the same shape with 3234 in the GY -> nothing is summoned.
Red-before on the pristine tree: W1 and W3 RED (no summon, declared answers unused), W2 and W4 GREEN.
Green-after: 4 of 4 GREEN, 9 asserts, guards 0. W2 is the cell that can fail in the direction that matters: drop the
own-effect mark and 3231 appears in zone 0.

Regression on the same tree: yubel_3231_ep.json 2 of 2 GREEN, yubel_3230_ep.json 4 of 4 GREEN.

Two harness facts that cost time here:
- deck_only REPLACES the deck and also appends the cell's field ids to the deck list, so the same card id sits on the
  field and in the hand at once and native_destroy becomes a no-op (measured: NDESTROY ... now id=2555, board
  unchanged). Put the card the clause must find in the GY with gy_post instead; W1-W4 use gy_post and are clean.
- _check_expect pumps the cell's `answers` before it evaluates the expects, so any act kind can answer an optional
  prompt (native_destroy included) as long as the cell declares answers.

Gaps in this unit: a face-down 3231 (only reachable through a flip-down effect, since the card cannot be Normal Set)
also fires the leave-the-field clause, because the zone is already empty when the hook is told. 3231's and 3234's
summon procedures ("must be Special Summoned by ...") are still untouched, so both can still be Special Summoned by
any route.

## Yubel unit 4: 3231's and 3234's summon procedures (2026-12-07)

Base 00787f51. "Cannot be Normal Summoned or Set. Must be Special Summoned by <X>, and cannot be Special Summoned by
other ways." 3231 by Yubel (3230), 3234 by Yubel - Terror Incarnate (3231).

Code. CustomDuelOps gains NAMED_SS_BY = {3231: 3230, 3234: 3231} and ss_route_ok(duel, cid): true for every card not
in the table, and for these two only while state yubel_ss_src holds the named card's id. The guard sits at the top of
special_summon_by_id and right after the card id is read in special_summon_from_pile, so a revive, a Deck summon or a
direct id summon is refused whatever ignore_conditions says. CustomEffectsMonsters2._yubel_ss_take sets yubel_ss_src
around the one call the named card's effect makes, so the clause from unit 3 still lands. can_special_summon returns
false for both cards unless that mark is up, and can_normal_summon returns false for both (Normal Summon and Set).

Fixture tests/duel_harness/yubel_proc.json, 3 cells, act ss_prims with one {"do":"pile","card":N,"loc":"grave"} case -
the plain primitive a Monster Reborn-style revive goes through.
- Red-before on the tree at 00787f51: A1 (3231) and A2 (3234) RED, SSPRIM ret=0 and the card in zone 0 - the exact
  defect. A3 control (Avian 2555) GREEN.
- Green-after: 3 of 3 GREEN, SSPRIM ret=-1 for both Yubel cards, ret=0 for the control.
- Regression: yubel_summon.json 4 of 4 GREEN, so the named card's own route still summons 3231 and 3234.

Measured gap, named: the Normal Summon / Set half is implemented but NOT measured. A level-11 monster with no Tributes
already reads normal=false, set=false in the hand menu (CMENU mask=0x0, measured), so a cell for this rule needs two
Tribue monsters on the field plus the Tribute prompt answered; that cell was not written in this lane. A first attempt
(core_hand_action action 0 on an empty field) was discarded: it opened the Tribute prompt and read PROMPT LEFT OPEN,
which measures the prompt and not the rule. 3233 remains untouched.

## Yubel unit 5: 3232's attack-declaration hand Special Summon (2026-12-07)

Base 3e8e7170. CustomEffectsMonsters2.on_attack_declare already existed and is called by CustomCardEffects.
on_attack_declare (which is what the harness's sanct_attack act drives), so this clause needed no new route: the arm
runs for the player who is being attacked (1 - atk_p), asks, and Special Summons 3232 from that hand. Once per turn on
hopt slot 1; the add-or-Set clause keeps slot 2.

Fixture tests/duel_harness/yubel_3232_attack.json, 3 cells, act sanct_attack.
- D1: 3232 in p0's hand, p1's Bubbleman declares -> 3232 arrives in p0's free zone 1. Red-before (no arm): RED, answer
  unused. Green-after: GREEN.
- D2 CONTROL p0's own monster declares the attack: nothing may be summoned (the clause is "an opponent's monster").
  No answers declared, so a wrongly firing arm shows up as PROMPT LEFT OPEN. GREEN both ways.
- D3 CONTROL the opponent attacks with no 3232 in hand: zone 1 stays empty. GREEN both ways.
Green-after: 3 of 3 GREEN, 3 asserts.

Still untouched on 3232: "If this card is Special Summoned: You can add 1 'Yubel'-mentioning Spell/Trap from your Deck
to your hand, or Set it" and "If this card is destroyed: You can Special Summon 1 of your 'Yubel' that is banished or
in your hand, Deck, or GY." 3233 remains untouched in full.

## 3232 Spirit of Yubel: remaining two clauses (commit 98dd9107)

### Add-or-Set a "Yubel"-mentioning Spell/Trap: implemented, unmeasurable
`YUBEL_MENTIONING_ST` in `duel/core/custom_effects_monsters_2.gd` is empty on purpose. Measured over all 816
rows of `assets/cards/extra_cards.json`: no Spell or Trap prints "Yubel" (the only hits are 3230-3234 plus
2563 Neos Kluger and 3296 Neos Wiseman). The clause is written against the table and gated on the Special
Summon (hopt slot 2, slot 1 being the attack-declaration summon), so when such a card ships its id goes in the
table and the clause works with no other change. Reason in one line: no legal target exists in the pool.

### Destroyed-revive: measured
`YUBEL_NAME_IDS = [3230, 3231, 3234]`. A substring match on "yubel" was wrong: it let 3232 revive itself, and
control E3 caught it (3232 came back with only 3234 in the GY). `ss_route_ok` still applies, so 3231/3234 are
refused unless their own named card is the one summoning; today the clause legally reaches 3230 and another
3232 only. Location order is card-text order (banish, hand, Deck, GY) and the first legal copy is taken, so the
clause raises one prompt, not two.

Fixture `tests/duel_harness/yubel_3232_revive.json` 3/3 GREEN after; red-before on the pristine tree: E1 RED
("answer unused" - the optional was never raised), E2/E3 GREEN. E3 gained `"answers": [1]` with this unit so the
prompt is consumed rather than left open; on the pristine tree that answer is unused, so E3 is red-before too
and its green can only come from the new code.

## 3233 Yubel - The Ultimate Nightmare: plan before building (2026-12-07)

### Indestructibility + no battle damage (first)
`YUBEL_BATTLE_IDS = [3230, 3231, 3232, 3234]` in custom_duel_ops.gd - 3233 is not in it, so both the "cannot be
destroyed by battle" and the "you take no battle damage" halves are missing today. Adding 3233 to that list
covers both, since `yubel_battle_protected` is what `battle_indestructible` and the `by_battle` branch of
`destroy_zone` consult. Card-effect indestructibility is a separate check: 3233 needs the effect-side guard the
same way `native_effect_destroy_blocked` / the `effect_immune` zflag are consulted, so a native Dark Hole/Raigeki
and `destroy_zone` both see it. Note 3233's own text does NOT reflect damage (unlike 3230), so the battle cell
must assert p0.lp unchanged and the opponent's lp unchanged, not a reflection.

### End-of-Damage-Step banish + burn equal to the battled monster's ATK
There is an existing end-of-battle-phase destroy hook (`destroy_battled_ep` flag) but the card says end of the
DAMAGE STEP, so it needs the battle-result hook that still has the battled zone, not the EP sweep. Track the
opponent's zone + its ATK at battle time, then damage the opponent by that ATK and banish that monster.

### Burn: 500 per material used, at the minimum count AND one more
`CustomDuelOps.take_fusion_check` returns the materials actually used, so the burn reads that array's size; the
cell must be measured with 2 materials and with 3, or a hardcoded 500 passes.

### Recipe "1 'Yubel' monster + 1+ Effect Monsters": the flow cannot say "and now stop"
Measured in duel_port_k.gd `_k_fusion_swap_material`: the engine fixes the material count before selection
(`n = m.u8(0xa16106) & 3`) and `ExtraCardEffects.fusion_materials(fid)` must return a spec list whose size
equals n, otherwise the swap is refused. So a fixed 2-spec entry cannot express "1+": the count is decided by
the engine, not by the player, and confirming resolves the Fusion immediately with no "finish selecting" step.
Smallest change that is not a second fusion path: keep the recipe in `EXTRA_FUSION_RECIPES` with the minimum
specs (1 Yubel-named + 1 Effect Monster) and add a pre-fusion gate that, after the native confirm, offers the
player one optional "add another Effect Monster" pick over their own field/hand, looping until they decline,
then feeds the chosen extras into `_note_fusion_materials` so the burn counts them. That reuses the existing
contact-fusion material collection in custom_effects_monsters_2.gd instead of adding a parallel fusion route.
Open question for the parent if the gate cannot be made to run before the Fusion resolves: whether the card
should be built with the fixed 2-material recipe (correct except for 3+ material counts) rather than not built.

## 3233 Yubel - The Loving Defender Forever: built (commit b4032373)

Built, not held. Fixture `tests/duel_harness/yubel_3233_battle.json` 4/4 GREEN after; red-before on the pristine
tree E1 and E3 RED, E2 and E4 GREEN, so both clause cells fail without the code and both controls fail in the
other direction.

- Battle: 3233 added to YUBEL_BATTLE_IDS, which feeds both battle_indestructible and the no-battle-damage read.
  Cell E1: attacked by Bubbleman 2556 (800), 3233 survives, both LPs unchanged, then the Damage Step clause takes
  800 off the opponent and banishes 2556. 3233 does NOT reflect, unlike 3230.
- Card effects: yubel_loving_protected, consulted in destroy_zone and in native_effect_destroy_blocked. Cell E3
  survives a native destroy, E4 (plain monster, same destroy) goes to the GY.
- End of Damage Step: _loving_ds_end inflicts the battled monster's ATK and banishes it, checking both seats.
- Burn: 3233 in FUSION_SUMMON_IDS, 500 per material read from the materials actually used (fused_count written by
  _note_fusion_materials, take_fusion_check as the fallback). Never a constant, so the day the count can exceed
  two the damage is already right.

LIMITATION, in the build note as asked: **Yubel - The Loving Defender Forever currently fuses with exactly two
materials.** The engine fixes the material count before the player selects (duel_port_k `_k_fusion_swap_material`
requires fusion_materials(fid).size() == n), so "1+ Effect Monsters" cannot be expressed in this flow; the shipped
recipe is EXTRA_FUSION_RECIPES[3233] = [SPEC_YUBEL, SPEC_EFFECT] (new SPEC_YUBEL matches 3230/3231/3234 by name,
not 3232 and not 3233).

Second blocker found while measuring: the engine's fusion gate does not OFFER 3233 at all. With Polymerization 1003
face-up and 3230 + 2555 in hand, the fgate2 drive leaves a16104 = 0 and every material slot empty (FG2 settle1..9
in the log), while the same drive fuses 2559 in the next cell (E2 GREEN). So the two-material burn cell is written
and stays RED: `yubel_3233_fuse.json` E2 is the green control that proves the drive works, E1 is the cell waiting
for the gate. Next lane: the engine builds its fusion option list from the pack's own card records, so 3233 has to
become offerable there (its record's material data) before the burn can be measured through the native flow.

## HANDOVER: the one thing between the Yubel set and complete (2026-12-07)

Read these four points in order before touching 3233 again.

1. **3233 must become offerable in the engine's own fusion option list.** The clause is built and the burn is
   count-driven; nothing in the card code is missing. The card simply never appears as a fusion the player can
   pick, so the burn can never fire.
2. **That list is built from the pack's card records**, not from `EXTRA_FUSION_RECIPES`. A recipe entry only
   decides how the swap accepts a material; it does not make the engine list the Fusion in the first place.
3. **Evidence, measured:** with Polymerization 1003 face-up and the materials in hand, the `fgate2` drive on 3233
   leaves `a16104 = 0` with every material slot empty (`FG2 settle1..9` in the log), while the identical drive
   fuses 2559 in the next cell of the same fixture. Reproduce with `tests/duel_harness/yubel_3233_fuse.json`
   (E2 GREEN, E1 RED).
4. **The two-material cell is written and waiting**: `yubel_3233_fuse.json` E1 asserts 3233 on the field with
   3230 and 2555 gone to the GY and the opponent at 7000. It needs the gate, not new assertions.

What the gate probe already rules out (`tests/duel_harness/probe_3233_gate.json`, commit a482bc4e):
- It is NOT a general refusal of recipe cards. 2560 Flame Wingman - Infernal Rage and 2569 Thunder Giant - Voltic
  Thunder are both recipe-only, both spec materials, and both fuse on the same drive (GATE A, GATE B GREEN).
- It is NOT the name-based `SPEC_YUBEL` I added. 3233 was re-run with the recipe written as a plain id
  `[3230, SPEC_EFFECT]` and the gate still refused it.
So the difference is 3233 as a card: the engine has no fusion record for it, while 2560 and 2569 have one. First
step for the next lane is to compare what the pack holds for 2560/2569 against 3233 - if the port synthesizes a
record for added cards, that synthesis is where 3233 falls out.

## Flip effects that need a target: the game asks, and honours the answer (md5 2fa50034)

This closes the "flip effects that need a target must ask the player" lane, and it corrects an earlier reading.

The earlier reading was wrong for a reason worth keeping: it came from a cell that ran in the harness with the
driver's default auto_answer. ask_or_queue returns false when the display is headless (custom_duel_ops.gd:4976)
or when auto_answer != -1 (:4974), and its callers then take candidate 0 through the :3459 fallback. So a cell
that says "the game chose for the player" has to set auto_answer -1 AND run with a display; otherwise it is
measuring the harness branch, not the game. Every flip and target cell in the corpus should carry that.

540 Hane-Hane, the flip with a GDScript handler. Board: p0 z0 face-down 540, p1 z0 37 (2300 ATK), p1 z1 195
(1000 ATK). X11, auto_answer -1, one pump answering the custom list.
- The player taps the SECOND row: 195 goes to p1's hand and 37 stays on the field. GREEN, 3 asserts.
- Control, the player taps the FIRST row: 37 goes to p1's hand and 195 stays. GREEN, 3 asserts.
The two cells are mirrors, so the answer moves the monster it names and a picker that always took zone 0 would
fail one of them. 540 is effect-measured and targeting-measured.

On that board the list offers THREE rows, because the predicate takes any face-up monster in zones 0-4 on
either side and Hane-Hane's own body qualifies. The printed text is "1 monster on the field", so a Hane-Hane
can return itself and the "one legal target resolves silently" branch is only reachable with an empty opposing
field. Behaviour, not a defect.

500 Man-Eater Bug, the flip with no handler at all, same board. msg 109 is not an OK notice with nothing
behind it: the pack's own dialog table (<data>/common/db/dlg_eng.json, index 109) reads "Designate a monster
that you wish to destroy." (index 110 is the Hane-Hane text, "Designate the monster that you wish to have
returned to its owner's hand."). The box shows as type 0 with 0 buttons because designation is a board click on
a monster, not a dialog row.
- Act card_action action=1 p=0 z=0 with auto_dlg and one board click on p1 z1: 195 goes to the graveyard and
  37 stays. GREEN, 3 asserts.
- Control, the click lands on p1 z0: 37 goes to the graveyard and 195 stays. GREEN, 3 asserts.
500 is effect-measured and targeting-measured.

Harness register entry, and this is the part that will mis-grade the sweep if it is missed. Designation effects
ARE gradable in this harness, under card_action's `targets` list, which is gated on
duel.ui_target_selection_mask and was ported from the flip lane's card_action patch. They are NOT gradable
under native_flip or under the pump: those answer the dialog and then have nothing to click, so a card that is
fine reads as "nothing happened". Every designation card graded through native_flip is a false negative, and
the fix is to use the card_action route or to give native_flip a targets equivalent.

UNVERIFIED, stated as such: the function that consumes the designate click. What is measured is that the
selection mask goes 15728880 -> 0 and the destroy follows. duel_port_j.gd:156 handles 0x6d and duel_port_l.gd:150
begins a target selection with 0x6d, which is where to look, but no call chain was traced.

Evidence, all on driver md5 2fa50034 and engine image e7c4a512: flip_ask_540_pair_2fa50034.log (the 540 pair),
flip_ask_500_designate_2fa50034.log (500 with one target and with two, dialog answered, nothing destroyed),
flip_designate_pair_2fa50034.log (500 with the click on z1), flip_designate_control_2fa50034.log (the same cell
with the click on z0). Fixtures are untracked in the code worktree: probe_flip_ask.json, probe_flip_ask2.json,
probe_flip_ask3.json, probe_flip_designate.json, probe_flip_designate_b.json.

Summary line for the register: the game asks the player for a flip target and honours the answer, for a flip
with a handler (540, list) and for a flip without one (500, designate message plus board click). The defect was
never in the game; it was in the harness's headless and auto_answer branches, and in the act surfaces that
cannot drive a designate click.


## The "effect-time pick is chosen by the game" class: the census numbers are withdrawn (2026-12-07)

Three numbers went out for this class today - 52, then 15, then 6 - and all three are withdrawn. So are the
two that were already in circulation, 41 and 34: neither had a stated rule and neither is reproducible from the
tree. Nobody should re-derive any of them from the register.

The definition, amended, and this is the one to use: a card belongs to the class only when a CELL shows no
prompt while its effect resolves. A call-site grep is not the test.

Why the grep fails, measured rather than argued: 3143 Dark Factory of Mass Production calls
CustomDuelOps.choose_pile_card twice in _factory_targets (spells:142, :145), and on the live activation neither
call decides anything. Activating it with three Normal Monsters in the GY opens TWO list windows, and the rows
steer: driving row 2 then row 0 put exactly 2555 and 2557 in hand and left 2558 in the GY (GREEN). The handler's
choose_pile_card calls are existence checks whose return value is discarded, and the engine's own list picker
does the choosing.

Three separate faults produced the wrong numbers, each worth avoiding next time:
1. The helper is used two ways in this tree. `if choose_pile_card(...) >= 0:` is an existence guard, and the pick
   that follows is often ask_hand_pick / choose_pile_then / ask_pile_card. Counting calls counts guards.
   Pyramid Turtle (monsters_2:1885 guard, :1892 choose_pile_then), Apprentice Magician (:1901 guard) and
   2543 DMG Apprentice (monsters_1:436 guard, then ask_hand_pick) are all of this shape and all ask.
2. Ownership leaked across function boundaries: a helper defined after a card's arm inherited that card's id, so
   calls inside _find_in_pile, pick_hand_or_deck, _discard_chosen and the helper's own internals
   (duel_ops:5140, :5165, :5843) were attributed to cards.
3. Even a correct attribution cannot show whether the live path reaches the call. 3143 is the proof.

Measured today, and the only two things in this note that are measurements:
- 3143 asks and honours the answer. Two list windows, rows steer, GREEN, driver 2fa50034.
- 3315 Wroughtweiler asks and then DISCARDS the answer. monsters_2:1819 guards, :1820 asks with
  choose_pile_then, and the callback at :1821 ignores the index it is handed and re-calls choose_pile_card for
  the card it adds; :1824-:1827 repeat the shape for the Polymerization half. Measured: GY holding 2555 Avian,
  2557 Burstinatrix and 1003 Polymerization, list row 0 chosen (Avian), and 2557 came to hand instead. RED on
  the picked card. The control for that cell (one HERO, no list) left a prompt open and did not resolve, so
  "adds both cards" is NOT measured; only "the answer is discarded" is.

Method going forward: the 52 cards are a work queue, not a count. Each card gets one cell that drives its pick
and asserts the card by row; a card joins the class only when its cell shows no prompt. Report as cards tested
with their outcomes, never as a count of defects that have not been measured.

Related, measured the same day, and not a card defect: four RED cells from the re-author sweep were wrong cells.
1048 The Stern Mystic's cell asserts the revealed monster STAYS face-up, which the printed text rules out (the
handler reveals and returns; the board reads 37(fd) afterwards). p20_265.json puts 265's two S/T on the
controller's side and expects 7000; the text counts the OPPONENT's side, and the measured damage follows the
text (7000 with the S/T on p0, 8000 with them on p1). p20_265b.json has the correct board and the inverted
expectation, and its name states the opposite of the card. Log: probe_1048_265_2fa50034.


## 3315 Wroughtweiler: fixed, and the control now carries the second half (2026-12-07)

Fix on card-fix-fusion-hook, commit d9117ec7, rebased over 981ba412. In monsters_2's 3315 arm the
choose_pile_then callback at :1820 re-called choose_pile_card for the card it added, so the player's answer was
discarded; the same shape sat at :1824-:1827 for the Polymerization half. Both callbacks now use the index they
are handed.

Measured on driver 2fa50034, engine e7c4a512, display X11:
- Cell: 3315 face-up on p0 z0 destroyed by 37 Gaia from p1, GY 2555 Avian / 2557 Burstinatrix / 1003
  Polymerization, list row 0 chosen. Before: 2557 came to hand (RED on the picked card). After: 2555 and 1003
  come to hand and 2557 stays in the GY. GREEN, 3 asserts, 0 guards.
- Control: one Elemental HERO in the GY, so the HERO pick has a single candidate. After the fix the card adds
  that HERO and the Polymerization and the GY is left with only 3315. GREEN, 2 asserts, 0 guards. This is the
  half that was missing earlier in the day, when the control left a prompt open: "adds both cards" is now
  measured, not asserted.

Fixture: probe_3315_ask.json (untracked). Two bookkeeping traps on the way, both the same family: a cell that
declares `answers` for prompts that are list windows reports "declared answers never used" and reads RED with a
correct board, and the list windows consume `list_picks` rows, two of them here, so a single row entry leaves
the second window answered by default and raises a pump gap. Declare list_picks for every window and leave
`answers` out when the prompts are lists.

Status of the class: 3315 is the first and only MEASURED defect. It is a different shape from "the game never
asks" - it asks and throws the answer away - and the strict grep for that shape (a choose_pile_then callback that
calls choose_pile_card) found only this card, 2 sites.


## 2577 Fallen Paradise: the first card that picks for the player, measured, then fixed (2026-12-07)

Register line: at least one card in this build makes an effect-time choice with no prompt at all. 2577 Fallen
Paradise of the Sacred Beasts is the proof, and the proof is a cell: `probe_2577_red1.json` on the pre-fix build
puts three Monsters and three Spells in hand with 2624 on the deck top, declares the player's choice as Spell plus
two of the three Spells, and the board comes back with the MONSTERS in the GY, the Spells still in hand and 2624
summoned. Six board asserts red, no list window ever opened, so the declared picks were never used. The class is
no longer hypothetical; it has one measured member.

Measurement before the fix (driver 2fa50034, engine e7c4a512, display X11): the arm at spells:923-989 chose both
by rule and said so in its own comment - the first type in the order Monster, Spell, Trap with three legal cards,
hand slots from the highest index down, then face-up field zones from the lowest up; the summoned monster the
first Sacred Beast in hand, Deck, GY, then banishment. Nothing in the activation path offered the player a choice.

Fix on card-fix-fusion-hook, commit 40e0869d, over d9117ec7. Both choices are now the player's:
- The type is a list holding every type that has three legal cards (Monster, Spell, Trap in that order). One type
  with three cards is not a question and keeps the automatic route.
- Each of the three cards is its own list, built from that type's hand slots and face-up field zones with the card
  itself excluded, and rebuilt before every pick so the hand slots stay valid after a discard. Sending happens on
  the pick, so the next list sees the board after it.
- `ask_pick` already declines to ask when the list cannot be shown (CPU, replay, headless) or holds a single
  candidate; the arm then takes the first candidate, which reproduces the old rule exactly: type Monster then
  Spell then Trap, hand before field. That is why the no-pick fixture still passes.

Measured after the fix, same driver and engine:
- `probe_2577_bothpicks.json` cell 1: same board, list_picks [1,0,0] - row 1 is Spell, then row 0 of each card
  window (3143, then 1003); the third card has a single candidate left and is taken without a question. Board:
  GY 3143, 1003, 2873; hand keeps 2612, 2578, 2586; 2624 on the field. GREEN, 7 asserts, 0 guards, no pump gap.
- Cell 2, the regression: the existing no-pick fixture's board and expectation, unchanged. GREEN, 4 asserts.
- Red before, same cell, on d9117ec7 with the fix stashed: RED with 7 failure events, the three Spells in hand and
  the three Monsters in the GY. Logs: probe_2577_red_before_2fa50034, probe_2577_after_bothpicks_2fa50034.

Bookkeeping trap, new shape: a pick whose list would hold one candidate is not a window, so it takes no
`list_picks` row. Declaring four rows for this card (type plus three cards) leaves the fourth unused and the cell
reads RED on a PUMP GAP with a perfectly correct board. Declare one row per window that actually opens: here
three.


## Queue chunk: 2917 and 3067 both ask and both honour the pick (2026-12-07)

Both measured on driver 2fa50034, engine e7c4a512, display X11, on the tree at 40e0869d. Neither needed a fix;
each leaves the queue with its cell.

2917 Hidden Spellbook (traps:915-930). The arm guards with choose_pile_card and then calls choose_pile_then for
the same filter, twice: pick a Spell from the GY, move it to the Deck, then the second window for the next Spell.
Cell `probe_2917_ask.json`: set on p0's ST zone, GY holding 3143, 1003, 2873 in that order, the player picks row 2
then row 0. Board: 2873 and 3143 are back in the Deck and 1003 is left in the GY. GREEN, 3 asserts, two list
windows (row 2 of 3, then row 0 of 2). The pick is row 2 on purpose: a card that never asked would take the first
match and move 3143 and 1003, so this cell can fail. Log probe_2917_ask_2fa50034.

3067 Ray of Hope (traps:1161-1176). Same shape as 2917 with a LIGHT-monster filter (monster_attr == 1). Cell
`probe_3067_ask.json`: set on p0's ST zone, GY holding 228 Hourglass of Life, 263 Wing Egg Elf, 129 Weather
Control, the player picks row 2 then row 0. Board: 129 and 228 are back in the Deck and 263 is left in the GY.
GREEN, 3 asserts, two list windows. Log probe_3067_ask_2fa50034.

Two cards read and NOT measured, with the reason, so the queue does not look emptier than it is:
- 2856 Pharaoh's Treasure: the pick sits behind ctx["drawn_treasure"], so the drive needs a draw while the trap's
  armed flag is set. Not driven yet.
- 2766 Soul Demolition: the activator's pick of the opponent's GY monster goes through pick_pile_then and asks,
  but the second pick (this player's GY, banished by the opponent) is the OPPONENT's choice and is automatic by
  design. A cell for it would measure the CPU's choice, not the player's; it belongs with the opponent-chooses
  cards, not with this class.


## Re-baseline on the .113 cut (2026-12-07)

Base a6a2a070 "Version 0.1.0-Abdo.113" (origin/build-100), worktree /tmp/wt113, that tree's own driver
tests/duel_harness/duel_harness.gd md5 2fa50034, 11,970 lines - the same driver the branch was measured on, so the
change of base is a change of card code, not of instrument.

Instrument trap first: a fresh worktree has no .godot directory, and without the global class cache the tree will
not load at all - "Could not find type Layout in the current scope" at autoload/assets.gd:1100 and a 15 MB log of
one error per frame, zero cells. Copying the .godot directory from the working tree fixed it. A run that prints no
CELL line at all is this, not a card.

3315 is NOT already correct on .113. The arm at monsters_2:2047 still has the shape the branch fixed: the
choose_pile_then callback ignores the index it is handed (func(_wh: int)) and re-calls choose_pile_card, and the
same for the Polymerization half. Measured on a6a2a070: GY holding 2555 Avian, 2557 Burstinatrix and 1003
Polymerization, destroyed by battle, the player picks row 0 (Avian), and Burstinatrix comes to hand. RED, 2
failure events. The green reported from the ship lane is a cell whose chosen row is the row the rule produces
anyway, which is the one shape a cell for this defect cannot have. Log probe_rebaseline_113_2fa50034.

2577 does not ask on .113 either, so the defect is real in the shipping build. Measured red before any change on
a6a2a070: three Monsters and three Spells in hand, 2624 on the deck top, the player declares Spell plus two Spells,
and the MONSTERS go to the GY (6 board asserts red, no list window opened).

The fix, rebased onto the cut rather than carried from the branch: branch card-fix-113-2577 at 94d27a50, the same
change as 40e0869d applied to a6a2a070's own file. Measured on that tree: GREEN, 7 asserts, no pump gap (Spell by
row 1, then row 0 twice); the no-pick regression GREEN, 4 asserts. Log probe_2577_113_fixed_2fa50034.

Rule from here: every cell runs on a6a2a070 with that tree's driver, and a card that is already correct there
leaves the queue as "already correct in the shipping build", which is a result. Every cell picks a row the rule
would not have produced; that is what separates a measurement from a green.

Four queue entries added from another lane, not yet measured here: 2826 Gravekeeper's Guard, 2805 Jowls of Demise,
2933 Old Vindictive Magician, 3098 Crimson Ninja. What that lane measured is a yes/no "Choose the target" dialog
whose answer the card then ignores; whether the real UI offers a choice after that dialog is not established, so
one of them gets a real-UI cell before anything is fixed.


## 2870 and 2903 measured on a6a2a070: both ask and the row steers (2026-12-07)

Both are the "guards then asks" shape, both driven through on_destroyed by battle (p1's 37 Gaia kills them on p0
z0), both on the .113 cut with that tree's driver 2fa50034.

- 2870 Pyramid Turtle: deck holding 29 Zombie Warrior and 555 The Wandering Doomed. Row 1 gives 29, row 0 gives
  555, so the two rows produce different cards and the pick is the player's. GREEN both ways (2 asserts each).
- 2903 Apprentice Magician: deck holding 103 Curtain of the Dark Ones and 178 Phantom Dewan. Row 1 gives 103, row 0
  gives 178. GREEN both ways (2 asserts each).

Instrument trap, and it cost one red that blamed the card: the list's row order is not the order deck_top is
written in. deck_top [[29,555]] leaves 555 on top (the board print reads decktop=555), and the window lists the
top card first, so row 1 was 29 and my "pick 555 at row 1" cell came back RED with 29 summoned - a correct card
and a wrong cell. The pair of runs settles the mapping without needing to know the rule's preference, which is the
cheaper way to prove a row steers: run both rows and require two different cards.

Logs probe_2870_2903_row1_2fa50034 and probe_2870_2903_row0_2fa50034.


## Static scan: name lookups that can never resolve on a6a2a070 (2026-12-07)

Scope: every name_matches call in duel/**/*.gd on the .113 tree, plus the one helper that takes a name string and
passes it on (_has_faceup_name, monsters_1:3400, whose callers include "king's sarcophagus" and "shining
sarcophagus"). Each literal was resolved against both card files of that tree: cards.json (1,114 rows) and
assets/cards/extra_cards.json (817 rows). Matching is name_matches' own rule, a case-insensitive substring of the
printed English name, with the id-list literals (exodia, forbidden one, hero, obliterate, exodd) treated as
resolving through their own lists rather than through the pool.

Result: 12 distinct literals reach name_matches. Nine resolve. Three resolve to nothing, and all three are real
cards absent from the pool, not typos of cards that exist:
- "final geas" - used by 2583 Gandora-X (monsters_1:2393, the Deck search). The search can never find a card, so
  the effect never resolves and the only question the card can ask is the Yes/No after a pick that found nothing.
  Nearest pool names are Final Destiny and Final Flame, different cards.
- "hero kid" - used inside 3108 A Hero Emerges (traps:1576). The pool has Kid Guard (3288) and no Hero Kid.
- "shining sarcophagus" - used by _has_shining_sarc (monsters_1:3408), which gates 2582's activation
  (monsters_1:214), 2638's (monsters_1:815) and the indestructible-battle flag at monsters_1:2753. The pool has
  King's Sarcophagus, which resolves, and no Shining Sarcophagus, so those three gates can never be true.

So this is a missing-card class with three members, not three card-specific defects, and two of the three are
activation gates rather than picks: 2582 and 2638 cannot be activated at all on this tree.

Not covered by this scan, stated so the count is not read as complete: name comparisons that do not go through
name_matches (none found in duel/core on a grep for name_of comparisons, but the scan is literal-based), and name
lookups in code outside duel/.


## Correction and classification: the three dead name lookups are all absent cards, and one attribution was wrong (2026-12-07)

Read the printed text of each card in the .113 card data before deciding anything.

- 2583 Gandora-X: its text does contain "If this card is destroyed: You can add 1 'Final Geas' from your Deck to
  your hand." So the literal is faithful and the card it names is genuinely absent from both card files. That one
  effect of 2583 is dead; the rest of the card works.
- 2582 Gandora-G: its text requires controlling "Shining Sarcophagus" for the hand Special Summon, and again for
  the Deck summon in its second effect. The literal is faithful, the card is absent, so those two parts are dead -
  but the card can still be Normal Summoned and its destroy-and-banish effect still runs. "Cannot be activated at
  all" was too strong and is withdrawn.
- 2638 Silent Magician Zero: needs "Shining Sarcophagus" only for its Quick Effect negation. Faithful literal,
  absent card, one effect dead, the Level and ATK effects unaffected.
- "hero kid" is NOT 3108's. The lookup sits in _hero_kid_zone (traps:1573), the cost helper for Kid Guard (3288),
  whose text reads "Tribute 1 'Hero Kid'". The arm attribution in the scan (nearest preceding card label) pointed at
  3108 because the helper sits after that arm; the helper's own comment already records that no card in the pool
  carries the name. So Kid Guard is never legal, and 3108 is not involved at all.

All three literals are correct for their cards; none is a wrong name for a card that exists. The class is: three
real cards absent from the pool (Final Geas, Shining Sarcophagus, Hero Kid), each disabling a specific effect of a
card that is in the pool, and one of them (Hero Kid) disabling a card outright because it is a cost. Adding content
is the user's call, not a lane's.


## Which population each measured pick covers: new cards against original cards (2026-12-07)

The user reports that a pick from a list of NEW cards returns a different card while a pick from ORIGINAL cards
works, and the same for choosing a monster from his own Deck. So every pick cell now has to say which population
its candidates came from. On the .113 tree, ORIGINAL means present in common/db/cards.json (1,114 rows), NEW means
only in assets/cards/extra_cards.json (817 rows).

Measured with a NEW card in the list, pick honoured:
- 2917 Hidden Spellbook: 3143 Dark Factory of Mass Production (new), 1003 Polymerization (original), 2873 Dark
  Designator (new). Rows 2 then 0, both new, both went to the Deck as picked.
- 2577 Fallen Paradise: 3143 (new), 1003 (original), 2873 (new) picked and honoured.

Measured only over ORIGINAL cards, so the green does not cover the new population:
- 2870 Pyramid Turtle: 29 Zombie Warrior, 555 The Wandering Doomed.
- 2903 Apprentice Magician: 103 Curtain of the Dark Ones, 178 Phantom Dewan.
- 3067 Ray of Hope: 228 Hourglass of Life, 263 Wing Egg Elf, 129 Weather Control.

Measured with NEW cards and the pick NOT honoured: 3315 Wroughtweiler, list 2555 Avian and 2557 Burstinatrix
(both new) plus 1003 (original).

So on the new-card population this lane has two honoured picks, both of them GY moves (GY to Deck, GY to GY), and
no honoured DECK SEARCH over new cards - which is the exact shape the user describes. Three of the five "asks and
honours" results are original-only and must be labelled that way wherever they are quoted.


## A Deck search over two NEW cards honours the pick (2026-12-07)

The user's report is that a Deck search over new cards returns a different new card of the same category, while
original cards work. Tested directly with the drive already proven on this card, changing only the population:
2870 Pyramid Turtle, destroyed by battle, deck holding 2678 Vampire Lord and 2713 Patrician of Darkness - both
NEW cards, both Zombies with DEF <= 2000, the same filter that honoured two original zombies an hour earlier.

- Row 0 gives 2713 (the top card), row 1 gives 2678. GREEN both ways, 2 asserts each.
- So on this card, a Deck search over new cards is the player's choice, and the pick is honoured.

That does not clear the user's report; it narrows it. His case is Sonic Bird picking one of the NEW ritual spells,
and that card's search is a different filter and a different arm. The next cell is Sonic Bird itself with two new
Ritual Spells in the Deck and the same row pair.

Log probe_2870_newpair_2fa50034.


## 2626 Reactor Slime: the missing tokens survive the game's own hand-action route (2026-12-07)

The earlier red came from the injected Core summon route, which has manufactured defects before, so the question was
whether it survives an honest summon. It does, on the strongest route this driver has short of a screen tap.

Cell probe_2626_hand.json on a6a2a070: 2626 in the hand, act kind core_hand_action, action 0 (Normal Summon), which
is the game's own hand-action handler f53a400 - the same entry the UI reaches after the menu pick - not the
injection. The harness printed the menu mask for that card: mask=0x11, normal=true, set=true, ss=false, so the
summon really was offered and taken. Board after: field { 0: "2626@500" }, hand one card lighter, no tokens. Zones
1 and 2 hold nothing, so "expected p0.field.1 == 1923, got 0" stands.

Route notes for whoever picks this up: st_native has no normal-summon op (its ops are set/activate/hand_activate/
attack/destroy/discard/end_phase/next_turn/...), card_action is a FIELD card-menu dispatch only (it reads the zone
word, so a hand card reads idx=0 and the act does nothing), and core_hand_action is the hand route, with action 0 =
Normal Summon, 4 = Set, 10/11 = Special Summon.

What is still missing before this is a product finding rather than a strong lead: a true screen tap on the hand
card in a real duel. Log probe_2626_hand_2fa50034.
