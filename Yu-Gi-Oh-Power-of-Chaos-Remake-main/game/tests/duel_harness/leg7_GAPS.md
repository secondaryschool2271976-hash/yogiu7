# leg7 named gaps (driver 086eba6e00fb76f4702ea1aa92b6037a, offline yugi)

- custom_effects_monsters_2.gd IDS never contained 3506-3512 (an earlier replace matched nothing). 3511 was added and measured.
  3507-3510 and 3512 are still NOT in that list. No effect of theirs that needs a field ignition or trigger through the
  monsters_2 dispatch has ever been reachable. The 3512 clauses add their IDS entry when they are done and measured.
  3506 is not part of this batch and was not touched. It is in the same state. Six cards sit outside the list: 3506, 3507, 3508, 3509, 3510, 3512.
  One batch fix for the IDS owner, not done from this lane.
- 3513 cells: the act path leaves engine dialog msg 204 (2 buttons) open and the set Trap still reads face-down after it
  resolves. The cells declare allow_open_prompt for that and assert only effect outcomes. Two real attacks per Battle Phase
  are not driven; max_attacks is asserted through the zone flag the engine reads.
- kaiba, joey and online arms are not run.
- 2551 and 2616 (Fang arm): cells leg7_green_f.json are green on 0ecf7d3 and on the branch, so they measure existing behavior (nothing in the Fang route was changed for them) and are not discriminators of any change. Only the offline yugi Fang arm is covered.
- 3512 (Timaeus): reachable WITHOUT an IDS entry, because monsters_2 handles() also returns true for ids in CONTACT_FUSION_RECIPES and 3512 is there.
  No IDS patch was made for it. The unaffected clause, the ATK/DEF copy and the destroyed-by-battle summon were measured on that dispatch.
- 3512 unaffected: only destruction by effect is blocked (destroy_zone). Banish, bounce, control change, stat changes and other effects on it are not covered and not measured.
- 3512 destroyed-by-battle cells drive the destroyed hook directly (steps op ondestroyed), not a played battle. First-list options of the three-Knight pick are not asserted (the harness checks only the last prompt); the second list is. The third Knight is auto-picked (single candidate).
- 3512 ATK/DEF copy is driven by the damagecalc step, not a played battle. "Your choice if tied" cannot change the value (ATK is the same), so no choice is asked.
- 3512 and 3513 once-per-battle cell uses the 3513 activation step; the same msg 204 dialog is declared open there.
- Arms (driver 086eba6e, run at the end of the session on the branch tip, same cell files, no edits):
  * kaiba (--game=kaiba, engine image 16d25423): every cell of leg7_green_a..i GREEN (a,b,c,d,e,f,g,h,i). Red twins were NOT re-run on kaiba, so kaiba greens have no same-board red and are not discriminator evidence for that arm.
  * joey (--game=joey): only leg7_green_d was tried. The two 3511 Fang cells GREEN. The two 3511 ignition cells are RED for a harness reason the driver prints itself: Joey does not translate S/T field entries or face-down/defense entries from `field` (jst/jst_up needed), and the pick never opened. That is a fixture/translation gap, not a verdict on the card. Files a, b, c, e, f, g, h, i were not run on joey (their fixtures use S/T entries, set Traps or steps flows that need Joey-space rewrites). Named gap.
  * online: not run for any card.
- Separation note for 3512 cell h2: the ATK 3400 line isolates the once-per-battle gate; the DEF lines fail on the old code because DEF was never set. Two causes, separated.
- Kaiba red twins (driver 086eba6e, --game=kaiba, same cell files, trees as on yugi):
  * d on 0ecf7d3: Fang-with-939 RED, ignition-monster RED, ignition-trap RED, Fang-refused GREEN (guard). Discriminate on kaiba.
  * h on 13125ab3 (before the DEF/gate change): copy-and-undo RED, once-per-battle gate RED. Discriminate on kaiba.
  * i on f7576889 (before the destroyed-by-battle hook): summon RED, declined RED (unused-answer guard only), effect-destroyed GREEN (guard). The summon cell discriminates on kaiba.
  * Basis for the other kaiba greens (a, b, c, e, f, g): behaviour-holds only; their red twins were not re-run on kaiba.
  * Joey: not run beyond file d, per the lead: Joey-space rewrite is its own pass with its own red twins. Named gap per card: 3507, 3508, 3509, 3510, 3512, 3513, 2551, 2616, 2676. 3511: Fang measured, ignition gap (Joey does not translate S/T or face-down/defense entries from `field`, jst/jst_up needed, picker never opened).
  * online: not run.
