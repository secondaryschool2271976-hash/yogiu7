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

## How to prove a fix whose subject is what a line SAYS

A run is the mutant arm. When a fix changes what a log line reports and nothing about what the run decides, a mutant
patch is the wrong instrument: run the same fixture on the same tip twice, once before the change and once after, and
quote both lines side by side. The before-run IS the must-fail arm - it prints the empty field the fix exists for - and
it costs the same 25 seconds the fixture costs anyway. A green cannot validate this class of fix, because the fix must
not move a single verdict: the evidence is the two lines and an unmoved refusal count beside them.
Measured on the accusation line, 2026-12-11: zz_anki_3248_direct printed `msg 223 literal ''` before, and
`msg 223 literal='This monster can attack to your opponent's LP directly. Would you like to do so?'
(reader=pack:dlg_<lang>.json[223])` after, with R-AA:2 and the asserted counts identical on both sides. The same fixture
also proves the negative: the CHOICE line a previous commit had fixed never printed in that run at all, which is how a
landed fix was found to have missed its own subject.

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
GAP: `git ls-files | grep -i pck` is empty, and it must be: `duel_mem.gd:11` says `common/duel/yugi_image.bin` is
Konami's and does not go in the repository, and `core/android_content_pack.gd:66-74` validates a USER-IMPORTED pack that
has to carry `data/common/duel/yugi_image.bin`, `data/inventory.json` and `data/common/db/cards.json`. So the pack is a
user import by design and no release will ever carry it - the 313MB `/tmp/dataext/data` tree the ship lane runs on was
extracted from one, and an untracked `game/bundled_data.pck` of the same size exists only in that worktree.
THE STEP IS WRITTEN DOWN, IN THE LAUNCHER: `scenes/launcher/content_setup.gd:54-55` (same constant at
`scenes/launcher/android_content_setup.gd:19`) is the stable address a player uses -
`https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file` - and the comment above it says why it is a page
and not a URL: the `download*.mediafire.com` link behind it is signed and expires, so the launcher opens it in the
browser instead of fetching it itself. Fetching the page and following the link is the route a player takes, not a
workaround: 307,552,788 bytes, seconds, and it contains the three files the importer requires.
So a clean checkout CAN run this harness, in five minutes, by that route. What it cannot do is run it without the
import, and the harness says so loudly on every run line (`== PACK card_id.bin md5=... path=...`, and `md5=MISSING` when
it is absent). Corrected 2026-12-11: an earlier cut of this entry called the step unwritten, which was true of the
documentation and false of the launcher.

## 13. The act boundary is not the window boundary

READS: `_note_prompt` (:12051) records every window that opens, of any kind and any type; `_resolve_accusations`
(:12119) pays a window only with a credit whose signature matches exactly, and refuses the cell (R-AA) otherwise.
CLAIMED: "the choice this cell measures is a player's."
GAP: a window that opens AFTER the act's frames is treated exactly like one inside the act. If nothing declared was
credited to it, the cell is REFUSED for a window it never had the means to answer inside the act. A scenario-level
`dlg_ans` reaches such a window through the end-of-cell pump (credit site :13151); an act-level one does not. Measured
shape: 3927 Amethyst Cat and the reference fixture zz_anki_3248_direct refuse for this reason - not yet run by this
lane, so the guard/fixture question is open, not settled.

## 14. The `hand_activate` step - it writes the activation input, it does not dispatch the action

