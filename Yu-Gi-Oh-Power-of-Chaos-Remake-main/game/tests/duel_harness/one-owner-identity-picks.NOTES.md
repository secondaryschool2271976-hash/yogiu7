# one owner for identity picks (pick_ids / pick_names)

## Base (re-cut)

Applies to main at c7492dc9: duel_harness.gd md5 58ceb38352de0b6705bc2846e116e35f, 20466 lines.
Produces duel_harness.gd md5 8f958ebb8f5105b67b1b3e3ab743cba2, 20519 lines.
Verified: git apply -p1 --check on a clean copy of the tip file, then the patched file was run -
bf_3069_arsenalsummoner GREEN 1/1, harness md5 8f958ebb... in the trailer.

The 21-row before/after table below was measured on the EARLIER tree (b50f041 base, harness md5
87d8ef33c42565687fdf1d3a5c6229d2), not on this one. Only the base moved; the patch content is the same.
Nobody should read those 21 identical rows as measured on c7492dc9.

Measure with:
  xvfb-run -a $GODOT --path <game> res://tests/duel_harness/duel_harness.tscn -- --data=<data> --scenarios=res://tests/duel_harness/<file>.json

## What it removes

Two private bookkeepers over one declaration:
  _pick_id_used   an index into sc/act.pick_ids AND sc/act.pick_names at once, advanced only by the declare path in
                  _answer_open_picker.
  _pick_ids       a private DUPLICATE of the same array, spent with pop_front by four other routes (PROMPT pile,
                  PROMPT options, joey PROMPT options, the declare tap inside _answer).
The two reports read different bookkeepers, so a pick taken by one route was still refused by the other's report:
the once-per-scenario hard failure read _pick_ids, the pump gap read _pick_id_used. Also removed: _list_row_used (a
counter only the pick_one step saved and zeroed) and the dead _ans_used increment in the ss_prims pump.

## What it puts in their place

_pid_left / _pid_peek / _pid_take: the only way any route reads or spends an identity pick, all through the one
declaration queue (_dq_take/_dq_peek/_dq_left). _pick_ids is no longer a duplicate, it IS the declared array. Both
reports read the queue; the hard failure now judges pick_names too, and at the level the cell wrote it.

## Why the declarations are cleared per cell (do not remove this as redundant)

_pick_ids and _pick_names_decl are cleared at the top of the per-scenario loop, BEFORE _scenario runs, and the
verdict at the end of the cell reads those two holders rather than sc. That is deliberate and load-bearing: a cell
refused at setup by the engine/kind check never reaches the setup that fills them, and my first version read sc
directly, so it printed PICK_IDS UNUSED on a cell that had already been stopped and turned "0 failed" into
"1 failed". A guard that fires on a cell that never ran is worse than no guard. Measured on bf_966_pick: before the
fix, REFUSED with 1 failed; after, REFUSED with 0 failed on both sides of the patch.

## Measured

- lane_trap_pick_2957_2824_3042: 6/6 GREEN before and after, same picks taken.
- 21 of the 22 identity-pick files, run twice each with only the harness swapped: every row identical, not one
  verdict moved. hane540_v8, zz_designation_2935_dice, zz_designation_3084_dice, zz_net_destroyed_pick,
  bf_3059_3065_flip, tribsummon_2649_soul_crossing, swap_hero3_ss2_3273_3271, lane_pick_3158, zz_2805_pick,
  zz_2812_pickid, zz_actkind_p0 / _card_action / _direct_flip_body / _joey_flip / _native_flip,
  zz_pick_ids_probe, zz_pickids_route, bf_3069_arsenalsummoner, bf_966_pick, hero3154_woodsman_location.
- zz_2805 (12 cells): NOT established. The before run was cut at 8 cells by a 100s per-run cap (7 REFUSED, 1 GREEN,
  7 PICK_IDS UNUSED lines, all pre-existing).

## Two corrections to earlier claims in this file's history

1. The witness route: I first reported that the "seq" branch is the only one with both a prompt hook and a pump.
Amended: it is the only branch with a hook AND a pump, but its hook (14078) only forwards to _net_answer and reads
net_picks/net_answers. The pick_ids pile/list routes live in the hook set at 5478 in the shared setup. So the
witness needs any cell on a kind that calls _pump_choices whose card opens a real pile or list prompt, with pick_ids
at cell level and pick_ids_route naming that route. The population to choose from is the 65 cells that declare
prompt_picks on a pump kind, not the 18 seq cells.

2. swap_hero3_ss2_3273_3271 fires the old pump gap on both sides of this patch and its two cells are REFUSED. That is
a true positive (the pick really was never taken), not the witness. A reader who finds it should not conclude the
witness already exists.

## Not measured

The pump-gap direction: a prompt route takes the pick while the pump's own leftover report denies it. Argued from
the code (the pump gap read _pick_id_used, which the prompt routes never advanced), not from a run. No corpus cell
was found on a route that runs _pump_choices with a cell-level pick_ids declaration.

## Coverage facts used in the comments

48 cells in 23 files declare an identity pick (45 pick_ids, 3 pick_names); 12 declare pick_ids_route, 36 do not; 0
declare at step level. The 3 pick_names cells (lane_pick_3158 x2, hero3154_woodsman_location) name a PILE label
("Your Graveyard") that the declare path resolves. A card with no display name cannot be named at all (34, 2000
resolve to "(original card)"), and declare-dialog labels are decorated (" (opponent's) <name> ATK <n>"), so an
exact-label pick_names can only address a window whose label is the card name.
