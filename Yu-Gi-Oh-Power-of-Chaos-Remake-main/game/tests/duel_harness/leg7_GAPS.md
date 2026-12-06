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