READS: the seq (and st_native) `hand_activate` step writes the engine's hand-activation input directly and then drives
frames: the phase byte at `0xa133f2`, the mask from `f570450`, action 3 into `0xa13408`, loc 11 into `0xa1340f`, the hand
index into `0xa13410`, the card index into `0xa13404`, then it pumps whatever window opens
(`duel_harness.gd:11273-11301`; the step's own log line is `SEQ hand_activate card=<id> p=<n> mask=0x<hex>
activate_bit=<bool> | <state>`).
CLAIMED: "this card activates from the hand", i.e. a player-path activation.
GAP: it bypasses action dispatch. The engine's own handler for card action `0x80` carries a gate the harness never
consults - `duel_port_k.gd:535`: `0x80: if f552e00(e) == 0: return 0` - so a cell built on `hand_activate` tests the
handler, not the game. `f552e00` is defined twice in the tree (`duel_decl.gd:1758`, `duel_port_h.gd:1016`), which is its
own reason to be careful about which one a claim is about.
Two consequences, both of which make a green say something narrower than its name:
- A CELL CAN SHOW AN ILLEGAL ACTION SUCCEEDING. 1003 Polymerization with a pair the engine would refuse activates and is
  sent to the GY on the harness path, because the gate that would have refused it is never asked.
- A CELL CAN SHOW A LEGAL ACTION SUCCEEDING WHILE THE GATE IS BROKEN IN THE OTHER DIRECTION. The same run shows
  `f552e00` returning 0 on a legal board, so the gate itself may be wrong; a green here cannot see that, and neither can
  a red.
Found by the HERO lane, 2026-12-11. Not run by this lane. The fix is not a harness change: a cell that claims a player
path has to reach the dispatch path (`core_hand_action` with `action` 0) rather than the input write.

## 15. A mandatory pick cannot be answered, and the harness REOPENS it instead of taking a default

READS: a custom text list closes through `_close_list_like_window` (`duel_harness.gd:15922-15927`), which selects a ROW
only when the open window's mode is 1 - `if stp.has("list_pick") and int(duel.list_open.get("mode", 0)) == 1:
duel.f4073a0(int(stp["list_pick"]))` - and otherwise passes `list_ans` to `duel.list_close()` and nothing else.
CLAIMED: "this cell answered the pick, so the card's cost was paid and the effect resolved."
GAP: a custom text list is not mode 1, so a row can never be selected on it. Card 2737's cost builds one row per
multiple of 100 and calls `ask_pick`; closing it with no declared row does not take row 0, it REOPENS, and it reopened
484 times in one run. Declaring `list_ans` 19 alone produced 488 failure events. So every card whose cost is a
mandatory pick is unmeasurable through this path, and the shape of the failure is that the card looks like it did
nothing - which is the same face a genuinely broken card shows.
Measured by the field spell lane on a real pack, 2026-12-11. Not run by this lane. The reader is the finding: the mode
check is the reason a declaration cannot land, and until it is understood a red on such a card names the instrument.

## 16. The 2710 exemplar cell cannot produce a verdict on any tree, and cells copied from it inherit that

READS: a cell's own declarations, at cell end, through `_resolve_accusations` (`duel_harness.gd:12119`) and the R-AA
refusal it sets.
CLAIMED: "this cell measured card 2710" (and, for anything copied from it, "this cell measured <its card>").
GAP: the exemplar is refused R-AA at `43118d23` both with and without patch `7bd5bf65`, and refused again on
`tmp-1.4.8-test` at `596a7511`. The cause is the exemplar's own declaration, not card 2710, so the refusal is stable
across trees and does not move when the card's code moves. An unknown number of corpus cells that were copied from it
are therefore unmeasurable for a reason that has nothing to do with the cards they name, and the count is not known -
the corpus lane has been asked for it.
Measured by the field spell lane, 2026-12-11. Not run by this lane. The entry stays until the count exists, because
"some number of cells are unmeasurable" is not a number, and this file does not hold claims it cannot date or size.

## 17. The board is not frozen between setup and the act: the engine gets up to 4000 frames to act first

READS: the setup applies the fixture (`duel.apply_scenario(...)`, `duel_harness.gd:4041`) and then immediately idles -
`_idle(duel, 4000)` at `:4045`, `_idle` at `:11897`, `run_until_idle` at `duel/core/duel.gd:352`, which calls `frame()`
in a loop, and `frame()` (`duel.gd:361`) calls `_place_scenario_field()` (`:372`) and then the engine's command loop. So
the fixture hands the engine up to 4000 frames with the AI free to act.
CLAIMED: "the board the fixture declares is the board the act measures."
GAP: it is not. The AI acts inside that window, so the board can drift before the act starts - a pre-Set legal trap on
the CPU's side is a card the CPU may choose to use, and a cell that pre-Sets one is measuring the CPU's play rather than
its own act. The harness's own "FIELD ENTRY LOST AT SETUP" guard already names its own drift when it fires.
CONSEQUENCE: any fixture that pre-Sets a legal trap, or anything else the CPU will choose to use, on the CPU's side is
exposed. Measured by the field spell lane on a real pack (harness md5 `3ea270823e658477acb04f7c03ef5d33`, whose line
numbers are ~4 lines off this tree's - re-read, do not trust the number): 3107 Blasting the Ruins face-down in p1 zone 5
LANDS with 25, 28 or 29 cards in p1's grave, and RESOLVES DURING SETUP at 30 and 31 - `p0.lp` drops to 5000 and 3107 is
in p1's grave before the act runs. The same card face-down in p0's zone 5 lands at every count, so the actor is the CPU.
A frame trace on a throwaway build put the 3000 damage at setup frame 162, engine on turn 1 phase 0.
Not fixed, and not this lane's to fix: the fix is a frozen setup, which needs a decision about what the engine is allowed
to do between placement and act. The corpus lane has been asked for the blast radius - how many fixtures pre-Set
something legal on the CPU's side. That count is what turns this from a mechanism into a number, and until it exists the
entry stays unsized on purpose.

## 18. `boost` does not move battle damage - a key the harness accepts that the damage formula never reads

READS: the scenario key `boost` (`duel_harness.gd:18378-18384`) applies a stat modifier through
`CustomDuelOps.add_stat_mod(...)` and sets a `boost_test` flag on the zone, then prints `BOOST side=... p=... z=...
atk=...`. The engine's own battle-damage routine is `f54cf50` (`duel/core/duel_port_g.gd:425`), which reads the engine's
memory and issues engine ops and has no call into that custom store.
CLAIMED: "this attacker hits for X+3000, so this card's damage clause resolves the way its text says."
GAP: the boost lands in the custom layer and the damage formula reads the engine's own ATK, so the applied damage is the
printed ATK. Measured twice on the same board by the card additions lane: 373 Gate Guardian (printed 3750, DARK)
attacking 795 Garnecia (2400) with `boost` +3000 declared dealt 1350 BOTH TIMES - the printed 3750 - with `side: "b"` and
with `side: "a"`. A cell built on this key asserts a number the engine never produces.
CONSEQUENCE: 2580 Five-Headed Dragon needs an attacker over 5000 ATK, the pool's highest is 4500, and the one seed that
could manufacture one does not move damage - so the card is unmeasurable by this route. The instrument change is to make
`boost` land where the damage formula reads ATK, not to add a card.
A FALSE FROM THIS KEY IS A STATEMENT ABOUT THE INSTRUMENT AND NEVER ABOUT THE PRODUCT. Not fixed.

## 19. The activation route only drives cards with a custom arm, and there is no coin hook

READS: the product's custom menu entry is gated at `duel/core/duel_port_m.gd:1101-1104`:
`if CustomCardEffects.handles(raw_id) and CustomCardEffects.can_activate(...): return 1` and `return 0` otherwise. So the
route the harness drives exists only for cards with a custom handler.
CLAIMED: "this card cannot activate here", read as a fact about the card.
GAP: a card whose effect is the engine's own has no custom arm, so the gate answers 0 for it and the harness cannot reach
it at all. Measured by the card additions lane: 15 Time Wizard across phases 1, 3 and 4 and four seeds reads
`can_activate` false everywhere, which says nothing about the product and everything about the instrument. 1243 Ancient
Lamp and 1529 are the same class. This is the mirror of entry 14: there a cell proves the handler and not that a player
can reach it; here a card with no handler cannot be reached at all.
SECOND HALF - NO COIN HOOK: the harness has no RNG hook, so a card whose effect branches on a coin flip cannot be
measured by one run. It needs the branch injected, or N runs recorded as a distribution. A single branch recorded as the
card's rule is not a measurement, and that lane was right to refuse it.
A FALSE FROM THESE KEYS IS A STATEMENT ABOUT THE INSTRUMENT AND NEVER ABOUT THE PRODUCT. Not fixed.

## 20. Two acts in sequence: the step loop can express them and cannot answer the first one's window

READS: `p16_steps` (`duel_harness.gd:9373` on tip d755b68b, harness md5 87a63c179e35991ba8970a0c626e140 / 18,824
lines) and its step dispatch: `activate` at :9397, `attack` at :9876 (added 2026-12-09 as "the same declaration the
st_native attack op makes, reachable from p16_steps"), and an unknown-op refusal at :9951. There is NO `next_turn` step
inside `p16_steps`; `next_turn` lives in another act's step list at :10748.
CLAIMED: "this card's clause, whose condition is an earlier event in the same turn, resolves."
GAP: THE OPS ARE NOT MISSING - THE ANSWER IS. `p16_steps` can express attack-then-activate, and it cannot answer the
window the attack opens inside the step loop. Measured by the card lane in two runs: the attack step ran and stopped on a
prompt left open at scenario end (type 1, msg 230, two buttons, default -1); with `answers` [1,1] one answer was consumed
at CELL END and the second went unused, and `p1.lp` was unchanged. So this is the same after-the-act pump seam as entry
13: the step loop drives frames and does not pump the windows those frames open, and a declared answer only reaches the
window at the end of the cell, by which time the step that needed it has already been judged.
TWO FACES, ONE SEAM. The step loop is not the only place a window opens inside an act and is answerable only after it:
- THE ATTACK CONFIRM, an ENGINE window opened by an attack step: p16_steps, msg 230, two buttons, default -1, answered
  only at cell end (measured above).
- THE ZONE PICK, a CARD-EFFECT window opened by a card body during its own act: 3928's Eagle body calls
  `CustomDuelOps.choose_zone_then` (`duel/core/custom_duel_ops.gd:5358`), the pick opens a window (msg -1, title
  "Crystal Beast to the top of the Deck"), and the harness books it AUTO-ANSWERED - the declared answer never reaches it
  inside the act, and the cell refuses R-AA. Measured by the card lane, 2026-12-11.
CONSEQUENCE: any clause conditioned on "something happened earlier this turn" needs two acts where the first act's
window is answered inside the step loop, and A CARD WHOSE CLAUSE REQUIRES A PICK DURING ITS OWN RESOLUTION CANNOT BE
PROVEN BY THIS RIG. That is a class of card, not one card: 3930 Emerald Tortoise is the attack-confirm instance and 3928
is the zone-pick instance. The card lane reverted 3930 rather than ship a cell for a route that does not answer, which
was right. Not built, not fixed.
IF THIS IS THE SAME PUMP as the after-the-act pump the corpus lane is already carrying for the pile case, then ONE fix
covers both faces - which is the reason not to build a second mechanism for either.
CORRECTION 2026-12-11: the first cut of this entry cited :10682 and :10863 as `p16_steps` ops. Both are inside
`can_attack_probe`, which starts at :10405. The substance stood and the example did not; the numbers above are re-read on
tip d755b68b and the entry now names the function before the line.

## 21. A refusal gives its charges back on purpose - read `refused_dropped`, not `failure_events`

READS: at verdict time `_sc_done(...)` (`duel_harness.gd:13679`) is called with `failures > f0` and increments
`_sc_failed`; the refusal block (`:3407`) then computes
`_refused_dropped = (failures - fail_before) + (guard_failures - guard_before)` and resets `failures = fail_before`, and
the `== CELL` line prints the given-back count as `refused_dropped+N` (`:3497`).
CLAIMED (by a reader counting verdicts): "failure_events=0 means nothing failed in this run."
GAP: IT DOES NOT. A cell that is refused for one reason gives back every charge it had already earned, including a real
mismatch. Measured by the corpus lane on a HERO 35 probe: a charged `can_activate` mismatch inside a cell that is then
refused reads FAILED with `failed_scenarios=1` but `failure_events=0`, and the only evidence is `refused_dropped=N` on
the cell line beside the `!!` lines above it.
THIS IS A READING RULE, NOT A DEFECT: the give-back is deliberate, so a refusal does not charge a card for the
instrument's own failure. The consequence for every lane is that greens and reds counted off `failure_events` alone can
miss a real mismatch in any cell refused for an unrelated reason - read `refused_dropped` and the `!!` lines.

## 22. `lane_base_gate.py` has no verdict for a new file, and three different faults print one string

READS: `game/tools/lane_base_gate.py`, given `--base` and `--paths`.
CLAIMED: "this result was measured on a tree the build contains."
GAP: A FILE THAT IS ABSENT AT THE BASE IS NOT A DIFFERENCE. Measured on 2026-12-11 against base
`0183873c933ca2ad1daff41e665e03ea8504f982`: `--paths Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/
INSTRUMENT_GAPS.md` (a file this lane added today, so legitimately absent at the base) prints
`DIFFERS (absent -> absent)` and the verdict `MEASURED ON A TREE THE BUILD DOES NOT CONTAIN`. A new file wants its own
verdict - added, gate clean, and a note that the base cannot be compared.
WORSE, THE PATH TRAP PRINTS THE SAME STRING: the same run with the GAME-relative path `tests/duel_harness/
duel_harness.gd` - a file that exists at both ends - also prints `DIFFERS (absent -> absent)`. So a lane cannot tell "my
path is wrong" from "this file is new": the two faults are indistinguishable in the output, and the gate's own advice
("re-measure on the tip, or name the other tree") is wrong for both.
AND A THIRD MEANING COLLAPSES IN TOO: with no `--tip`, the gate compares against its own default tip
(`origin/tmp-1.4.8-test` at `596a7511` in this run) and prints `GATE NOT-ANCESTOR` with the same verdict, which is a true
statement about a different question - whether the base is on the release line at all. Three faults, one verdict string,
and only one of them is about the file.
Related, already documented and worth restating here: repo-relative paths are required (game-relative gives a false
DIFFERS), and passing the tip as its own base prints ANCESTOR / all IDENTICAL / MEASURED ON THE RELEASE TREE, which is
true and says less than it looks.
This one is a defect, not a reading rule.

## 23. A refusal exits nonzero while failing nothing - rc is not a verdict

READS: the run's exit code, the `== FILE END` line and the `== EXIT` lines.
CLAIMED: "exit 1 means a claim failed."
GAP: A REFUSAL EXITS NONZERO AND FAILS NOTHING. Reproduced by this lane on tip
`b0e7e07c7acf55a5cc4472dab8bb8eda91ddc87c` (harness md5 `73cccd745704a29b4121c4f949c14402` / 18,980 lines, pack
card_id.bin `00129527721aa4f71e1d8e5e519029f9`), running `bf_3088_3062_summon.json` under xvfb: `rc=1`,
`FILE END ... declared=2 executed=2 failed_scenarios=1 unmeasured=0 ... refused_by_rule=R-UA:1`, and
`EXIT NONZERO FROM REFUSED CELLS: refused=1, judged claims failed=0`. The 3062 cell is refused because it declares 1
answer and 0 picks and opened NO window at all (`windows=0`), so the declaration was never read by anything - R-UA, with
R-DU on the declaration.
CONSEQUENCE: a nonzero exit with `failed_scenarios=1` and a refusal in `refused_by_rule` means "a cell was refused", not
"a claim failed". Anyone summarising rc as pass/fail reports a refusal as a defect. It is the mirror of entry 21: there a
real charge is released and disappears from `failure_events`; here the release surfaces as a nonzero exit that looks like
a failure.
ALSO MEASURED, same file, same tip: IN HEADLESS the same fixture refuses BOTH cells for a different reason - "declares 2
cell(s) that need a player answer and this run has no display (DisplayServer=headless)" - and exits 2. So the exit code
AND the reason both depend on the display mode, and a lane comparing its rc with another lane's is comparing two
different questions.
THE REPORTING RULE THIS MAKES, and it is not only about this fixture: "the file is red" is an incomplete statement. A
lane that reports a verdict without saying which display mode it ran in has not said which question it asked, and two
lanes comparing numbers from different modes are comparing different fixtures. Say the mode on the same line as the
verdict, beside the sha and the md5 - `xvfb` or `--headless` - the same way the pack and the harness identity go there.

## 24. A green that carries `pump_at_end+1` was answered by the pump, not by the act - attribution, not staleness

READS: the `pump_at_end` count on the `== CELL` line (`duel_harness.gd:3497`) and the `auto_answer` key.
CLAIMED: "this cell measured the card's effect."
GAP: an optional ("you can") clause leaves its window open at scenario end and the cell reads RED with the window named;
`auto_answer: -1` plus `answers: [1]` is the shape that answers it, and the pump then reports the answer as consumed at
cell end rather than inside the act - which prints as `pump_at_end+1` on an otherwise green cell. THE CORRECTED RULE (2026-12-12): the `+1` reports ATTRIBUTION, NOT STALENESS. `_check_expect` calls `_pump_choices`
(:15558) BEFORE it reads the expects, and the pump idles the engine while answering, so the board a cell asserts after
that line is settled - a claim about the RESULTING BOARD is sound and the `+1` does not weaken it. What it does tell you
is that the ACT did not answer the window: the step loop's only in-loop answer is designate-only (`_answer` :11542,
inside `if dwin and _designate_fed >= 2 ...`), so every non-designate window is answered by the post-loop pump by
construction. A claim about what the card did inside its own resolution needs that distinction; a claim about the board
does not.
THE EARLIER READING - that such a green is "measuring its aftermath at least partly", and that quoting it without the
`+1` quotes more than was measured - WAS WRONG, and it is recorded here so nobody re-derives it. It was corrected by
measurement, engine primitives lane, unpatched tree at harness md5 `599b33e0919047b3454b3ed22c20ecb4`: its SANCT_ATTACK
arm prints `P1 lp=8000` before the pump, carries `pump_at_end+1`, still asserts `p1.lp 7500`, and reads GREEN. The
consequence is visible; the flag changed nothing about the verdict.

## 25. A card file that fails to compile runs as a file whose every effect silently does nothing

READS: the `== CELL` verdict, the `!! UNUSED DECLARATION` line, and - the one that mattered - the size of the log.
CLAIMED: five different things in one evening, listed at the bottom. All five were about the wrong object.
MEASURED: a three-argument `raw_id(duel, p, 0)` inside a clause is a PARSE ERROR, not a read. The engine says so
once, at the top of a 242,316-line log:

    SCRIPT ERROR: Parse Error: Too many arguments for "raw_id()" call. Expected at most 2 but received 3.
    SCRIPT ERROR: Compile Error: Failed to compile depended scripts.        (31 times)
    SCRIPT ERROR: Invalid call. Nonexistent function 'on_continuous_enforce' in base 'GDScript'.   (22,006 times)

With that line in the file, every effect in custom_effects_monsters_2.gd does nothing for the whole run, and the
harness reports it as a card that does not work: `2 of 2 declared answers were never used`, no window, no verdict.
Log sizes, which is how this should have been caught hours earlier: a clean run is 99 lines with 0 parse errors; the
broken run is 242,316 lines with 1 parse error and 22,017 nonexistent-function errors.
WHAT THE MATRIX BELOW ACTUALLY MEASURED: every variant that summoned was a file that COMPILED, and every variant that
did not was a file that did not. The accessor was never the variable.

| Variant inside the branch | Compiled | Clause summons |
|---------------------------|----------|----------------|
| nothing (control) | yes | 2 of 2 |
| grave count, grave single entry, grave walk, hand read, deck read | yes | 2 of 2 each |
| `zone_idx(duel, p, 0)` (2 args) | yes | 2 of 2 |
| `raw_id(duel, p, 0)` (3 args - a parse error) | NO | 0 of 2 |
| `raw_id` over five zones (3 args each) | NO | 0 of 2 |

THE DEFECT IS NOT THAT ERRORS ARE INVISIBLE. The engine printed the parse error 22,006 times and the harness read
240 KB of its own log and reported `declared answers never used`. A tool designed to report what happened ignored the
loudest thing in its own output. That is the same shape as a false green, pointed the other way.
FIXED, both measured 2026-12-11: the harness now enumerates res://duel/core at startup, checks each script with
`(sc as GDScript).can_instantiate()` - a null check does NOT catch a script with a parse error, it still loads as an
object - and refuses the whole run with exit 3 and zero cells, naming the file once. Clean tree: no refusal, cells
unchanged. Broken tree: `!! DEAD SCRIPT(S) - 1 file(s) in res://duel/core do not load: res://duel/core/
custom_effects_monsters_2.gd`, zero cells. The scan is deliberately not recursive: loading every script under
res://duel hung the harness past its 100s timeout.
WHAT IT COSTS A LANE: every lane that ever inserted an instrument with the wrong arity has been reading a dead file,
and it is not hypothetical - it happened five times in one evening here and produced four wrong versions of this
entry. Before trusting a "the card does nothing" observation, check the log SIZE and grep for Parse Error.
FIVE VERSIONS, kept because the history is why the sixth can be trusted: (1) "a print before the window stops the
window" - wrong, a bare print is harmless. (2) "the outcome varies between runs of an unchanged file" - wrong, the
file was not unchanged. (3) "the author's predicate fix broke the clause" - wrong, the fix alone summons in 2 of 2.
(4) "reading the grave pile stops the clause" - wrong, every pile read is harmless. (5) "one `raw_id` call stops the
clause" - wrong, `raw_id` with three arguments does not compile, and the call never happened at all. Versions one to
four came from bisecting the feature and the instrument together; the fifth and sixth from bisecting the instrument
itself. The rule: when a cell changes behaviour under instrumentation, bisect the instrument before the feature, and
read the log's size before its verdict.
STILL UNEXPLAINED: on the same board and step shape, changing only the second pump answer from `[1,0]` to `[1,1]`
produced the summon in three runs and no dialog in three others. No mechanism is known.

## 26. The harness knows "nobody declared an answer" from "the wrong window was answered", and the report a lane reads does not

READS: `== REFUSED [R-AA] <cell> :: declared answers=0, consumed dlg=1 list=0 :: the dlg window was answered by the
ENGINE` and `refused_dropped+N` on the `== CELL` line.
CLAIMED: "this cell's R-AA refusal means nobody declared an answer for the window under test."
GAP: two different defects print the same refusal. A cell that declared nothing and a cell whose declared answer landed
on ANOTHER window both end on that string; only the log line `!! ANSWER SPENT ON ANOTHER WINDOW` separates them, and a log
line is not a verdict. At md5 361faf50, 19,023 lines, the `== CELL` line (`:3497`) carried `refused_dropped` and no
wrong-window count, the census line (`:3638`) had no field for it, and `_wrong_window_charged` (`:286`) was incremented at
`:12666` and printed nowhere. Measured with `zz_anki_3248_direct.json` on that md5: the CLAIM cell prints both the `!!`
line and the R-AA refusal and reads `refused_dropped+1`; its own CONTROL cell in the same file is refused R-AA with the
identical string, prints no `!!` line, and reads `refused_dropped+0`. That is the whole of the visible difference, and
`refused_dropped` moves for any other refused cell too, so it is not a discriminator.
ALSO MEASURED IN THE SAME READING: one counter carried two defects. `_wrong_window_charged` was incremented at both
`:12666` (answer spent on another window) and `:12706` (`!! CREDITED BUT STILL OPEN`, where the credit named a window that
was still open at cell end), and those two have different repairs - move the declaration, versus answer the re-ask. A
single number could not tell a lane which one it had.
THE RULE: an instrument that knows a distinction and does not print it is indistinguishable from one that does not know
it. Before repairing an R-AA refusal, grep the run for `ANSWER SPENT ON ANOTHER WINDOW`: if that line is there, the
declaration exists and is aimed at the wrong window, and adding another answer fixes nothing.
STATE OF THE FIX, IN THE TREE as of 68f53958: `wrong_window+N` and `credit_still_open+N` on the `== CELL` line,
`wrong_window=N` and `credit_still_open=N` on the census, the two charges counted apart. Proven with a mutant arm rather
than by reading the code: with the credit increment forced in the wrong-window block, the same fixture printed
`wrong_window+1 credit_still_open+1` on the claim cell and `wrong_window=1 credit_still_open=1` in the census while the
control cell stayed `+0` - so both fields are wired to the counters, not to a constant. Re-run on the landed tree
without the mutant, `zz_anki_3248_direct.json` prints `wrong_window+1 credit_still_open+0` on the claim cell and
`wrong_window=1 credit_still_open=0` in the census, which is the same wiring measured on the tree itself.

## 27. Setup enters a phase before the act, so an effect whose window is the FIRST entry into that phase is unmeasurable - and the instrument refuses it rather than passing it

READS: the board at the first step of the act, and the `== CELL` verdict.
CLAIMED: "this cell measured what card 731 does when its trigger fires."
GAP: `apply_scenario` is followed by `_idle(duel, 4000)` (duel_harness.gd:4122, and a second at :4294 after the pile
work), and those are the engine's own frames: it enters and leaves the Standby phase inside them. So an effect whose
window is THE FIRST ENTRY INTO A PHASE DURING SETUP has already resolved before the act begins. Measured by the FLIP
lane, 2026-12-11, on 731: the field read `{}` with the card already in the graveyard at the first step.
THE LINE NUMBERS WERE CORRECTED AT LANDING, and the correction came from a check that FAILED rather than from a re-read:
the lane cited :4111 and :4283 from a tree where an insertion above both had already moved them; at this tip they are
:4122 and :4294, both verified here, and `field-entry-lost-at-setup-s` is the string `_guard_raise(...)` prints (:4346).
THE CONDITION IS NARROW AND IT IS WRITTEN IN THE HARNESS: the scenario setup runs ONE Standby pass before the act, so a
standby cell's expected value is (base + setup pass) + one pass per `standby_tick`. An effect that COUNTS passes is
therefore measurable - the lane measured 82's per-Standby growth (1800 -> 2000) by counting, with a control, on the same
board family - and only an effect that depends on the FIRST entry is not. One confirmed member: 731. The same lane's
2898, 3059, 3065, 265, 2967, 170, 3069, 82's flip half and 540's seven routes all run through acts that never depend on
the first entry.
IT IS DETECTABLE, NOT SILENT: the guard `field-entry-lost-at-setup-s` refuses the cell by name, so this gap cannot
produce a pass - it produces a refusal with a reason. That is why the honest end state is "unmeasurable without a
hold-at-act flag, detectable, and rare" rather than an open row.
FEASIBILITY, answered: a bounded-idle key is one line at each call site, `sc.get("setup_idle_frames", 4000)`, and it
does NOT fix the class - it turns one missing capability into a per-cell frame number no author can derive, because the
distance between a readable board and the first phase entry is a property of the engine's frame schedule on that board,
not of the card. A cell that guesses it may be measuring a moment it does not name. The class-level fix needs the engine
to expose a stop at a phase boundary, which this harness has no route to today.
IF THE LIST GROWS, THE SEARCH IS: "act kind whose effect runs on a phase the setup pass enters". Nobody has run it. The
list is one deep by inspection, not by exhaustion, and it should be read that way.
THIS ENTRY GOT SMALLER WHEN IT WAS CHECKED, and that is worth recording rather than tidying away: its first cut called
the gap a class of unmeasurable cards, the check found one confirmed member, and a gap entry that shrinks under
inspection is the kind that makes the rest of this file credible.

## A STATIC EXPECTATION IS WITNESSED BY A MUTANT THE HARNESS CHECKS, AND AN ABSENCE BY A STRING IT NEVER LOOKS UP

READS: `allow_static_expect`, `static_expect_mutant`, and the per-cell witness record `_cell_mutant_red` /
`_cell_mutant_keys`; and, one branch over, `absence` and `red_witness`.
CLAIMED: "an arm whose expectation equals the unmodified value is a measurement, because a mutation on the same board
turns it red."
GAP: not in the mechanism - it is already the right shape and it already refuses in the right bucket. The gap is in how
far it reaches, and in one witness it never checks.

WHAT IS ENFORCED, measured at 7673eb1d. The rule lives at duel_harness.gd:3136-3203 and fires only when all of these
hold: the cell has at least one cell-level `expect` (`_ex_n > 0`), EVERY one of them already held its value before the
act (`_no_delta_keys.size() == _ex_n`), NO step-level expect moved (`_step_moved == 0`), nothing failed, and the cell is
not already unmeasured. Then `allow_static_expect` (a bool, or a list that must cover every no-delta key) is required,
and `static_expect_mutant` must name a twin that (a) exists, (b) ran EARLIER in the same file, (c) went red, and (d)
went red on at least one key this arm asserts (:3158-3174). All three failures - no twin named, twin never ran, twin
passed - land in UNMEASURED with the `== STATIC EXPECT UNWITNESSED` line, never green and never red (:3175-3182). The
(d) check is the parent ruling of 2026-12-11 and it is the one that makes the rule mean something: a twin that died on
an attack step while all three asserted keys still held went red for a reason unrelated to the claim.

BOUNDARY 1, AND IT IS THE ONE THAT SILENTLY MANUFACTURES COVERAGE: the rule is attached to the NO-DELTA guard, not to
the word "static". A cell with one moving step-level expect is outside it entirely - it prints `.. STEP DELTA: N
step-level expect(s) moved during the act`, and the same line declares the cell-level keys that coincide with the
opening board "backed by that measurement" (:3147). That is an inference, not a witness: a step that moved says nothing
about a DIFFERENT key that did not move. So the route to a green with no mutant at all is to give a static arm one
step-level expect that moves, and the harness prints a sentence that reads like a justification for it.

BOUNDARY 2, THE UNCHECKED WITNESS - CLOSED by `harness-witness-resolved.patch` (md5 981dd9c5). As it stood at
7673eb1d, the absence branch took a witness as a STRING and never resolved it: `red_witness` was read once (:3188),
stored (:3193) and printed in the verdict (:3488), and compared to no cell, run or file. So the price of the ABSENCE
bucket was a non-empty string. The patch resolves it against the cells that already ran in this file - exact name, then
the cell sharing the witness's leading label, since 6 of the corpus's 12 absence cells write a sentence rather than a
name - and an unresolvable name is UNMEASURED with the name in the output. IT FOUND ONE IMMEDIATELY: `bf_3209_gy.json`
names `3209 C2 RED-BEFORE` and that file contains `3209 C2 CONTROL` and no such cell, so a bucket was being granted on a
witness that does not exist. Measured after the patch on `bf_3618_gy.json`: 3/3 cells, rc=0, and the ABSENCE line names
the cell it resolved to. RESIDUAL, and it is written into the printed line so a reader cannot miss it: the patch proves
the witness EXISTS and RAN, not that it went red, because there is no per-cell verdict record to consult. A record of
which cells went red is the next patch; until then that line is not a redness check.

BOUNDARY 3, THE WITNESS RECORD GATED ON THE KEY RATHER THAN ON A MUTATION THAT APPLIED - CLOSED by the same patch.
Measured at 7673eb1d with a two-cell fixture written for the purpose (`witness_proof.json`): W1 declares
`expect_fail: true` with `"mutant": true`, W2 is a static arm naming W1. W1 printed `!! MUTANT DECLARED BUT NOT AN
OBJECT ... nothing was mutated` and then read GREEN, control-ok, failure_events+0; W2 read UNMEASURED with "twin 'W1'
went RED, but not on any key this cell asserts: it failed only non-expect checks". So the shape was not merely a
misattributed reason: A CELL THAT MUTATED NOTHING WAS CERTIFIED AS A PASSING CONTROL while being recorded internally as
a witness that went red, and the second hid the first. Cause: `_apply_mutant` raised a plain failure, `expect_fail`
absorbs failures, and `_cell_mutant_red[name] = got_check > 0` ran on `sc.has("mutant")`, which is true for a boolean.
The patch makes a mutation that cannot apply a GUARD (`mutant-declared-but-not-an-object`, `mutant-with-no-writes`,
`mutant-changed-nothing`), which no expect_fail can absorb, and gates the witness record on a write having actually
applied. Same two cells after: W1 reads BROKEN CONTROL with `!! WITNESS NOT RECORDED`, W2 reads UNMEASURED with "no
mutation control that went RED before it in this file". The gate is "a mutation happened", not "the value has the right
type", because `"mutant": {}` passes a type check and mutates nothing.

BOUNDARY 1 IS THE ONE THAT IS STILL OPEN, and it is the route that silently manufactures coverage. The rule is attached
to the NO-DELTA guard, not to the word "static": a cell with one moving step-level expect is outside it entirely, prints
`.. STEP DELTA`, and the same line declares the cell-level keys which coincide with the opening board "backed by that
measurement" (:3147). A step that moved says nothing about a DIFFERENT key that did not move. OPINION, offered as an
opinion and not as a decision: do not try to settle which keys a step delta may back. Require the arm to NAME the step
expect that backs each cell-level key it claims, the way it names its mutant - a delta you can point at, rather than a
delta that exists somewhere in the cell. If naming is too much, the cheap version is that a step delta backs only a key
in the same pile family, and every other no-delta key stays UNMEASURED.

ONE CORRECTION TO THE REPORT THAT PRODUCED THIS ENTRY, recorded because the file's value is that it says what the
instrument does and not what a lane expected: a control cell whose act names a card that is not on the board does not
stop quietly at setup. It prints `!! card N is declared at loc 'field' but sits in no zone of P0 and no act.z names
one: the act would run against zone -1 and its red would blame the card`, raises the guard `card-d-is-declared-at-loc`
and fails the cell (:6527-6533). That is a RED with a name, which is the right shape; it costs a run, not a
measurement.

WHAT THIS ENTRY WOULD LOOK LIKE CLOSED: (1) the `typeof` clause above, so a witness record can only come from an
applied mutation; (2) `red_witness` resolved like `static_expect_mutant`; (3) the STEP DELTA line stops claiming the
no-delta keys are "backed by" a step that measured something else, and either requires a mutant for them or says
plainly that they are not witnessed. None of the three is a new capability - each is a check the harness already knows
how to make, applied to the branch next door.

ALL LINE NUMBERS ABOVE WERE READ AT TREE 7673eb1d, HARNESS MD5 6eaacef5, 19,040 LINES, with INSTRUMENT_GAPS.md at 465
lines before this entry. An entry that cites line numbers has an expiry date; this one names the tree it was read at so
the next reader re-measures rather than trusts.

## `--check-only --script` IS NOT A PARSE GATE: it exits 1 for a good file, a broken file and a missing file alike

READS: the exit code and the message of `godot --headless --path game --check-only --script res://<file>`.
CLAIMED: "this script compiles" / "this script has a parse error".
GAP: the exit code carries no information at all, and the message carries two unrelated things in the same shape.

MEASURED 2026-12-11 on Godot 4.7.2, tree 7673eb1d, in `game/`, five invocations:

- `res://scenes/launcher/launcher.gd` -> rc=1, `SCRIPT ERROR: Compile Error: Identifier not found: Online`.
- `res://scenes/launcher/online_hub.gd` -> rc=1, `Compile Error: Identifier not found: Assets`.
- `res://autoload/online_service.gd` -> rc=1, `Compile Error: Identifier not found: SaveData`.
- a deliberately broken copy of online_hub.gd (`func __probe_broken(:`) -> rc=1, `Parse Error: Expected parameter name.`
- a path that does not exist -> rc=1, nothing beyond the engine banner.

So rc=1 every way, including for files that boot cleanly. All three of the real files boot in the project - measured
the same night, `godot --headless --path game --quit-after 90` returned rc=0 with zero `SCRIPT ERROR` and zero `Parse
Error` lines. In `--check-only` the autoloads are not registered, so every file that touches one reports a compile
error that is not there; the identifier named is simply the FIRST unresolved autoload in file order, which is why the
three files name three different ones and why "the message says Online" is not a property of the gate.

WHAT IS READABLE, and it is only the message: `Parse Error: ...` is a real syntax fault and names it (`Expected
parameter name.`), while `Compile Error: Identifier not found: <name>` in this project is the autoload gap. A CI step
must therefore not gate on the exit code - it is 1 either way - and must not grep for `Compile Error` either.

THE GATE IS A PROJECT BOOT: `godot --headless --path game --quit-after 90`, require rc=0 and no `SCRIPT ERROR` or
`Parse Error` line in the log. It registers the autoloads, so it answers the question this flag cannot.

WHY THIS IS A GAP ENTRY AND NOT A NOTE: a check that always reports a failure is worse than a check that reports
nothing. A lane that learns to ignore it will ignore a real parse error with it, and a lane that trusts it will chase an
identifier that is declared in the project and fine - both cost the same night this file exists to save.

ALL OF THE ABOVE WAS MEASURED AT TREE 7673eb1d, with Godot 4.7.2.stable.official.ed1daf0bf. Re-measure on a new engine
version: the autoload behaviour of this mode is the engine's, not this project's.

## A RECORD CELL IS NOT A CLAIM, AND A CARD WHOSE MOST VISIBLE CLAUSE IS RECORDED LOOKS COVERED

READS: `record_only: true` and its `record_reason`, and the cell's own name.
CLAIMED, by anyone reading the file: this card's clause is covered - there is a cell for it.
GAP: the cell prints what happened and asserts nothing. It can never go red, so it is never evidence, and a reader
scanning a file for a card's clause sees a name that states the outcome the player would expect and stops looking. An
unmeasured clause is visible as a gap; a RECORD cell reads as coverage. That is why this class costs more than an
unknown one.

THE PRECEDENT, and the wording this entry takes its name from: `group_c_recorded.json` :: `RECORD 2760: the attack gate
itself - staged attempt, blocked at the summon flow`, whose own reason says "Instrument gap, not a card finding". The
gate is the card's most player-visible behaviour and the file records it.

THE TEST, and it is the only useful one: does the cell's name or reason name a card clause a player would see, or a
bookkeeping fact? By that test, out of 217 `record_only` cells in the corpus, these name a card clause:

- `group_c_recorded.json` :: 2760 attack gate; 2576 Fallen Paradise (the opponent cannot target the Sacred Beasts);
  2577 Fallen Paradise of the Sacred Beasts (send 3 same-type cards); 2680 Wedju Temple (a monster to the S/T zone as a
  Continuous Spell, then its clause).
- `dark_sanctuary.json` :: `ds_cannot_be_targeted_for_attacks` and `ds_does_not_stop_direct_attack` - the clause's two
  most visible halves - plus `ds_normal_monster_can_be_targeted_control`, whose reason says a true from
  `can_attack_target` cannot fail while the reader is the thing under test. All three are marked "superseded at gate
  level" by gate cells in `ds_gate_*`, which is the right repair and is why they are still recorded rather than deleted.
- `kitab_cells12.json` :: 2679 cells A, B, C and D - the name states the activation and damage outcome, and the reason
  says the read cannot be asserted. Four cells, one clause.
- `lane3_3254_3078_fields.json` :: 3078 Pandemonium (the trigger fires and the card asks whether to activate).
- `zz_3916_dreadmaster.json` :: `DM1-R`, 3916 clause 1, whose own reason calls itself an INTERIM RECORD that expires -
  the right shape, and the only one in this list that names its own expiry.
- `hero8_2713_patrician_battle.json` :: 2713 Patrician, "engine gap, recorded not asserted".
- `probe_1059_share_the_pain.json` :: 1059 Share the Pain, no implementation in the engine on this route.
- `fd_optional_batch1.json` :: 2619 Mound, two cells, recorded as VOID for a player-facing claim.
- `hero97_ai_prompt_control.json` :: 3638 Double Lance, the CPU's own optional prompt.

THE RULE FOR A READER: a card is covered when a cell can go red on the clause. A RECORD cell is a note that the
instrument cannot yet make that cell, and it should be read as a gap entry living in a fixture - which is why this entry
names them rather than leaving them to be discovered one at a time. The nine files above are the list as of 7673eb1d;
the corpus-wide count is 217 `record_only` cells, most of them honest diagnostics, so the test rather than the count is
what separates this class.

ALL LINE AND FILE FACTS ABOVE WERE READ AT TREE 7673eb1d. The count of 217 and the list of nine files come from a pass
over every fixture's `scenarios` array in that tree; the classification is a reading of each cell's own name and reason,
not a measurement of the card.

## `loc: "field"` IS THE MONSTER FIELD, SO A FIELD SPELL'S GATE IS NEVER CONSULTED - and two reader rules that did not survive a check

READS: the `loc` a cell passes into its act, and whatever the effect's own dispatch compares it against.
CLAIMED: "this Field Spell's effect did not fire", from a cell that declared `loc: "field"`.
GAP: the gate was never consulted. `loc: "field"` is the MONSTER field, and a Field Spell's custom dispatch tests the
S/T constant, so the comparison is false before any card code runs - the cell measured the harness's constant, not the
card.

MEASURED AT 7673eb1d, four facts that together settle it:
- `custom_effects_spells.gd:1068`, the 3254 arm: `return loc == CustomDuelOps.LOC_FIELD_ST and
  CustomOjama.country_can_activate(duel, p, z)`.
- `custom_duel_ops.gd:13-15`: `LOC_FIELD_MONSTER := 0`, `LOC_FIELD_ST := 5`, `LOC_FIELD_SPELL := 10`.
- `duel_harness.gd:12`, the harness's own map: `{"fusion": 12, "hand": 11, "deck": 13, "grave": 14, "banish": 15,
  "field": 0, "st": 5, "fspell": 10}`.
- So `loc: "field"` passes 0, `0 == 5` is false, and the arm returns before `country_can_activate` is called. The rule is
  `loc: "st"`, and the constants are in this entry because the next reader will ask why a Field Spell dispatches under
  the S/T constant.
THE SENTENCE THAT MAKES IT USEFUL: `loc: "field"` does not mean the effect did not happen - it means the gate was never
consulted. A red from such a cell names a fixture constant, and a green from one proves nothing about the clause.

TWO READER RULES THAT DID NOT SURVIVE A CHECK, recorded as open questions rather than as rules, because each was
reported as general and each is at most local. This is the fourth, fifth and sixth time tonight that a rule true where it
was measured turned out false as a general statement, so they go in with their sites named and their test written down.
- **"The `can_activate:` probe does not read the custom gate."** NOT FOUND as stated. Every `CustomCardEffects.can_activate`
  call site in the harness reads the gate (:13046, :6847, :7128, :8892, :9012, :9545, :9721, :10870), and there is no
  `canact` reader in `_query` at all. THE PROBABLE MEANING, unconfirmed: the ENGINE-level keys - `pN.canatk.<z>`,
  `pN.cannormal.<id>.<z>`, `pN.canactk.<z>` - answer the engine's own predicates and never consult `CustomCardEffects`, so
  a cell asserting "the effect is not offered" through one of those asserts nothing about the custom gate. THE ONE-GREP
  TEST: if the cell's assertion used `pN.canatk` or `pN.cannormal`, the rule is real and it is about those keys; if it
  used `expect_can` or the `SC can_custom` line, the rule is wrong and the probe does read the gate.
- **"A single-candidate pick opens no window."** FALSE on the path read. `custom_duel_ops.gd:7390` is the pile-choice
  helper: `if w == 0: on_pick.call(-1); return true`, and then for ANY non-zero count - including one - it sets
  `duel.list_open` and presents it. So a single candidate DOES open a window there; only zero candidates auto-picks. The
  observation may hold on another path (the engine's own card-pick, or the `p16_steps` pick loop that arms on a frame),
  but a general rule that is false on one path is worse than a rule scoped to the path where it was measured.

ALL FILE AND LINE FACTS ABOVE WERE READ AT TREE 7673eb1d, harness md5 6eaacef5, 19,040 lines. The two open questions carry
no measurement because the cells that produced them were not named to this lane; that is why they are questions.

## A SUBJECT PLACED ON THE BOARD DURING SETUP CANNOT CARRY A CLAIM ABOUT ITSELF

READS: the board at the first step of the act, as the baseline for `expect`.
CLAIMED: "this Field Spell gives the Gravekeeper's monster +500 ATK", measured by putting the Field Spell on the
board in the fixture and reading the ATK.
GAP: the effect is already applied when the baseline is read, so the claim is a statement about the setup, not about
the act - and every such cell lands in the no-delta bucket and needs a witness it cannot have. The construction is the
defect; the fix is not a mutation but a different cell.

MEASURED IN THE CORPUS ITSELF, which is why this entry can be short. `group_c_2846_necrovalley_stats.json` places
Necrovalley 2846 in `field` zone 10 with `act: {kind: "hold", frames: 3}` - the ATK bonus is in place before the act
begins, and all three of that file's cells are no-delta. `group_a_2697_stats.json` holds both constructions side by
side: its first two cells ACTIVATE 2697 A Legendary Ocean from the hand (`act: {kind: "activate", card: 2697, loc:
"hand"}`) and measure 1800/800 -> 2000/1000 as a DELTA; its third cell places 2697 in zone 10 and reads it with
`hold`, and that is the static form. Same card, same file, one construction that measures and one that cannot.

THE RULE: activate the card in the act. A card whose subject is already doing its job when the baseline is read cannot
be measured by reading the result - there is nothing to compare it against, and no mutant can repair that because the
claim is about the wrong moment. Reported by the field-spell lane over about 80 cells (Necrovalley, the Seal's OC3 and
OC4, 2619's C1 flags), with `group_a_2697_stats` and `playerpath_2645` as the worked forms to copy.

## The per-op key table is a frozen list of a moving set (2026-12-12, harness owner)

`STEP_OP_KEYS` was read off the `p16_steps` chain at fba7ac15 - 33 op branches - and frozen there so the guard could
be deterministic (a runtime parse of the file proved too easy to get wrong: 33 branches on one attempt, 12 on the next,
against a true 34). That was the right trade for a print-only check and it is the wrong shape for a durable one.

**The tree has since gained an op.** `bp_attack` exists at duel_harness.gd:11341
(`elif sop == "attack" or sop == "p_attack" or sop == "bp_attack":`) and is documented at README 1011-1016. `STEP_OP_KEYS`
does not know it, so every `bp_attack` step now prints `STEP OP NOT IN THE PER-OP KEY TABLE 'bp_attack'` - loud, honest
and by design, but it is a guard announcing its own staleness on every cell. `p_attack` and `direct_attack` are missing
too, and they were missing from the start.

**A frozen table of a moving set is stale by construction.** That is the sentence to keep: it will fall further behind
every time anyone adds an op, and the loud line is the only thing that will say so.

**The order is fixed, and it is NOTES 11.135's, not mine:** (1) move `_check_step_op_keys` to the step dispatch every
act kind passes through, with the unknown-op line print-only; (2) populate the table from what the handlers actually
read; (3) only then let an unknown op refuse. Extending the table first prints nothing and changes no verdict, because
the declarations that matter sit in `st_native` cells that never reach today's single call site inside the `p16_steps`
handler - and it would make the table look maintained while the guard stays unreachable from most act kinds.

One fact that makes step (2) cheap when it comes: a single source read of the three handlers produces `bp_attack`,
`p_attack` and `direct_attack` together, so it is one read and not three.

## `battle_destroy` records and does not move: two acts, two different questions

`battle_destroy` (duel_harness.gd:9441) calls the engine's battle-destroy handler, which only writes the doomed monster
into the pending-destruction word - nothing leaves the zone. `battle_destroy_flow` records AND consumes, so the card
lands in the GY. Measured 2026-12-12: a NEG that asserted `p0.field.0 == 0` under `battle_destroy` could never see it,
and the host "surviving" looked like a card finding for three attempts running.

**The shape to keep.** A cell that asks "did the engine RECORD this destruction" wants `battle_destroy` (with the
substitution in place the monster is never recorded and the union dies instead). A cell that asks "what does the board
end up as" wants `battle_destroy_flow`. Using one act for the other question produces a verdict about the act, not
about the card - the same failure mode as reading `ui_pending` as "the window is closed" (see the Liquid Soldier
correction above).


## A special summon that lands nowhere reads GREEN (2026-12-12, harness owner)

`special_summon` returns the zone the card landed in, or **-1** when the engine does not place it. The act printed
that number on its own line and said nothing else, so a cell asserting "the board is unchanged" passed **because
nothing happened** and the instrument called it GREEN.

Measured at 8024e8d5 (harness `8a1e42b5` / 19,358 lines), 110s cap, 19.8s wall: `core_regression.json`
"AD10W SS banish LV3+LV7" - act `special_summon`, card 2509 from hand, expect `p0.field.0 = 0, p0.field.1 = 0` -
logged `can_special_summon: true`, then `special_summon -> zone -1`, then
`== CELL ... GREEN (failure_events+0 guards+0 asserted+3)`, `judged_passed=1`. The claim is true and worthless at the
same time, and no line called it.

**The population, and the number that must not be confused with it.** Of **118** `special_summon` cells, **89 assert a
field/grave/gy key** (the lean count), and **11 of those 89 assert ONLY an unchanged board** - every field/grave value
they assert is 0 or false, so a refused summon satisfies all of them. The 11: `AD10 SS with LV7`,
`AD10W SS banish LV3+LV7`, `AD10W SS GY LV5+LV5` (all `core_regression`), `hero97_copycat` "ALREADY-WORKING 3701 ...",
`hero_3206_neobubbleman` "3206 Neo Bubbleman ALREADY-WORKING ...", and six more in the same shape.

**A lean count is not a claim that the cell is wrong** - the board may already hold the value, or another step in the
cell may produce it. **11 is the number to read; 89 is the population it was drawn from, and quoting the second as the
first would be wrong by a factor of eight.**

Closed in part by a print, not a rule: the act now says `!! SPECIAL SUMMON DID NOT HAPPEN: special_summon returned
zone N for card C from LOC ...` when the zone is negative. No guard, no verdict change, and nothing printed when the
summon lands - proved both ways on the refused cell above and on `deadlane_1350_megacyber` (`zone 0`, no new line,
both cells GREEN). The 11 still pass; what changed is that they now say why.

## Instrument gaps from 2026-12-12

**1. A WALK IS ONLY AS GOOD AS THE TREE IT DIFFS AGAINST.** A lane walked three trees and published a table saying two
cells had left the reject set. They had not: the diff was keyed by `(file, cell-name-prefix)` and compared against that
lane's own intermediate trees instead of the baseline, so cells that were never rejects in the baseline were reported
as "gone". The walk was sound and the READING was wrong, which is the more dangerous half, because a table with a
narrative in it gets quoted and the raw counts do not.
**The rule: a corpus comparison names its baseline tree explicitly, and any "left" or "gone" column is a claim about
the baseline and nothing else. And the arithmetic has to close** - if the events, pairs and cells do not add up, the
table is wrong before the conclusion is. **THE CENSUS IS THE ENTRY**: "does not enter X, Y or Z" is a claim a reader
can falsify in a minute; "walks none of the routes" is a claim they can only believe or doubt. Every entry here should
carry the count and the call sites.

**2. A PROBE'S NAME IS NOT ITS SCOPE.** `drain_spell_effects_probe` is named for the destruction routes it is supposed
to walk and does not enter three of them. Read on this tree, its calls are `CustomDuelOps.destroy_zone` (2),
`CustomOjama.on_destroyed`, `CustomEffectsMonsters2.on_destroyed`, `CustomOjama.ojamagic_sent_to_gy` (2),
`CustomDuelOps.special_summon_from_pile`, plus `has_faceup_id` / `is_skill_drain_active` checks. It does **not** call
`native_effect_destroy_blocked` - the native destruction route its own header lists as site 2 - it does **not** call
`battle_damage_final`, and it enters **no negate path**. A change to those three routes has no control here, and the
probe would have been quoted as one if nobody read it. **The rule: a probe's name is not its scope, and the entry for
every probe states which routes it actually enters.**
**The sub-case, and the cleanest example we have:** `Pandemonium` arm 6 cannot observe the add even with Skill Drain
removed from the board, so arm 7 is UNGRADED and always has been (`_pand_control_ok` gates it; the probe prints
`UNVERIFIED arm 7 not graded: its control arm 6 could not measure the add`). **An arm that cannot observe the thing
under test is not a weak control, it is not a control, and it must be kept out of every count rather than counted as a
pass or a red.**

**3. AN EXTENSION THAT COMPILES AND RUNS IS NOT AN EXTENSION THAT WORKS.** The PF20 parser extension that attributes a
spawn site to a card named in a lookup guard took three cuts: the first pushed its region frame at the continuation
line's own indent and the next sibling popped it; the second used `ind-1` and `optional_effect(...)` one indent
shallower popped it anyway; the third tracks the indent of the `if` that opened the guard. **All three compiled and
ran** - `--headless --import` rc=0, zero parse errors, a full preflight verdict - and each was caught only by the
corpus walk moving by the wrong amount (5 cards credited, then 5, then 6; 7 rejects, then 7, then 6). **The walk is
what says whether an extension works; a green compile says only that it exists.** One site stays genuinely
unattributed and is written down as such rather than forced into a region: `custom_card_effects.gd:1266`.

On `3f58fbff` (2026-12-13), PF20 rejects numeric `field.<zone> == 1922` expectations for natively bound Scapegoat: its source scanner cannot follow the binary effect table to opcode `0xa5`. Use per-zone `isnamed.<zone>.Sheep_Token`, face/position and stat readers, with the board trace confirming the numeric ID (see `sp2_b46.json`).

**4. A TURN STEP THAT EXPOSES A NEW PLAYER WHILE THE PREVIOUS PHASE IS STILL LIVE.** The 2526 owner-turn arm of
`phoenix-delayed-b94` goes red: the opponent's Standby correctly leaves 2526 in the Graveyard, the driver then switches
to the owner's turn **while the printed phase is still 2**, and 2526 revives during that turn step, before the next
explicit Draw assertion. **If the harness can produce a state where the turn has advanced and the phase has not, then
any cell that asserts across a turn boundary is asserting about a state a real duel cannot reach - and such a cell can
go green for a reason that will never happen on a phone.** A "turn step" and a "phase step" are not the same thing, and
an entry about one must say which it means.

**5. THE DRIVER CAN WRITE THE TURN-PLAYER BYTE DIRECTLY, AND THAT PRODUCES TURN/PHASE COMBINATIONS A REAL DUEL CANNOT
REACH.** Proven on 897c44aa with a raw engine trace: immediately before the 2526 Graveyard move, owner=0, engine turn
player=0, engine phase=2 Main Phase 1, raw 0x4, turn counter 3. The preceding harness trace shows its own direct byte
write changed 0x5 to 0x4 - only the player bit - so the phase never reset, and the card's own condition (owner's turn,
phase at or past Standby) was true the instant the byte changed.
**The general form: a driver that writes the player bit without advancing the turn through the engine can put the board
in owner's-turn-with-the-previous-turn's-phase.** Any cell asserting across a turn boundary then asserts about a state
no real duel reaches, and it can go red for a fixture reason or green for a fixture reason. This is the same class as
entry 4 seen from the mechanism side, and the two point at each other.
**The open half, stated rather than assumed:** proving the phase resets on a real turn change takes one run on the same
board printing the phase immediately after an engine-driven advance. **Until that print exists, the fixture theory is
the best explanation and not a proven one.**

**AND THE COUNTING RULE THAT CAME WITH BOTH: UNVERIFIED IS A THIRD STATE.** A suite that hits its timeout leaves the
remaining cells unverified. Unverified is not a shade of red and it is not a green; it is not counted either way, and a
summary that folds it into either number is reporting something it did not measure.

**AND ONE POSITIVE, so this section is not only a list of things going wrong: the base-provenance rule works in the
wild.** A patch of mine was cut against a harness that then moved twice (de9285f5 -> b2f891d6, 19,435 -> 19,448
lines), and the ship lane caught it by CHECKING the file rather than applying the patch, and refused it. The re-cut was
then measured on the new base rather than adjusted from the old table. That refusal cost one round trip and prevented
a patch whose proof belonged to a tree that no longer existed.

**6. A DECLARATION AND ITS CONSUMER CAN LIVE AT DIFFERENT LEVELS.** The `sp2_b6` 1902 cell declares `answers` and
`list_picks` at cell level. The early `st_native` `hand_activate` re-entry loop checks the step's `dlg_ans`, `list_ans`,
and `ui_ans`, each only if the matching window is present. The later answer tail can see the cell-level arrays as
fallbacks; they are not synonyms for those step keys, and seeing a declaration is not the same as applying it.
**Measured** on tree `8a76266319605516c82fd8ef8cbd43bfe0b85aab`, harness md5
`b2f891d6bb3a2e878162aac3ddf7a146`, 19,448 lines, X11 with a 110-second outer cap. With no declarations, and again
with only step-level `dlg_ans: 1`, the act left `1922` in zones 0 and 3 and both `1921` expectations went RED. With
only cell-level `answers: [1]`, the same board resulted and the answer tail ran, but the harness counted zero windows
and zero credits, then gave R-UA rather than a field verdict. Declaring at one level does not drive the other consumer.
The original cell stays UNMEASURED, not RED. No counted window was available, so moving the declarations is not a
fix. A handler's `pending_list=1` is not a counted player window. Name the declaration level, its consumer and the
credit before treating the fixture as evidence of a choice.

**7. AN ACT KEY NO CODE READS CANNOT SET THE CELL'S PREMISE.** In `fgate_player_route.json`, the first `fgate2` cell
uses `play_card` to mean playing 1547 from hand and `enter_action9` to mean entering the fusion action. The placed-Gate
cell already puts 1547 in zone 10 in fixture setup, but still needs `enter_action9` to enter the fusion action. The
ship lane's whole-file run reported UNKNOWN ACT KEY and field failures before and after the patch. In the first cell,
zone 10 read `0` against the expected `1547`. The first needs supported ways to drive both actions; the second needs
only a supported way to enter fusion. The print-only behavior is also visible on tree `8a76266319605516c82fd8ef8cbd43bfe0b85aab`, harness md5
`b2f891d6bb3a2e878162aac3ddf7a146`, 19,448 lines: the registry prints the warning and proceeds. **An unknown act key
must stop the cell, or the verdict must be UNMEASURED.** The warning is not a refusal if the cell still receives a
field verdict for a premise it did not set.

A filtered sample and both complete files are different measurements. The ship lane's zero-failure result applied to
the sample, not the complete files. State the scope with any count in a commit body. Record the actual before/after
verdict delta separately from the patch's intended effect: the ship lane also reported untouched cells flipping green,
which the intended effect alone does not explain.

**8. THE HARNESS DOES NOT RUN THE DUEL PRESENTATION.** Static read on tree
`642b1f6d5a8d634c1d2880375dd9e88b77be8604`, harness md5 `7cac888765a715b456332b735649a5ee`, 19,790 lines:
`duel_harness.gd` has zero references to `DuelPresentation` or `duel_presentation`, and its scene is a bare Node
with the harness script. It can call individual helpers (for example, `field_art_size` reads a texture's dimensions),
but that does not tell it what was drawn, when it was drawn, or how often. A null or no output from a probe on this
rig is not a negative result about the live screen.

`replay_viewer.gd` constructs the presentation; `normal_duel.gd` extends that viewer and adds live-duel behavior.
Shared code does not make their entry paths interchangeable. The perf lane used `replay_viewer` for visual numbers
when the harness could not supply them. Those numbers describe the replay path. **Name the presentation a visual
probe actually used. A claim about the normal player duel needs a run on `normal_duel`.**

**9. A FIELD'S NAME IS NOT ITS MEANING.** Read the consumer before using a value to infer what happened.
On tree `642b1f6d5a8d634c1d2880375dd9e88b77be8604`, presentation md5
`6424c8c8b316b62bdd0ef364db2c04e5` (2,809 lines), `duel_presentation.gd:1574` increments the presentation's
`frame`. The Yugi/Kaiba/Joey start-banner finish consumer at line 1668 is `return frame >= 40`;
it does not read the entry's `frames`. The generic finish consumer at line 1690 compares `frame` to
`active.get("frames", 0)`: elapsed ticks versus duration. `frames=41` is not "41 ticks elapsed" or evidence of a
stall. The checked source sets 41 on `shuffle` and 64 on the start-banner entry; the logged value alone does not
identify the entry. The effect dictionary and the presentation's own counter are different places to look.

If a trace claims the same start banner is still active after its own counter passed the finish test, first check
that it tracked the same entry and counted actual banner ticks. `replay_viewer.gd:213-231` advances the presentation
and may redraw on a native visual tick in the same call, but redraw can also follow other changes, and visual ticks
are not necessarily banner ticks (the opening shade can hold the counter). The contradiction is a reason to read
the two consumers, not to diagnose a stall from a similarly named field.

The Fusion Gate case is the same mistake: `p0.nsummon` returns `_nsummon` at `duel_harness.gd:14887`, an action
mask captured by `f5710d0` on the Gate's Field Spell slot in this fixture, not a summon count. That static read uses
harness md5 `7cac888765a715b456332b735649a5ee` (19,790 lines) on the same tree. **A name is a hint; the consumer
is the definition.**

**10. FOUR CONSUMERS, ONE DECLARATION, NO SHARED CURSOR - AND THE LEFTOVER COUNT SUBTRACTED ONE FROM THE OTHER.**
A cell's declarations are arrays in its JSON. Until 2026-12-12 four consumers each kept their own idea of what had
been spent: `_pump_live` MUTATED them (`picks.pop_front()`, `ans.pop_front()`) and counted in a per-call dict the
callers created fresh (`_pump_live(duel, act, sc, {})`), `_script_attack_window` and `_pump_choices_once` read them by
index (`_ans_used`/`_pick_used`), and `_answer_open_picker` used a third cursor (`_list_row_used`) that never mutated
anything. The leftover arithmetic at the cell end then subtracted one cursor from an array another consumer had been
shrinking: `picks.size() - li - _list_row_used`. Two faces, both measured:
- **the remainder printed as the total.** A cell that declares five picks and spends three reports `2 of 2 declared
  list_picks were never used`. The count of leftovers was right and the denominator was the remainder.
- **a declaration the cell wrote and the harness never read.** A declare picker asks two things - the ROW (written
  into `declare_holder`) and the Yes that accepts it. `_pump_live`'s declare branch read the row from `list_picks` and
  HARDCODED the Yes to 1, so a cell that declared both halves had its `answers` entry silently ignored and was refused
  R-DU for it. `NOTES.md:420` recorded the contradiction by hand: `ANSWERS ... consumed=1` beside `UNUSED DECLARATION
  ... 1 of 1 declared answers were never used`.
**THE FIX: one queue per declaration ARRAY** (`_dq_reg`/`_dq_take`/`_dq_spend`/`_dq_left`, harness `duel_harness.gd`),
registered at cell setup with the level it was written at (cell / act / step), one non-destructive cursor, every
consumer spending through it and every report reading it. An entry is taken once, in the order the cell wrote it, by
whichever consumer meets its window; the denominator is always what the cell declared; the level is named, because a
cell that writes the same key at both levels has two arrays and one of them is shadowed.
**MEASURED** on `zz_declare_yes_declaration.json` (new file, three cells), tree b50f041d + this patch, harness 20,1xx
lines, X11 800x600, pack md5 25c970ccefa30bb49e661e3e05916ecd: cell 1 (declare window, row in `list_picks` and Yes in
`answers`) was `REFUSED (R-DU: 1 of 1 declared answers were never used)` and exits 1 before; `GREEN` after. Both
controls (row only, answer only) are GREEN before and after. `zz_3132_pick.json` (3 cells, two windows, two picks)
reads GREEN/GREEN/UNMEASURED with the same asserted counts before and after - the queue does not move a cell that was
already consistent.
**WHAT THE FIX DOES NOT COVER:** a cell that declares the same channel at both levels still has one array shadowed,
and the shadowed one is reported only when the pump reaches its leftover pass. `pile_picks` keeps its own cursor
(`_pile_i`) - the pile hook is a different route and was not converted in the same cut.

**11. A KIND THAT CANNOT EXIST ON THE SELECTED ENGINE RAN, AND BLAMED THE CARD.** `st_native` writes the
yugi/kaiba memory map through `DuelMem`; the `joey_*` kinds drive the Joey adapter. A cell using one on the other
engine used to RUN: measured tonight on `_cen_3225set_b.json` with `--game=joey`, the run printed
`NOT MEASURABLE ON THIS ENGINE: ST_NATIVE has no native S/T entry on Joey` as a GUARD, charged the guards as failures,
and exited 1 - the instrument knew and still handed back a red. That cost a lane a round trip and a wrong instruction
to a runner.
**THE FIX:** `_kind_engine_problem(kind, game)` refuses the cell by name (rule R-EK) before the act, and the
preflight prints the same sentence as a `PF-EK` line per cell plus a header with the count, so the corpus carries it
too. The tables (`KINDS_JOEY_ONLY`, `KINDS_CORE_ONLY`) name only the families provable from the dispatch, and the line
that prints them says a kind in neither table is NOT checked - 18 joey-only + 1 core-only at this cut.
**MEASURED** the same file and engine: before, `== CELL ... ` red with guards charged; after,
`REFUSED (R-EK: act kind 'st_native' writes the yugi/kaiba memory map ...)`, `refused_dropped+15`,
`refused_by_rule=...R-EK:1`, and `== PF-EK cells whose act kind cannot exist on --game=joey: 1 across 1 file::cell
pair(s)`. The run-time sentence and the preflight sentence are the same string, which is the point.

**12. THE DIRECT-ATTACK QUESTION COULD NOT BE DECLARED WITHOUT AN `answers` ARRAY.** `direct_attack` answered msg
0xdf with a hardcoded 1 and credited it only when the step carried `answers` - a key every other window in the cell
also reads. So a cell that wanted to own THIS question had to hand the engine an answer for whatever asked first, and
the recut went back to the plain attack op. **THE FIX:** `direct_ans` on the step declares this question and nothing
else (the value delivered, credited, printed as the cell's declaration). **MEASURED** on
`zz_direct_ans_declared.json`: the run prints `answers msg 0xdf ... YES as this cell's declaration (direct_ans)` and
credits `direct_ans->dlg:msg=223/type=1`; the control that declares neither prints the shape the cell needed
(`direct_ans` on the step, or `answers: [1]` in window order). **BOTH CELLS ARE STILL REFUSED R-AA on this tree,
before and after the patch**, because that board opens three windows (msg 223, msg 229, and the phase menu) and only
one of them is declared - a pre-existing state of the direct-attack fixture, not something this key changes.

