# Pre-code tree for 3212 Spirit of Neos (red-before tree)

/tmp/red3212 is a worktree at 11d32c5e with
duel/core/custom_effects_monsters_2.gd reverted to the version at 18da5c8b.
That removes the attack-trigger branch (the only measured contribution of 11d32c5e).
Check: 9 occurrences of "3212" in that file against the tip's 17.

Rebuild if /tmp is gone:
  git worktree add /tmp/red3212 11d32c5e
  cd /tmp/red3212
  git checkout 18da5c8b -- Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/duel/core/custom_effects_monsters_2.gd
  cp <tip>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/hero_inert8.json \
     /tmp/red3212/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/hero_inert8.json

Measured there under X11 (display=X11, headless_prompt_cells=0), --data=/tmp/data/data:
  3212 ignition cell        GREEN  -> the ignition effect was already working at 18da5c8b;
                                      the ignition cell has no valid red-before and is not
                                      evidence for any commit.
  3212 attack cell          RED    with PUMP GAP "1 of 1 declared answers were never used"
                                      -> valid red-before for the attack trigger in 11d32c5e.
  3212 attack control       GREEN
  (the 3212 ignition control is GREEN on both trees)

The earlier RED on the ignition cell came from a headless run (headless_prompt_cells=1).
A headless run cannot certify a cell that opens a player prompt.
