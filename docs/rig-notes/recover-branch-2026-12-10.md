# recover/missed-landings-2026-12-10: what this branch is, and why it is safe

Parked branch, cut off 08cf7fe0. Not merged, not fast-forwarded, not on release/1.4.1. Pushed so
the work survives the sandbox, nothing more.

## The four picks

| pick | commit | content |
|---|---|---|
| 1 | 7bd6f93f | 935c6699 - HUD timer off the LP display |
| 2 | fd9ca924 | d4100304 - its two probes (anim_trace_probe, online_hud_probe) |
| 3 | 73dc0505 | d17c9d96 - fade gate in duel_presentation.gd |
| 4 | 211d9e59 | e3e43ee3 - Ojama Country switch answered in the engine value, duel_port_c.gd +22 |

## The gate, and its state

The condition for merging this branch is the timer pair for picks 1 and 2, two clients over the
local relay with the timer HUD live. It has NOT been run, and it cannot be run from this tree:
online_hud_probe.gd is single-client (no role, relay, codefile or host_online/join_online path), and
the only two-client driver in the tree, net_client.tscn through run_online_pair.sh, has no turn-timer
or HUD path. The headless unit test tests/online_turn_timer_test.gd passes 19/19 at 211d9e59 AND at
1689bcb3, and it exists at 08cf7fe0, so it does not measure the picks and is not the gate.

The branch stays parked until the duel-timer lane hands over the driver, command line, fixtures and
relay launch line from the pair it ran at 05:07 on 2026-12-10. That pair is not in the repo.

## Why pick 4 is safe, and why no revert is needed

Pick 4 makes 7700dba5 ("monster panel: read the ATK/DEF the duel resolves on, not the printed pair")
correct rather than wrong.

Before pick 4: the panel reads the switched pair while battle resolves the printed pair. That is a
live disagreement on the line right now, 7700dba5 being an ancestor of 08cf7fe0.

After pick 4: both read the switched pair, so the merge closes a display defect that exists today and
needs no revert.

There is a local-only commit bd2a71d9 in a scratch worktree (/tmp/yogiu7, on a stale local
release/1.4.1 based on 47a5f2d4) titled Revert "duel: show the Ojama Country ATK/DEF switch on the
monster panel". It reverts 7700dba5 only, custom_ojama.gd -10 and duel_card_stats.gd +4/-14, and it
touches none of pick 4's files. Its own message names as the real fix exactly what pick 4 does: put
the switch into the engine value that both panel and battle read. It was written at 02:21:48 before
pick 4 was available on that line.

**It is not to be applied, by anyone.** It is the diagnosis that motivates pick 4, not a reversal of
it. A reader who finds it sitting unmerged in a dead worktree should read this paragraph rather than
re-derive the argument.

## Ojama Country player-path measurement (measured by the player-path lane, not by this branch)

Ojama Country face up, Ojama Yellow in attack position, X-Head Cannon printed 1550/1200 attacking it:
damage was exactly 1550, which is printed attacker minus printed defender at 0. The swapped pairs give
200, 550 and 1200, so only the printed pair matches. That measurement is what established that the
engine, not the panel, was the place to fix it. It is recorded here because the commit that carries it
sits in an unmerged local worktree; it goes into NOTES.md beside the switch fix at merge time.
