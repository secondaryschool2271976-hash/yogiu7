# Rig notes - 2026-12-06 - harness-audit lane

## RULE: say WHERE you probed
When a card reads as "not offered", state where you probed. Inside the card's own window is a finding; outside
it, the probe can only read zero and it is not evidence. Written down because a mask claim of mine was inference
wearing measured clothes and cost a relay.

## HOW TO PUSH FROM A TASK SANDBOX (house method)
1. tools vault list -> "GitHub token yogiu7" has sandbox_access true.
2. tools vault write-file --key password --name "GitHub token yogiu7" --return-channel none -> writes
   /home/sandbox/.vault/github-token-yogiu7-87748d/password (0600); prints the path only.
3. One command, via a throwaway helper that reads the file; git -c credential.helper=/tmp/.gc.sh push origin <commit>:refs/heads/reference
4. rm -f /tmp/.gc.sh and the token file. Never in the remote URL, .git/config, a persistent helper, or a message.
Rejected as behind -> re-read the tip with ls-remote, fetch that exact sha, rebuild on it, push. No force.

## Canonical instrument (reproducible)
branch harness-canonical-b89abfae, tip d84f285cca80a1b25b295010df343d6238988ba9,
driver game/tests/duel_harness/duel_harness.gd md5 b89abfaed710a0947741495741ffe529, 12014 lines.

## GREEN: ui runner coordinate fix (real clicks)
Both runners passed design-space geometry into Input.parse_input_event, so every click landed off-target: the
p0 hand is (319,555) in design space while the window is 959 px tall. Fix: one _vp() conversion inside _mouse
(choke point for _click, _rclick, _list_tap, target taps) plus --expect_zone0=<id> so the runner can fail.
Patch ui_runners_coord_fix.patch md5 b7f92fdcc84d675ab3dbe07eb14a9ab7 -> ui_kitab.gd
c57542734e8dfe8434023f8711656491, ui_ritual.gd 2d354a403e038255b4b9a4c2bbb3c922.
Evidence: --card=77 -> field z0:77A@1700/1150. 3137 with GY [81,3133]: LIST entries [81, 3133];
--list_row=0 -> 81 on field / 3133 in GY; --list_row=1 -> 3133 on field / 81 in GY.
Red-on-purpose: same board, --expect_zone0=81 -> "RUNNER VERDICT PASS" rc 0; --expect_zone0=3133 ->
"RUNNER VERDICT FAIL" rc 1.


## GREEN: ui_ritual with the fixed runner (real clicks)
ui_ritual --card=669 --hand_p=669,363,82,82 --mats=82,82 -> RIT VERDICT PASS expect_zone0=363
expect_gy=[82, 82, 669] gy_seen=[82, 82, 669], rc 0. The ritual ran through real clicks end to end with the
coordinate fix in place, so the fix is proven on BOTH runners, not inferred from one.

## GREEN: watchdog VOID verdict (both runners)
A ui run that hung printed nothing, so rc=124 was indistinguishable from a slow run. Both runners now arm a
watchdog (_wd_left, --watchdog=<seconds>, default 95) and print RUNNER VERDICT VOID (timeout): last step = ...
plus a state line, then exit 124. Verified on the 2932 cell that hangs.

## FINDING (measured 2x2): a custom Trap does not activate from a set zone; an original Trap does
All four cells declare the trap {"card": <id>, "zone": 5, "c": 1} (face down, confirmed by the harness's own
FIELD CHECK ... up=false (c=1)), summoner Axe Raider 77 from the hand:
- 2521 Bottomless (custom), core_hand_action (inject): RED - face-down, spent nothing, 77 alive
- 2521 Bottomless (custom), p_core (tap): RED - same
- 1002 Trap Hole (original), core_hand_action (inject): GREEN - activated, 77 destroyed, 1002 in p1 GY
- 1002 Trap Hole (original), p_core (tap): GREEN - same
Route is eliminated as the variable; the card is the only variable left.
Fixtures: probe_bth3.json md5 58da0d87cecda5fc6aad5a4e66f2ff3b, probe_bth4.json md5
076d793f76328e5c11c740503ffb7ead (check_in_handler removed, re-run clean: BTH RED guards=0, 1002 GREEN),
probe_bth5.json md5 db2b46d96b1b5c4328d430fa590a1d1d.
The mechanism (duel_port_m.gd:1193 asking the custom layer with an empty ctx) is INFERENCE with no measurement
behind it and is withdrawn as evidence. Class size: the traps lane's count of 39 custom traps gated on ctx event
data is CODE-READ, not measured - keep it apart from the four verdicts above.

## HELD PATCH: p_core v3 (Core player route)
p_core_route_v3.patch md5 c8cf03100dccbacdbcbf1aceb216c600, 159 lines, applies to 1942f62. Hand-menu summon
path only; spell activation and set are NOT covered. 2669/2625/2627 were measured only through the route's own
synthetic press (ROUTE tap=3 inject=0) and need re-driving through a real click before they count.

## Register
- An unknown act key in a fixture ("check_in_handler") is charged as an undeclared guard instead of being
  refused at pre-flight: a silent guard where a refusal belongs.
