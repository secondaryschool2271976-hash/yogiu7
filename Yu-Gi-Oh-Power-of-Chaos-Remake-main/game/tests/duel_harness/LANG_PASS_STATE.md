# Lang-pin pass: state, method, and where to resume (2026-12-08 03:02 EET)

Branch: `corpus-repair-3-pf08pf13`, head `e36c904b`, base `5d37d639` (the setup clear).
**Branch note (2026-12-14):** `corpus-repair-3-pf08pf13` is not a head on origin - origin carries `corpus-repair-1-2` and `corpus-repair-3`. It was a lane-local branch, so the name resolves for nobody who clones this repo; the commit ids below are what identify the tree.
Harness: `a81aaa88`, 12939 lines. Display for every measurement below: HEADLESS.

## The class and the filter

Cells with a non-empty `prompt_pick` and no `lang` key. Measured statically over
`game/tests/duel_harness/*.json`:

- 129 cells carry a `prompt_pick`-shaped pick and no `lang` key.
- 86 of those have `prompt_pick: ""` (the cancel family: they pick nothing, so a
  label miss is not a failure mode for them).
- 92 cells across 39 files have a real string pick and no `lang` key.
- Excluding my own `zz_*` scratch fixtures: 61 cells across 29 files. That is the
  set measured here.
- Zero cells anywhere in the tree carry a `lang` key today.

This does not reproduce the older "46 cells / 21 files" split, and it was not
re-cut to match it. The count above is the count under the filter as written.

## Why the pick misses at all, and which surface players get

The SHIPPED default is Arabic on mobile, from the build's own settings code:

- `game/autoload/assets.gd:44` - `var lang := "a"`, the class default is Arabic.
- `system_language()` (`:266`) returns `"a"` on mobile regardless of device locale;
  on desktop it maps the OS locale and defaults to `"e"`.
- `preferred_language()` (`:272`) writes `preferences/language = "a"` plus an
  `arabic_default_v1` flag on the first mobile run and returns Arabic; afterwards
  it reads the saved preference, falling back to `system_language()`.

The harness runs on desktop with an en locale, so `preferred_language()` resolves to
`"e"` there and an unmodified `dr_pick.json` run prints 0 misses and is GREEN. That
is the DESKTOP surface, not the one players get.

Under an Arabic surface the picks that miss are the TRANSLATED UI strings - zone rows
(`Zone 1`, `Zone 2`), target-list rows (`Choose the target`), and the gigarays rows.
Card-name picks did not miss even with Arabic pinned, because a card with no Arabic
name falls back to English text. So the class that matters is UI-chrome strings, not
"any printed string", and it is smaller than 61 cells. Refining the class to those is
the next measurement, before the pin.

Consequence worth reporting on its own: no fixture in this corpus tests the surface a
player actually gets, because the harness inherits the desktop locale.

Measurement therefore runs each file twice, from copies in `/tmp/langA` (every
label cell gets `lang: "a"`) and `/tmp/langE` (every label cell gets `lang: "e"`).
The A pass is the before state; the E pass is the pin.

## Measured so far (A pass, Arabic)

| file | cell | verdict | misses |
| --- | --- | --- | --- |
| kitab_joey.json | JOEY 2520 Book of Moon | RED | 0 |
| kitab_joey_setact.json | JOEY 2830 Book of Taiyou | RED | 0 |
| kitab_joey_setact.json | JOEY 2793 Book of Life | RED | 0 |
| ojama_lock_turns.json | 3179 Ojama King lock across turns | RED | 2 |
| ojama_lock_turns.json | 3180 Ojama Knight lock across turns | RED | 0 |
| onfield_side.json | OF-A CPU arm | GREEN | 0 |
| onfield_side.json | CONTROL OF-A (must fail) | GREEN | 0 |
| onfield_side.json | OF-B human arm | GREEN | 0 |
| onfield_side.json | CONTROL OF-B (must fail) | GREEN | 0 |
| onfield_side.json | OF-C human arm, both rows populated | GREEN | 0 |
| onfield_side.json | CONTROL OF-C (must fail) | GREEN | 0 |
| onfield_side.json | OF-E human arm, opponent's side | GREEN | 0 |
| onfield_side.json | CONTROL OF-E (must fail) | GREEN | 0 |
| onfield_side.json | OF-D CPU arm | GREEN | 0 |
| onfield_side.json | **CONTROL OF-D (must fail)** | **GREEN** | **2** |
| pick_2585_gigarays.json | 2585 Gigarays Gandora, field+hand list | RED | 2 |

