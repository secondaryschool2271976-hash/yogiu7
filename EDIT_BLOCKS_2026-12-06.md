# Fixture edit blocks, 2026-12-06 evening (measured, with md5s)

Measured on a tree at 48eab53 (driver md5 086eba6e00fb76f4702ea1aa92b6037a, 11,854 lines), --game=joey, --control, one cell per run, 420s cap (about 8s per frame on a 1-CPU box, so the 55s cap times out at about f6; a timeout is a budget, not a verdict). Logs kept on the measuring box as /tmp/sl_<file>_<i>-<i>_cap420.log.

## Ojama six: battle never ran before the edit (unmeasured in both directions)
ojama_plain_joey.json cells 1,2,4,5 and ojama_plain_joey_dlg.json cells 0,1: added turn_hi 2 and ui_target true (plain_joey frames 200 -> 40), claims flipped p0<->p1 to the declared owner. All six GREEN: last JB f29, asserted=4, controls 4/4 caught, EXIT 0.
md5: ojama_plain_joey.json 68ee036a98df10e740e845be367e3ee2, ojama_plain_joey_dlg.json 7332fd9034acdbfca7f7aa6912905f40.
The four ojama_joey_battle repairs are a judged-file repair which changes no review-table count.

## wr3315_joey.json cell 0 (new file on this branch)
Four claim keys re-keyed p0 -> p1. GREEN, asserted=4, controls 4/4, EXIT 0. md5 0646dbddcafa1f818db3c90be9b954e8.
Non-vacuous: p1.hand.has:2555 and p1.hand.has:1003 (failed before the re-key). The two grave:false keys passed vacuously before (p0 never held the cards); as p1 claims they discriminate.

## p-key block (9 cells; block md5 d49199fed5b6dd57388fff0248994a43)
Eight claims sit above the declaration (declaration p0, claim p1 -> p0), one below (zd5 #1, p0 -> p1, that file's own control).
GREEN: ss_mrs_joey #0 (asserted 9), #4 (4); ss_tribute_full_field_joey #2 (2), #3 (2); zd5 #0-#3 (1 each). zd5 #1 control still discriminates (controls=1 caught=1).
md5: ss_mrs_joey.json 0b7324ef18412c831fe4385580a4dd29 (applied on this branch's version of the file, which differs from the 48eab53 version by one line; measured on the 48eab53 version, md5 960fb8f5c626f4bfdfef5b34e49af665, so this branch's copy is the same two edits but unmeasured as a file), ss_tribute_full_field_joey.json 19778c1bc4c02206f23cd938e9844593, zd5.json 1ebbe5f9e0fc67c803ad0c01c46a81b5.

## ss_tribute_full_field_joey2.json #0 (Fushioh Richie 2833): the p-key was in the act, not the claim
After the claim re-key to p0 the cell FAILED: expected p0.field.0 == 2833, got 2884. Card data (assets/cards/extra_cards.json, internal_id 2833; custom_effects_monsters_2.gd lines 362-366 and 388-392): Richie cannot be Normal Summoned or Set, and is Special Summoned only by Tributing a "Great Dezard" (2884) that has dezard_kills >= 2. So 2833 is the right claim. The fixture's act zflag set dezard_kills on p1 z0 while the Dezard is placed on p0 zone 0 (pre-migration p one player over), so the condition was never met, no menu was offered (menu_before=0x0, recorded cmds 0) and the board did not change.
Fix: act.zflag p 1 -> 0. Cell #0 GREEN after the fix (2833 in zone 0, 2884 in GY), controls 1/1.
Control added as cell #1: same board with dezard_kills 1, claims p0.field.0 == 2884 and p0.hand.has:2833. GREEN, asserted=2, controls 2/2. The claim of #0 was not changed to match the board.
md5 ss_tribute_full_field_joey2.json 870ba08ffd532f75140aabf2c5453d0e.