**13. A PROMPT-GATED CLAUSE'S DELETION ARM REFUSES RATHER THAN REDDENS, SO "DELETED THE CLAUSE AND THE CELL WENT
RED" IS NOT AVAILABLE FOR ANY "YOU CAN" EFFECT.** A clause that only runs after the player answers its own prompt
can be driven one way: declare the answer. Delete the clause and the prompt never opens, so the declaration is never
consumed, and the harness refuses a cell whose declaration no window read. The refusal is right - it says nothing was
measured - but it means the deletion arm of such a clause cannot produce the RED that the mutant/static-expect
discipline asks for, and a commit message that says it did is a claim the instrument never made.
**MEASURED 2026-12-12 on 63fdbf17, two independent cells, one per arm of the R-DU/R-UA split:**
- `ZW-A` (`zweite_cells.json`), gate `cid == 3907` in `on_summon_or_flip` deleted: the assertion behind the cell
  flips - `!! expected p1.field.0 == 0.0, got 3903` - and the verdict is `REFUSED (R-DU: 1 of 3 declared answers were
  never used)`, `failed_scenarios=1`, rc=1. The other two windows (Monster Reborn's list and position) opened, which
  is why this is R-DU and not R-UA.
- `ERSTE-1` (`erste_cells.json`, the 3905 clause landed with this entry), the 3905 block deleted: both assertions flip
  by name - `!! expected p0.hand.has:3910 == true, got false` and `!! expected p0.grave.has:3910 == false, got true` -
  and the verdict is `REFUSED (R-UA: the cell declares 1 answer(s) ... and opened NO window at all (windows=0))`. The
  clause's own prompt was the only window, so nothing opened at all.
**FIVE ROUTES TRIED AND CLOSED, so the next person does not spend the same hour:**
1. scenario `auto_answer: 1` - the engine answers 0, so the cell goes red on the CLEAN tree for the wrong reason (the
   effect never paid); it is not an answer channel for an optional prompt.
2. `dlg_ans` on the `activate` act - that act kind does not read it. `dlg_ans` answers dialogs for `ai_battle`, which
   is how BH-C drives its clause; it does nothing here, same wrong red.
3. driving the summon as the NON-local player (`act.p = 1`) so `optional_effect` resolves unprompted - it still
   prompts and the default is 0.
4. `allow_unconsumed` at SCENARIO level - it covers the windows>0 case only (the print at the unconsumed-declaration
   block); the `windows == 0` guard is a separate check and still refuses. R-DU became R-UA, the cell is still no
   verdict.
5. `allow_unconsumed` inside the ACT - same result, R-DU became R-UA.
`needs_prompt` is not a route either: it only keeps a prompt-shaped cell out of headless runs.
**WHAT TO DO INSTEAD:** (a) an answer-NO control on the same board is the witness that the assertion is sensitive to
the choice, and it is the arm to quote - `ZW-A-CONTROL`, `ERSTE-1-CONTROL-PILE`, `ERSTE-1-CONTROL-CAUSE` are that
shape; (b) state the deletion arm as what it is - the assertions flip by name, the verdict is a refusal - and never
write "a red arm from deleting only that clause" in a commit message, which is what `73278267` did and what this entry
exists to stop repeating; (c) a clause that can be driven without a prompt - a mandatory effect, a static rule, a
value read off the board - is the only kind that can carry the mutant discipline, which is why `BH-A` can and `ZW-A`
cannot.
**THE COST, stated because it is the reason this is an entry:** one lane spent five attempts and one commit message
claimed a red arm this instrument never produced, and both were discovered by re-running the deletion on a clean tree
rather than by reading the code.

**10. A FUSION MONSTER DECLARED IN THE MAIN DECK IS MOVED TO THE EXTRA DECK AT LOAD, SO THE FIXTURE'S HAND IS NOT THE BOARD.**
Read at main `a0ea41c` (2026-12-13), Godot 4.7.2, pack md5 `25c970ccefa30bb49e661e3e05916ecd`; first measured at `42113bd8`.

Reproduction, one cell, no act:
`{"hand": [[3280], []], "field": [[], []], "act": {"kind": "hold"}, "expect": {"p0.fusion.has:3280": true}}`
prints `before: P0 ... hand=[2521, 2521, 2522, 2521, 2521] field={  } gy=[] banish=[] fusion=[3280] ...`.
The declared hand card is not in the hand at all; it is in the Extra Deck and the hand holds five fillers. Inside a larger
fixture: `hand [[1003, 3280, 2566]]` reads back `hand=[1003, 2566, 2522, 2521, 2522] fusion=[3281, 3280]`.

WHY IT MATTERS MORE THAN ONE CARD: any cell that declares a Fusion Monster in `hand`, `deck_top` or `deck_only` is
measuring a board it did not declare, and every expect on that card then reads a real red for a board that never
existed. The 3281 Polymerization attempt withdrawn for "the engine left 2566 in zone 0" is exactly this: 3280 was never
in the hand, Polymerization had no legal material for 3281 (`f563e50` -> `f563c20` scans FIELD then HAND), no target was
offered, and the material picks landed on the leftover hand cards. The fusion route was never at fault.

**UPDATE 2026-12-13 (false-reds lane): IT IS REFUSED NOW, AND THE COUNT IS 35 CELLS IN 21 FILES.** The `_board_guard`
refuses the cell before the act with `!! BOARD NOT LOADED: the fixture declares N hand card(s) and the engine holds
none of them`, verdict `REFUSED (R-GA: guards=1 arms=0)`, `refused_dropped+3`. Measured on a two-cell probe
(`zz_falsered_probe_a.json` FR-1/FR-2, harness md5 `1b0351b7f19b0a7e606341949338897f` at 8e82bf21, full pack): the
`before:` line prints `fusion=[3280]` and the hand holds five fillers, and both cells - the one asserting the hand and
the one asserting the Extra Deck - are refused before anything is measured. So the sentence that follows is history,
kept because it says why the refusal was not written blind.

THE AUDIT IS DONE, and it is a worklist, not a verdict: 35 corpus cells across 21 files declare an id whose
`card_shape` is `fusion` in `hand`/`deck_top`/`deck_only`/`hand_exact`/`banish` (37 counting the two probe cells; a
heuristic id set that also catches other Extra Deck shapes gives 37/22, and `card_shape == "fusion"` is the precise
filter - 102 ids in `extra_cards.json`). FOUR of the 35 are `expect_fail` cells and are not to be edited by this lane
while the expect_fail-passes-green question is open. The cells split into two classes and only one of them was ever
broken: a cell that wants the card AVAILABLE (a material in hand, a target) had a board that never existed and its
expects were reading a real red for the wrong board; a cell that names a Fusion Monster as a DECOY ("a Fusion in the
Deck must not be searched", `mil2633_deck_search`, `rota2725_deck_search`, `ojama_match`) has a claim that goes
VACUOUS instead - the deck no longer holds it, so "must not be addable" is true for a reason the cell did not build.
The second class is the more dangerous one and it is a false GREEN, not a red.

**11. A REPEAT-A-CHOICE EFFECT IS MEASURABLE, AND `allow_open_prompt` IS WHAT BREAKS THE ACCOUNTING.**
Read at main `a0ea41c`, 2026-12-13. This row replaces an earlier version of itself that called the multi-window case a
harness gap. It is not one: a cell CAN declare a sequence of list windows, one entry per window, in order.

3281 clause 1 asks the player to choose five GY cards, so the arm opens five pile windows (9 rows, 8, 7, 6, 5) after the
fusion target window. `hero3281_clause1_extra_deck.json` declares `list_picks: [0,0,0,0,0,0]` - one row per window, the
fusion target first - and every window is answered by a declared row: `PUMP ANSWERS list#1=row0/1 | dialog#1=1 | list#2=row0/9
| list#3=row0/8 | list#4=row0/7 | list#5=row0/6 | list#6=row0/5`, no R-DU, claim GREEN on yugi and kaiba.

WHAT WENT WRONG THE FIRST TIME: the same cell with `allow_open_prompt: true` printed `ANSWERS CREDIT WITH NO WINDOW ...
windows=0, sigs=[]` and `ANSWERS UNACCOUNTED ... 7 declared answer(s) landed as 11 credit(s)`, and the charge made the
cell red. The cause is in `_credit_declared` (`duel_harness.gd:13219`): the live-window filing that records "this
signature was open when the pump answered it" is skipped when `_sc_allow_open` is set. The pump loop calls `duel.frame()`
without yielding, so `_process` never files the window either, and a cell that answers several windows with
`allow_open_prompt` declared is charged for every one of them. `allow_open_prompt` is for a window left open at the end
of a cell; declaring it on a cell that answers its own windows is what disables the record of them.

## Gap 30 - one signature, two windows: the charge and the credit can both be right

MEASURED 2026-12-13 on `negate_3102_control.json`, harness 7b1e3e1e + a print inside
`_resolve_accusations` (md5 6d7c1850b5f4). At the moment the R-AA charge fires for the 3040 cell:

    ACCUSE-AT-CHARGE kind=dlg sig=dlg:msg=-1/type=1 accusations=2 credits=1 credit_sigs=["dlg:msg=-1/type=1"]

Two accusation entries, one credit, three identical strings. `_resolve_accusations` (:13871) matches a
credit to an accusation by exact sig and marks it used, so open #1 is paid for and open #2 finds nothing
left and is charged as "answered by the ENGINE". The credit line above the refusal is not lying; both
lines describe different opens of a window the harness cannot tell apart.

WHY IT IS NOT THE RECONCILER. `_accuse_pending` is appended in two places: :13811 (real, built from
`_prompt_log.back()` as `dlg:msg=%d/type=%d`) and :4004 (synthetic, for `credits - windows` when credits
outnumber accusations). Here credits=1 < accusations=2, `max(0, -1)` is 0, so :4004 added nothing. Both
accusations are real opens.

THE CAUSE IS THE SIGNATURE ITSELF. `msg=-1` is the engine's own dialog-text slot, so every engine-authored
prompt in a cell formats to the same `dlg:msg=-1/type=1`. A cell therefore cannot declare "yes to the
first engine prompt, no to the second", and a cell that answers one of them is charged for the other.

WHAT A READER SEES, AND WHY IT MISLED ONE. The R-AA sentence names the signature and not the open:
"the dlg window (dlg:msg=-1/type=1) was answered by the ENGINE" reads as "your answer went somewhere
else", which is false here - the answer landed on open #1. The line needs "open 2 of 2 for this
signature; the credit paid for open 1".

THE FIX, IN ORDER:
1. The sig carries a per-open discriminator (`dlg:msg=-1/type=1#2`), produced by one helper used by BOTH
   the accusation site and the credit site, so the two can never format differently.
2. The refusal names the open number and which open the credit paid for.
3. Only then can a cell like 3040 be declared correctly: it declares `answers: [1]` (one dlg answer) and
   `list_picks: [0]` (one picker row) against one picker and TWO dlg opens, so it is under-declared by one
   answer - the same sentence as lane_pick_3142 (two answers, one window, R-DU) and lane_pick_3158 (two
   windows, one pick). Do not re-cut it before the sig carries the open number.

NOT ESTABLISHED: whether any other `msg=-1` pair in the pack is charged the same way. That needs the
census the coverage lane was told not to take tonight; this entry records the mechanism, not a population.

## Note for the next lane - what a clean run looks like on an un-imported tree

MEASURED 2026-12-13 across four harness runs on the same worktree (/tmp/sweep-own, no import pass).
Every run prints fifteen `SCRIPT ERROR: Parse Error: Identifier "PlayerName" not declared` lines and seven
`Compile Error: Failed to compile depended scripts`, and NONE of them mentions duel_harness. The cause is
that `game/core/player_name.gd` declares `class_name PlayerName` while the repo commits neither `.godot/`
nor `global_script_class_cache.cfg` - both are generated on import - so in a fresh worktree every
`class_name` reference fails to resolve until `godot --headless --path . --import` has run once. It is the
same artifact that stops a fresh worktree running the harness at all.

So say "zero parse errors mentioning duel_harness", never "zero parse errors". The second sentence reads as
a clean run and the next lane will spend a morning on it.

## Gap 31 - three act kinds charge a dialog answer and can never consult expect_no_dialog

MEASURED 2026-12-13 at harness e20984200863. `expect_no_dialog` is consulted in exactly one place:
`_note_dlg_use` sets `_no_dialog_consulted = true` (:13782), and `_note_dlg_use` is called only from
`_drive_auto` (:13719, :13773, :13776). `_drive_auto` is called from exactly five act kinds -
native_flip, native_flip_summon, joey_flip, jigen_standby, st_native - so those five can consult the
declaration and the other ninety-one cannot.

THE GAP: `core_flute_summon`, `engine_standby` and `p16_steps` CREDIT a dialog answer (`_credit_declared`
with a "dlg" signature at :8992, :11205, :17998 and neighbours) and never reach `_drive_auto`, so a cell of
one of those kinds that declares `expect_no_dialog` gets the unread-declaration guard instead of an
enforcement. The old guard message said the kind "never charges a dialog answer", which is false for these
three; it was reworded on 2026-12-13 to say the kind cannot CONSULT the key, so the next reader repairs the
plumbing rather than deleting the declaration.

TODAY'S POPULATION IS EMPTY AND THAT IS WHY THIS IS A NOTE AND NOT A FIX: the whole corpus declares
`expect_no_dialog` in exactly six cells, all in `flip_y1.json`, all kind native_flip (flip 83, CONTROL 83,
flip 468, CONTROL 468, flip 540, CONTROL 540). All six consult the key - the run at e20984200863 prints
"NO DIALOG, as declared by expect_no_dialog" six times and the guard never fires - so nothing certifies
nothing and nothing is falsely refused. The risk is a future cell of one of the three kinds.

THE FIX WHEN SOMETHING NEEDS IT: call `_note_dlg_use` from those kinds' dialog paths, or route them through
`_drive_auto`. Not done in the reword pass, deliberately: three kinds of dialog plumbing is a real change
and no cell needs it yet.

### Gap 31, the practical consequence - MEASURED, not inferred

A cell of one of the three kinds that declares `expect_no_dialog` is caught, but not for the reason the old
message gave. Probe `zz_gap31_p16_no_dialog.json` (banner2807 cell 0, kind p16_steps, the key added) at
harness 83c30e18135c, 16s: the cell runs, its own assertion passes (asserted+1), the unread-declaration
guard fires (guards+1), and the cell is RED with failure_events+2. So the consequence today is: REFUSED AS
RED BY THE GUARD - not a silent pass, and not a crash. Nothing certifies nothing silently. The damage the
gap does is narrower and nastier than a silent green: the guard's reason named the wrong property, so the
obvious repair it invited (delete the declaration) would clear the guard and destroy a meaningful assertion.
That is why the reword is the whole of the fix for now.

### Caution for the next lane - the first run after touching the harness can lie

ONE OBSERVATION, NOT YET A MEASUREMENT, recorded because its shape is expensive. After a printerr-only
change to the harness, the first run came back 1 RED in 8 seconds at the same md5 and the identical re-run
came back 1 GREEN in 20 seconds: shorter run, asserted+0, failure_events+2, no harness parse error, and a
change that cannot alter a verdict. A shorter run with fewer assertions is the same signature as the
un-imported-worktree problem above, and it produces exactly the false regression a lane will spend an hour
chasing. Re-run once before believing a cold red.
## Gap 32 - one refused cell, two rule ids: the reason lines name R-DU and the verdict and the census say R-UA (2026-12-13)

Measured on `hero_3269_flash.json`, harness 92597d376951, tree 196c1c49, log /tmp/scan/W_hero_3269_flash.log.

The same cell (`3269 Flash: destroyed by battle -> banish itself and 3 Elemental HEROes from the GY, add 1 Normal Spell
from the GY`) prints all of the following in one run:

- two `!! UNUSED DECLARATION (R-DU: refused, the cell gets no verdict)` lines, one for its answer and one for its picks
- two `== R-DU REFUSED (a declared choice no window consumed - the cell gets no verdict)` lines
- the verdict line itself as `REFUSED (R-UA: the cell declares 1 answer(s) and 4 pick(s) and opened NO window ...)`
- a census line reading `refused_by_rule=R-AA:0,R-SENT:0,R-GA:0,R-DU:0,...R-UA:1,...`

So a lane that greps the reason lines reports this cell as R-DU and a lane that reads the census reports it as R-UA, and
both are reading the same log correctly. One condition - a cell declared choices and no window ever opened to consume
them - is being reported under two ids, one of which the census says did not fire.

**The rule: a refusal's rule id must be the same string in the reason line, the verdict line and the census line, and a
census that reports a rule id at zero while a reason line carries it is wrong before the conclusion is.** Until the ids
are unified, any count that groups refusals by rule id must be taken from the census line only, and the reason lines are
evidence for the human-readable reason and not for the id.

Found while writing the refusal reasons into the coverage count, so the 17-refused figure reported on 2026-12-13 groups
by the census line (R-DU 2, R-UA 3, R-GA 12) and states that the 3269 cell carries R-DU reason lines under an R-UA
verdict.

## THREE INSTRUMENT SHAPES, NAMED (ported 2026-12-14)

The peer lane names three ways a cell measures the wrong thing, and it names them as INSTRUMENT shapes rather than as
card defects - which is the sentence this file exists to make possible. Each one has been learned here the hard way and
is written down somewhere in this directory under a different heading; the names are the addition, and they are worth
having because a lane that knows the shape stops writing the cell.

**1. `send_gy` versus `destroy`.** Two different events that both end with a card in the GY. `send_gy` is a move;
`destroy` is a destruction, and only the second runs destruction triggers, `by_battle`/`by_effect` causes, and the
protection checks in between. A cell whose clause says "destroyed" and whose step is `send_gy` measures a card that was
moved, not a card that was destroyed, and it can go GREEN on a card whose destruction path is broken. See "Which banish
route a cell drives" in the README and `DESTRUCTION_ROUTES_ENGINE.md`; the mirror of it is the banish row where the
custom route and the engine route disagreed on 3090 D.D. Scout Plane (`README`, measured 2026-12-09).

**2. Staged versus engine-linked.** The harness can put the world in a state by writing memory (stage it) or make the
engine produce that state through its own path (link it). A staged state proves the handler reads a field; it proves
nothing about whether the engine would ever write that field. The two are not interchangeable and the difference has
already hidden a defect: a card whose `was_banished_this_turn` flag was written by `CustomDuelOps.banish_zone` behaved
one way on the custom route and another on `f54e340`. A cell that only stages cannot see the difference, so a row about
"the engine refuses / the engine does not offer" has to be engine-linked or it is unmeasured.

**3. Face state visible only in the position byte.** Attack/defence and face-up/face-down live in the zone's `+6` byte.
The `c` field in a fixture's `field` entry is a placement code and does not write it; `change_position` on Core leaves
bit 0 to the engine's own toggle command, which lands a frame later (measured 2026-12-12: `flags 0x1002` after
`change_position(def_pos=1)`, and `f571810` offering the attack for every card). A cell that asserts on a card id and
never on the byte cannot tell a monster in Defence Position from one in Attack Position, and the two answers differ for
every card whose clause depends on position. The probe at `duel_harness.gd:11936` writes bits 0|1 directly for exactly
this reason; copy that, and print the byte.

**4. Two different readers for "can this card be activated", and they disagree on every native card.** The `activate`
act kind asks `CustomCardEffects.can_activate`, which is the CUSTOM-FAMILY predicate: it answers "does a custom family
claim this card", so it returns false by construction for a native card no family claims. The engine's own legality is a
different read - `f570450` builds the hand menu's mask and bit `0x8` is ACTIVATE (duel_port_l.gd:223) - and that is what
`p16_steps`' `activate` op reads (it prints `STEP can <id> = <bool> (reader=engine-mask 0x.., custom_effect=<bool>)`).
MEASURED 2026-12-17 on 1160 Premature Burial with its target in the Graveyard: engine mask `0x18` (ACTIVATE set) while
`can_activate` returned false. So a cell that tries to activate a NATIVE card through the `activate` kind is refused
before any window opens, and the refusal reads exactly like a card defect. It is not one. The same board through
`p16_steps` says true. Use `p16_steps` (or `core_menu`, which prints the mask as `CMENU ... mask=0x..`) when the
question is legality, and read the mask rather than the custom predicate.

**5. A native card cannot be exercised through `resolve_chain_link`.** The `p16_steps` `activate` op resolves the card
with `CustomCardEffects.resolve_chain_link`, which returns false for every card with no custom resolver and prints
`!! STEP unhandled`. For a native card that is not a gap in the cell: the effect only runs through the engine's own
pipeline. MEASURED 2026-12-17 on 1160. A cell that needs a native card's effect to happen has to let the ENGINE drive it
(the way the flip lane's 1116 cell does through the battle), not ask a custom resolver to run it.

**6. A hand-mask read outside the main phase is `0x0`, and it looks exactly like an illegal card.** `f570450` answers
"which hand actions are legal for this card right now", and the phase is part of the question: the same card on the same
board reads `0x18` (bit `0x10` SET, bit `0x8` ACTIVATE) in the main phase and `0x0` in the standby phase. MEASURED
2026-12-18 on 1160 Premature Burial with its target in the Graveyard, one variable, two runs:
`st_native set phase 2` -> `mask=0x18 set=true`; `st_native set phase 1` -> `mask=0x0 set=false`. The `set` op takes the
phase from the step (`stp["phase"]`), so a step that omits it falls back to the act's phase, which is not necessarily the
main phase. A cell that asserts on a mask must pin the phase in the step; otherwise a legal card reads as illegal, and it
reads that way in the same shape as a genuine card defect. The three readers (`st_native set`, `core_menu`, `p16_steps`
activate) agree on `0x18` once the phase is the same - they were never the problem. This entry exists because the lane
nearly filed "three readers disagree" as a corpus-wide doubt on one board; it would have been believed, it would have
been cited, and unwinding it would have cost more than finding it did.


**7. One global key table and one global shared list cannot say "live in one chain, dead in another".** MEASURED
2026-12-18 while charging dead step keys. `loc` on a `hand_activate` step is read by the SEQ chain's common code
(`duel_harness.gd:15440`, reached by hand_activate because it is the one seq op that falls through) and by nothing in the
st_native chain: that arm (`:13608-13653`) reads card, phase, force_activate, force_set and expect_refused, and its
shared tail reads nothing outside STEP_SHARED_KEYS. STEP_OP_KEYS and STEP_SHARED_KEYS are both global, so adding `loc` to
the shared list to record the seq read would silently LEGITIMISE the seven st_native cells where it is dead, and leaving
it out keeps them flagged honestly while the seq read stays unlisted. The structure that can say both is a shared table
keyed by act kind; it is deferred until a change opens these tables, and this entry exists so the next person to reach
for "just add the key" sees why not.
