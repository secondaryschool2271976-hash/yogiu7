# Rig notes - 2026-12-06 - harness-audit lane

## HOW TO PUSH FROM A TASK SANDBOX (house method - two lanes hit this dead end tonight)
1. `tools vault list` -> the item "GitHub token yogiu7" has sandbox_access true.
2. `tools vault write-file --key password --name "GitHub token yogiu7" --return-channel none`
   writes it to /home/sandbox/.vault/github-token-yogiu7-87748d/password (0600). It prints the path only.
3. Use it for ONE command, via a throwaway helper that reads the file:
   printf '#!/bin/sh\ncase "$1" in\n get) printf "username=x-access-token\\npassword=%%s\\n" "$(cat PATH)";;\n *) exit 0;;\nesac\n' > /tmp/.gc.sh && chmod 700 /tmp/.gc.sh
   git -c credential.helper=/tmp/.gc.sh push origin <commit>:refs/heads/<branch>
4. Delete the helper AND the token file immediately: `rm -f /tmp/.gc.sh PATH`. The vault directory goes empty.
Never in the remote URL, never in .git/config, never a persistent credential helper, never in a message.
If the push is rejected as behind, re-read the tip with `git ls-remote origin refs/heads/<branch>`, fetch that
exact sha, rebuild the commit on it, and push again. Do not force-push.

## Canonical instrument (reproducible)
branch `harness-canonical-b89abfae`, tip d84f285cca80a1b25b295010df343d6238988ba9,
driver `game/tests/duel_harness/duel_harness.gd` md5 b89abfaed710a0947741495741ffe529, 12014 lines.

## GREEN: ui runner coordinate fix (measured, real clicks)
Defect: both ui runners passed design-space geometry straight into `Input.parse_input_event`, so every click
landed off-target. Measured: the p0 hand is (319,555) in design space while the window is 959 px tall, so the
click landed mid-board; `--card=77` summoned nothing, and no log on this box had ever printed `LIST PATH`.
Fix: one `_vp()` conversion inside `_mouse`, the choke point for `_click`, `_rclick`, `_list_tap` and the
target-zone tap. Also `--expect_zone0=<id>`: the runner now states what p0's zone 0 must hold and exits 1 when
it does not, so it can fail. Patch `ui_runners_coord_fix.patch` md5 b7f92fdcc84d675ab3dbe07eb14a9ab7;
applied to canonical it yields ui_kitab.gd c57542734e8dfe8434023f8711656491, ui_ritual.gd 2d354a403e038255b4b9a4c2bbb3c922.
Evidence: `--card=77` -> field z0:77A@1700/1150. List cell 3137, GY [81,3133]: `LIST entries [81, 3133]`;
`--list_row=0` -> 81 on field / 3133 in GY, `--list_row=1` -> 3133 on field / 81 in GY. Red-on-purpose control,
same board, only the claim changed: `--expect_zone0=81` -> "RUNNER VERDICT PASS", rc 0; `--expect_zone0=3133`
-> "RUNNER VERDICT FAIL", rc 1.

## HELD PATCH: p_core v3 (the Core player route)
`p_core_route_v3.patch` md5 c8cf03100dccbacdbcbf1aceb216c600, 159 lines, applies to 1942f62. Not on any branch.
It drives the hand-menu summon path only; spell activation and set are NOT covered. 2669, 2625 and 2627 were
measured on it only through the harness's synthetic press ("ROUTE tap=3 inject=0"), i.e. the route certifying
itself; they need re-driving through a real click with the fixed runner before they count.

## PRODUCT FINDING: custom Traps are never offered from a set card
`duel_port_m.gd:1193` asks the custom layer `can_activate(..., {})` with an EMPTY ctx, so a custom trap whose
condition reads summon data (`custom_effects_traps.gd:55-56`) always answers false: mask 0, never offered.
Discriminator, same board and route: Bottomless Trap Hole (2521) never fires; Trap Hole (1002), an original
card whose mask comes from the engine's own branch, fires and destroys the summon.
Also withdrawn: the "Set this turn so the engine refuses it" inference - the armed bit (zone+0x8f bit 1) was
already 1 before any write (before=0x3).

## Register
- An unknown act key in a fixture ("check_in_handler") is charged as an undeclared guard instead of being
  refused at pre-flight: a silent guard where a refusal belongs.