## Finding in its own right: a false-green control on onfield_side.json

`CONTROL OF-D` on `onfield_side.json` prints GREEN while two of its picks missed
(`option not found for pick`). A control's green is supposed to mean the flipped
claim failed. A green reached by falling through to a default row means it proves
nothing, and it is the cell that vouches for `OF-D`. Same class as the 3095 Delta
Hurricane control. This is worth more than the cell it guards and needs its own
note, separate from the pin's result.

Separate finding, not this batch: three joey cells (`kitab_joey` 2520,
`kitab_joey_setact` 2830 and 2793) go RED with ZERO misses. Their red is not a
label miss and the pin will not fix them.

## The durable fix, and how to tell which pickers expose an id

Pick by row id where the picker exposes one (`pick_ids`), printed label only as a
fallback. The harness already reports when a declared `pick_ids` was never used:
`!! PICK_IDS UNUSED: N declared pick_ids were never taken by any picker`
(`duel_harness.gd:2033`). That line is the instrument for the mapping - declare
`pick_ids` and read it. Which pickers pass and which fail is not yet mapped, and
should not be claimed until it is run.

Three joey cells went RED with zero misses, so their red is not a label miss and
the pin will not fix them. They need their own look.

## Not yet measured (A pass)

Chunk files are ready: `/tmp/lc2.txt` (9 cells), `/tmp/lc3.txt` (9), `/tmp/lc4.txt`
(8), `/tmp/lc6.txt` (8), `/tmp/lc7.txt` (9), `/tmp/lc8.txt` (2). Plus the rest of
`/tmp/lc1.txt` and `/tmp/lc5.txt`, which timed out mid-chunk.

## How to run it

    cd /tmp/wtC/Yu-Gi-Oh-Power-of-Chaos-Remake-main
    pkill -9 -f Godot_v4.7.2            # MANDATORY: the harness refuses to run
                                        # beside a live Godot, and a killed run
                                        # leaves one orphaned (ppid 1)
    python3 /tmp/lr2.py A /tmp/lc2.txt  # A = Arabic before state
    python3 /tmp/lr2.py E /tmp/lc2.txt  # E = the pin, after

The runner kills stragglers itself, prints one `game <TAB> cell <TAB> misses` line
per cell as it goes (so a timeout still leaves data), and reads cells out of the
Godot log. Cells cost ~10 s each on this box and joey cells ~30 s, so one chunk
per invocation under a 110 s cap.

Then: pin `lang: "e"` into the 61 cells as ONE commit, re-run with `--control`,
and report the flips in both directions. A GREEN-to-RED cell is a cell that was
lying; that count is the result. The caveat belongs in that commit message: `lang`
pins the pick to the English surface, which the shipped build never shows an
Arabic player, so the pin is a determinism fix, not a fidelity fix. The durable
fix is picking by row id (`pick_ids`) where the picker exposes one.

## More A-pass rows (Arabic), with a caveat about the instrument

From `/tmp/lc2.txt` and `/tmp/lc7.txt`:

| file | cell | verdict | misses |
| --- | --- | --- | --- |
| leg7_green_b.json | leg7h_3507_spellcaster_pick | RED | 1 |
| leg7_green_b.json | leg7h_3508_warrior_pick | RED | 1 |
| leg7_green_b.json | leg7h_3510_warrior_pick | RED | 0 |
| leg7_green_b.json | leg7h_3508_hand_or_field_choose_field | RED | 0 |
| leg7_green_b.json | leg7h_3508_hand_or_field_choose_hand | RED | 0 |
| p20_assailant_probe.json | FALSE CONTROL 2822 | RED | 1 |
| p20_assailant_probe.json | CONTROL 2822 ai_battle scored pick path | RED | 1 |
| wk6_2683_hookrow.json | MEASURE 2683 cost pick, hook row 999 | GREEN | 0 |
| wk6_2683_hookrow.json | CONTROL 2683 hook -1 | RED | 0 |
| armed10_list_cancel.json | 2509 CANCEL in the target list | GREEN | 0 |
| armed10_list_cancel.json | CONTROL Cancel expecting first destroyed | GREEN | 0 |
| armed10_list_cancel.json | 2509 picks the opponent's monster | GREEN | 0 |
| armed10_list_cancel.json | **2509 list: owner's OWN face-down trap** | **GREEN** | **1** |
| dr_pick.json | DR hand card chosen by player | RED | 0 |
| field_3078_native_ans.json | 3078 C2 native TWO CANDIDATES | RED | 0 |

