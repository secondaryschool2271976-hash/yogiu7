# The instrument gap list

What every measurement instrument in this rig ACTUALLY reads, what it is being used to CLAIM, and the gap between the
two. Kept by the instrument lane. Read it before you trust a verdict, and add an entry when you find a reader that
answers a question one step away from the one a cell is asking.

Every entry names the tree it was read at. A line without a tree is a line about a tree that no longer exists.

**Read at** `release/1.4.1` tip `0183873c933ca2ad1daff41e665e03ea8504f982`, 2026-12-11 14:14 EET.
`duel_harness.gd` 18,315 lines md5 `32948d83bd254a39dcabe9cf5a8cbdec` | `README.md` 3,030 lines md5
`2796ca7bf87e576fd41b6baa9b170a83` | `custom_duel_ops.gd` 7,962 lines md5 `5bdd62aae5cafcef2a00e534f53a92f4` |
`ui_walk.gd` 477 lines md5 `c253361f1995e5db4b9a6a3cc9d859a4` | `ui_driver.gd` 702 lines md5
`fa1e3b092f557200e99842ecf031ab42` | `net_client.gd` 2,308 lines md5 `47ad132ea009f0721e49364cfddc731e` |
`net_duel_probe.gd` 136 lines md5 `f886dcf66c8b2c9c74ae6eabaa18bab9` | `scene_rig.gd` 210 lines md5
`7dc3ddcd4f84cd6ba0a551da2ce33020` | `build_missing_frame_packs.sh` 532 lines md5
`e74790940ef4a2a371404eb512f9aea2`.

---

## 1. The reader table `_query()` - duel_harness.gd:13265-13704, 76 keys

READS: live engine memory and duel state at the instant the expect is evaluated, which is after the act finished.
CLAIMED: "the deck top / the hand / the zone / the counter looks like X at the moment the card resolved."
GAP: every key is a snapshot taken after the fact and nothing timestamps a read against the event it describes, so
"what was on top of the deck when this effect resolved" is not expressible. That is why a lane reached for the next
turn's draw as a proxy and produced a confident wrong verdict. A better accessor cannot fix it; an event-time capture
can. This is the root of the worst measurement error of 2026-12-10.

## 2. Deck and pile readers - custom_duel_ops.gd:1000, :1401, :1422, :1429, :1435; harness :13568, :13569, :13575

READS: a per-player count byte, a u32 at a computed pile address, the low 12 bits as a card INDEX, then
`cards.id_of(idx) & 0xffff` as an ID.
CLAIMED: "the top of the deck is card N", "there is no card there".
GAP: 0 is both "nothing in this slot" and a real card id - Blue-Eyes is internal_id 0 (row 816; 2000 is a second
Blue-Eyes row at 817), and `deckat` also answered 0 past the end of the deck. Presence segments (`p0.decktop.present`,
`p0.deckat.<i>.present`, `p0.top.present`, `p0.field.<zone>.present`) now answer occupancy from `pile_count` /
`zone_idx` and cannot be confused by any id. 1,028 fixture expects still assert 0 on an id reader; the trailer's
`ambiguous_zero=N` counts how many id reads answered 0 in a run, which is the size of the sweep that has not happened.
Also: only the id comes back, never the index, so two copies of a card in different slots are indistinguishable.

## 3. The box readers - four objects, two files

READS: (a) `ui_walk.gd:132` `dlg()` reads `duel.dialog_open`, the engine dict, which is EMPTY while a drawn box is on
screen (Polymerization, measured 2026-12-10); (b) `ui_walk.gd:402` `box_text_full()` reads the drawn node
`_dialog_box._text` plus its Label children and returns text, lines, labels, present - the only reader that answers
what a player sees; (c) `duel_harness.gd:11612` `_dlg_pack_text(msg)` reads the pack's `common/db/dlg_<lang>.json` at
index msg - the sentence for a message id, not proof that id is the window on screen; (d) `duel_harness.gd:11668`
`_window_sig()` reads identity only (dlg msg+type, list loc+mode).
CLAIMED: "the box said X", "the window under test stayed open", "the cell answered window N".
GAP: the four are not interchangeable and a log line used to print "literal='...'" without saying which object it came
from. `_dlg_text(duel, msg)` / `_dlg_say()` and the `reader` field on `box_text_full()` now name the reader
(2026-12-11). A first-line read is still possible through `box_rects()`, which returns one entry per Label: use
`box_text_full().text` or `.lines`.

## 4. The frame-time probe - DOES NOT EXIST

READS: nothing. No `frame_time`, `frame_ms` or `ftime` key in the harness. The only FPS reads in the game are
`scene_rig.gd:45` (one startup sample) and `replay_viewer.gd:1302` (the replay viewer's own overlay, not reachable from
a cell). `tests/ui_driver/fps_overlay_*.json` count Labels named "fps": a presence check with no time in it.
CLAIMED: 592ms vs 320ms per card, and 20.60 / 19.91 / 20.42ms averages, given to the user on 2026-12-10.
GAP: withdrawn. A search of all 323 remote branches (every object path across every ref) finds zero paths containing
"frametime": the probe a previous lane reported committing never reached the remote. README:3006 describes the sample
it expects (1200 frames, warm 90) as if a file implements it. Do not write a new probe to re-derive the old numbers: a
new probe measures a different build.

## 5. The render arm - ui_driver.gd:321-323 (`shot`), harness `--probe_shot`