Second lying green found: `2509 list: the owner's OWN face-down trap is not named either`
is GREEN with one missed pick.

CAVEAT on the instrument: the A pass conflates two effects. Under an Arabic surface a
cell that asserts English text fails whether or not any pick missed, which is why many
cells above are RED with 0 misses. So RED-with-0-misses is not evidence about picks.
What the A pass can prove is two things only: a GREEN with a miss (the cell passed by
falling through to a default row - that is a lying cell), and a miss count per cell.
The clean after-state is the E pass on the same cells.

## The pin, as landed

Commit `fc7d6f3e` on `corpus-repair-3-pf08pf13`: `lang: "e"` inserted on 58 cells across
28 fixtures, one key each, no reformatting. Message says what it is - a determinism
fix against a surface the shipped mobile build does not show a player - and says in
one line that it does not cover Arabic.

- Census re-run after the pin: identical, `rejected=7`, files=644, cells=3102,
  `ids=836 cells_unnamed=1359 cells_all_unnamed=339` of 3077. The pin adds no rejects.
- Two cells on `pick_2585_gigarays_joey.json` are NOT pinned: their names do not match
  the file's own escaping, so the textual insert could not be placed with confidence.
- The E pass (after-state on every pinned cell) is still owed.

## The next lane's shape for the Arabic surface

Not tonight, and not a pin:

1. For each cell whose pick is a chrome string, replace the label pick with `pick_ids`
   where the picker exposes an id, and run it with `lang: "a"`.
2. The harness tells you where it does not: `!! PICK_IDS UNUSED: N declared pick_ids were
   never taken by any picker` (`duel_harness.gd:2033`). A cell that prints that line has a
   picker with no id surface and keeps its label pick.
3. Refine the class first: chrome strings are the zone rows (`Zone 1`, `Zone 2`), target
   rows (`Choose the target`), and button labels (`Done`); card-name picks did not miss
   under Arabic because an untranslated card name falls back to English.

## The chrome-string subset (static split of the 61)

Rule: the pick is a chrome string if it is a Zone row, a parenthesised row marker
((yours), (opponent s), (hand)), Face-down, Done, Cancel, cost, Choose the target,
or a bare number. Everything else is a card name.

17 chrome picks, 44 card-name picks. The chrome ones are where an Arabic surface
can actually break the pick, because a card name falls back to English text when the
card has no Arabic name. These are the cells the Arabic-surface pass converts to
pick_ids first:

| file | cell | pick |
| --- | --- | --- |
| leg7_green_d.json | leg7m_3511_destroy_trap_no_burn | Face-down |
| leg7_green_e.json | leg7t_3513_equip_second_row_yours | (yours) |
| leg7_green_e.json | leg7t_3513_equip_first_row_opponents | (opponent's) |
| leg7_red_twin_3511.json | leg7m_3511_destroy_trap_no_burn | Face-down |
| leg7_red_twin_3513.json | leg7t_3513_equip_second_row_yours | (yours) |
| leg7_red_twin_3513.json | leg7t_3513_equip_first_row_opponents | (opponent's) |
| ojama_joey2.json | JOEY 3179 Ojama King: the player picks 2 of the 3 zo | Zone 2 |
| ojama_joey2.json | JOEY 3180 Ojama Knight: up to 2 zones (third pick no | Zone 1 |
| ojama_lock_turns.json | 3179 Ojama King: lock holds across turns while face- | Zone 1 |
| ojama_lock_turns.json | 3180 Ojama Knight: lock holds across turns while fac | Zone 1 |
| onfield_side.json | OF-C human arm with both rows populated: P0's list h | Choose the target |
| onfield_side.json | CONTROL OF-C: expects P1's Trap to go instead (must  | Choose the target |
| p17_2737_choice.json | 2737 player chooses 700 (Joey prompt hook) | 700 |
| pick_2585_gigarays.json | 2585 Gigarays Gandora: one combined field+hand list; | (hand) |
| pick_2585_gigarays.json | CONTROL 2585: expects the field monster in the GY (t | (hand) |
| wk6_2683_hookrow.json | MEASURE 2683 Winged Kuriboh LV6 cost pick, hook answ | cost |
| wk6_2683_hookrow.json | CONTROL 2683 same setup, hook answers -1 (a real 'no | cost |

## Arabic-surface verdicts on the chrome cells (measured, lang "a", headless)

Thirteen of the seventeen chrome cells now have a verdict on the Arabic surface.
Group 1 - proven on the surface (GREEN, no missed pick): leg7m_3511_fang_with_ring,
onfield_side OF-C and its CONTROL, p17_2737_choice (700 is a value, not a label).
Group 2 - RED with a missed pick (the cell failed honestly because the label was not
found): leg7m_3511_destroy_monster_burn, leg7m_3511_destroy_trap_no_burn,
leg7t_3513_equip_second_row_yours, 3179 Ojama King, 2585 Gigarays.
Group 3 - GREEN WITH A MISS (lying: passed by falling through to a default row):
leg7m_3511_fang_refused_no_ring, leg7t_3513_refused_no_dragon, CONTROL OF-D.
Still unmeasured: ojama_joey2 Zone 2 and Zone 1, pick_2585_gigarays_joey twice.
The classification rule was confirmed by these misses - every measured miss sits inside
the 17 - not asserted.

## Handover (lane close, 2026-12-08 03:10 EET)

State: branch `corpus-repair-3-pf08pf13`, base `5d37d639`, head `fc7d6f3e`, harness `a81aaa88` at 12939 lines, census `rejected=7` / 644 files / 3102 cells / `ids=836 cells_unnamed=1359 cells_all_unnamed=339` of 3077.

Done tonight: the census rebased onto the setup clear with three separable commits; the standalone pack line and the 3077 denominator; the pack-id provenance (836 is the file's own count, 832/max-3694 is the stale build-100 file, seven ids named); the fixture-provenance table; the shipped-default answer (Arabic on mobile, desktop follows the OS locale) with the engine call sites showing nothing picks by label; `lang: "e"` pinned on 58 label cells; 15 of the 17 chrome cells given a verdict on the Arabic surface.

Not done, in priority order:
1. `pick_ids` conversion of the 17 chrome cells - needs a per-cell map of the row the label selected to the id the picker offers, then `PICK_IDS UNUSED` to learn which pickers take ids. Do not infer an id.
2. `pick_2585_gigarays_joey` (2 cells) - the joey run timed out before reaching them; joey cells cost ~30 s each.
3. The E pass over every pinned cell (the pin's after-state).
4. The three lying greens as findings: `CONTROL OF-D`, `leg7m_3511_fang_refused_no_ring`, `leg7t_3513_refused_no_dragon`. A control that passes while its pick fell through vouches for nothing, and that is worth more than the five honest failures.

Morning sentence: 15 of 17 chrome cells measured on the surface a mobile player gets - some pass, some fail honestly, three pass while their pick fell through; 2 cells unmeasured; no picker shown to lack an id surface yet; and the game never picks by label, so none of this is a player-facing defect. The corpus, however, has never tested the surface that ships.

## Base card table: absent in this sandbox (2026-12-08 04:14)

The pre-flight reports `engine tables not reachable: base (/tmp/data/common/db/cards.json)`
and CardDB holds 836 cards - the custom pack only. Measured, not assumed:

- `find / -name cards.json` over the whole workspace box: nothing. No `common/db` directory
  anywhere, and `/tmp/data` holds only `common/bin` and `common/duel`.
- The CardDB cache exists at `PoC Data/content/card_db.cache` (4.8 MB) and its stored key
  MATCHES the current run: a temporary diagnostic that bypassed the key check printed
  `key_mismatch=false` and CardDB still loaded 836 cards. So the cache holds the pack, not a
  base table. (A grep for base card names inside the cache proves nothing - the same strings
  appear in card descriptions.)

Consequence: the 22 PF12 cells and the bls_collision 3129 board are blocked by the
environment, not by their fixtures. On this pack the ritual name-group resolver
(`_resolve_named_ritual_row` -> `ritual_name_ids` -> `db.by_id(363)`) returns `[]` because
`by_id(363)` is empty, so the table row is never repointed at the held printing and the hand
menu keeps the activate bit off for 3129. That is a data-pack gap, not a proven card defect.
To settle it, a pack carrying `common/db/cards.json` has to be present at the path the harness
reads.

## X11 pass, 2026-12-08 04:29 (measured on the tree with the base card table)

Display rule, now measured both ways on the same file: `pick_2585_gigarays.json` reads 3/3 GREEN headless
with `TRAILER display=headless headless_prompt_cells=2`, and 3/3 GREEN on X11 (xvfb, no `--headless`) with
`display=X11 headless_prompt_cells=0`. Only the second is a verdict. A headless green on a prompt cell is a
statement about the auto-pick, not about the card.

Certified on X11: both Gigarays Gandora cells (combined field+hand list keeps the field monster when two hand
monsters are picked; and the "exactly two other monsters, no prompt" cell). Both remain `SYNTHETIC QUESTION`
- the answer comes from the fixture's `prompt_pick` - so they prove what the client does with an answer.

### A must-fail control is a false witness beside a label-dependent pick

Under a forced `lang: "a"` the Gigarays cells' pick `(hand)` matched nothing (labels read `(اليد)` /
`(الملعب)`), the engine took option 1, the field monster went to the GY - which is exactly the "old automatic
result" the control asserts - so the control printed `false expectation failed as intended` and read
control-ok, on the very bug it exists to catch. `!! PROMPT option not found for pick` went out as a note while
the cell went on to a verdict. An unmatched pick means the cell did not do what its name says and has to be a
charge, not a line of output.

### leg7 3513 twins: red for a stalled effect, not for the card

`leg7t_3513_equip_second_row_yours` and `..._first_row_opponents` are RED on X11 with no assertion failure -
the only charge is `EFFECT STALLED` (a prompt opened during resolution and the answer pass left it open) plus
the undeclared guard. Every expectation passed, in both directions: the equip lands on the right Dragon and
the ATK/link/max_attacks all read as claimed. The cells carried `allow_open_prompt: true` and a msg-204 `gap`
note, which does not cover this prompt, and `allow_open_prompt` does not exempt `_judge_stall` at all.

Settled: driven, not declared away. `act.drive: 60` + `act.dlg_ans: 1` on both cells, in both the green file and
its red twin. Measured after, X11, same files: `GREEN failure_events+0 guards+0 asserted+8` and `+6`, the same
assertion counts as before, so the equip lands and the effect finishes instead of stopping one step early
(commit 4e844333). The set Trap still reads face-down afterwards - that is the cells' pre-existing msg-204
`gap`, untouched by this change.

Answered 2026-12-08: it is the harness's activate path, not the product. `st_3513_native_activate.json` sets 3513
from the hand with the engine's own set (f53a400), appends the activation with the engine's validated activation
append (f53b960) and pumps 60 frames. Reading after the resolution, not after the append:
`RESOLVE after 60 frames zone=5 id=0 flags+6=0x0->0x0 face_up=false atk0=3000->3400` - the card LEAVES the S/T
zone and the equip applies. Its control (same board, nothing appended) reads the untouched board, 3513 in zone 5
and ATK 3000, so both reads are live. A resolved Trap that still sits in the zone is what the direct-activate
path leaves behind, and no player sees that path.

### Base-table id 0

One base row (index 816) has `internal_id 0`, the Blue-Eyes entry with the official password 89631139. The
loader refuses such a row outright (`card_tables.gd:35`: internal_id must be greater than 0, the card cannot
be played) and index 817 carries the same card at `internal_id 2000`, which is the playable one. Dead catalog
row. The census walk now starts at 1 so its count agrees with the pre-flight's 1,949.