READS: the viewport's pixels at that frame, saved as a png.
CLAIMED: "the layout fits", "the badge is on the card", "the text is readable".
GAP: it produces an artifact, not a verdict. A step that counts a shot as evidence is green on "a png exists". A visual
claim needs a named reader (who looked, at which file, and what they saw) or a numeric assertion on the same step.

## 6. The online two-client rig - run_online_pair.sh, net_client.gd, net_duel_probe.gd, online_regression.sh

READS: each client's own sim, printed into its own log; the `done:` line prints that client's view of field, hand and
GY for both players.
CLAIMED: "both clients agree", "the response resolved over the relay".
GAP: agreement is a human comparing two logs; nothing in the rig compares them, and the host-driven path is documented
as stalling about half the time (README:752). A cell reading one log proves that client's sim.

## 7. The verdict machinery - assertions/guards/failures, expect_fail, mutant, role:"control", red_witness

READS: the cell's declared expects against the reader values, plus counters.
CLAIMED: "GREEN means the claim held."
GAP: green is a statement about the expect list, not about the thing under test. An `expect_fail` control lands in
judged_passed and the trailer prints `control=off controls=0`, so a census cannot tell a control from a card that
passed (README:2222-2232). `role: "control"` is the fix and it is opt-in per cell. A static claim needs
`allow_static_expect` AND `static_expect_mutant` naming a twin that declared `expect_fail` AND `mutant` and whose own
checks failed (:3023-3029, :3130).

## 8. The act-kind registry - `_check_act_kind_known`, :611-641

READS: the harness's own source, regexed for two literal dispatch patterns (`act_kind == "x"` and
`str(act.get("kind","w")) == "x"`).
CLAIMED: "this act kind is handled."
GAP: coverage is by pattern, not by execution. No false guard exists today: all 114 names in `ACT_KINDS` match the two
patterns and no branch exists outside `ACT_KINDS`. But the file already dispatches a third way (`!=` at :5189, a local
var at :1458 compared at :1494/:1525) and the registry cannot see those, so a kind dispatched only that way would be
charged UNKNOWN ACT KIND, and a kind whose branch is dead would still read as handled.

## 9. The preflight vocabulary - `_pf_load_vocabulary`, :1059+

READS: the same two regexes plus `ACT_KINDS` and `LOC`, and it decides which kinds reach the prelude by comparing a
dispatch site's byte offset against the literal marker `var cid: int = _id(act["card"])`.
CLAIMED: "this cell's card checks were preflighted."
GAP: the marker is a string; edit that line and the preflight silently narrows to the generic activate path, printing a
note instead of failing. Its expect-reader vocabulary is `LOC` only, so a typo'd reader name cannot be caught there.

## 10. The census and corpus greps - CORPUS_AUDIT_RANKED.tsv, CARD_AUDIT_CLASS_A.md, the sweep docs

READS: source text for card ids and names.
CLAIMED: coverage, "this card's effect is implemented".
GAP: a source hit is a mention, not a clause site; the README names four false-positive classes at :2748. A census
number is a count of mentions.

## 11. The README and the data pack are part of the instrument

GAP: README:182 still tells lanes the reader table is "line 11897 to 12277 ... harness md5
9aab984aa6af7084890b59eb0cc6c96d, 16,358 lines". Today `_query` is 13265-13704 in 18,315 lines, md5
`32948d83bd254a39dcabe9cf5a8cbdec`. README:757 said card id 0 "is treated as no card by scenarios; use 2000 for
Blue-Eyes" - 2000 does land on Blue-Eyes, so that advice named the wrong problem (see entry 2); corrected 2026-12-11.
Pack counts are dated facts: `extra_cards.json` in this tree holds 891 rows; `cards.json` lives inside
`bundled_data.pck` and was not counted here.

## 12. The run precondition: THERE IS NO PACK IN THE REPOSITORY

READS: the harness takes `--data=DIR`, a directory holding `yugi/`, `kaiba/`, `joey/` and `common/`.
CLAIMED: a cell's verdict is reproducible by anyone who checks out the tree.
GAP: `git ls-files | grep -i pck` is empty. The ship lane runs on `/tmp/dataext/data`, a 313MB extracted tree created
on 2026-12-09 from `/downloads/YU_GI_OH_DATA.pck` (307,552,788 bytes), and an untracked `game/bundled_data.pck` of the
same size exists only in that worktree - nobody can say how it got there. So A CLEAN CHECKOUT CANNOT RUN THIS HARNESS
WITHOUT A STEP NOBODY HAS WRITTEN DOWN, which is why lanes measure on boxes nobody else can reproduce. The harness does
name the pack on every run line (`== PACK card_id.bin md5=... path=...`, and `md5=MISSING` when it is absent), so the
check is loud; what is missing is the pack.

## 13. The act boundary is not the window boundary

READS: `_note_prompt` (:12051) records every window that opens, of any kind and any type; `_resolve_accusations`
(:12119) pays a window only with a credit whose signature matches exactly, and refuses the cell (R-AA) otherwise.
CLAIMED: "the choice this cell measures is a player's."
GAP: a window that opens AFTER the act's frames is treated exactly like one inside the act. If nothing declared was
credited to it, the cell is REFUSED for a window it never had the means to answer inside the act. A scenario-level
`dlg_ans` reaches such a window through the end-of-cell pump (credit site :13151); an act-level one does not. Measured
shape: 3927 Amethyst Cat and the reference fixture zz_anki_3248_direct refuse for this reason - not yet run by this
lane, so the guard/fixture question is open, not settled.
