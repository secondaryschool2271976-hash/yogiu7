# Harness instrument, 2026-12-09 (lane: harness-instrument)

Branch `lane/harness-instrument-2026-12-09`, **cut from `notes/coin-call-hero-audit` at `cd955421`**.
`lane/fieldzone-audit` (`bd461cac`) was **not** taken: its only harness change is the 8-line activate-op
zone 5..10 guard, which no cell in this lane needs. Nothing here touches `main`, `master` or `build-135`, and
no card code, card-effect table or other lane's doc was changed. Release publishing is not this lane's.

Harness md5 before this lane's changes: `3f29005bb0963558b7c32c1699f9b813`, 15,614 lines.

## 1. `st_native` step op `direct_attack` - declare an attack on the PLAYER

An attack declared at the player is not a `attack` with a different zone: the engine routes it through
`_m_battle_direct` (0xa114c0 |= 0x2804) and asks its own Yes/No (msg 0xdf) before the damage. The `attack`
op could already land one, but only because the port answered msg 0xdf itself, so a cell was green on an
answer nobody had declared. `direct_attack` declares the attack at the player, answers 0xdf as the cell's
credited declaration, and prints the route.

```json
{"op": "direct_attack", "p": 0, "z": 0, "frames": 60,
 "dlg_ans": 1, "bp_ans": 1, "designate_frames": 30,
 "expect_legal": true, "expect_route": 0x2836, "mask_has": 4}
```

Keys: `p` (attacker's player), `z` (attacker's zone), `frames`, `bp_ans` (battle-phase prompt answer),
`dlg_ans` (the msg 0xdf answer, default Yes), `designate_frames`, `expect_legal` (assert the engine's own
predicate `f571600(p,z)`), `expect_route` (assert `0xa114c0`), `mask_has` (assert a bit of the attacker's
action mask `f570cb0` - the 0x4 attack bit exists only IN phase 3, so do not assert it before the phase entry).

Prints: `ST_NATIVE direct_attack legal=... f571600=... opp_monsters=... atk_mask=...` and
`ST_NATIVE direct_attack route a114c0=... direct_bit=... msg_df_seen=...`.

Worked example, cell `lane_hi_direct_attack_396.json` (3 cells, all green): 396 Leghul (300 ATK) attacks the
player while P1 holds 2000 Blue-Eyes in face-up Defence.
- measured: `p1.lp 7700`, `p1.field.0 2000` (the defender is untouched), `route a114c0=0x2836 direct_bit=4 msg_df_seen=true`.
- msg 0xdf literal read from the pack: "This monster can attack to your opponent's LP directly. Would you like to do so?"
- control 2555 Elemental HERO Avian: `legal=false f571600=0 direct_bit=0`, LP unchanged (GREEN, 4 asserted).
- control `expect_legal:false` on the Leghul board: the predicate assertion is the thing that bites (GREEN, 3 asserted).

The reader `pN.direct.Z` was reading `CustomCardEffects.can_direct_attack` alone, which knows only the custom
layer and reads false for a native direct attacker (Leghul 0x18c). It now reads the engine's own `f571600`
and falls back to the custom call only if the method is absent (line 9211).

## 2. The equip designate window (msg 101) and the dlg_ table from `--data`

Two separate gaps, both closed.

**(a) Answering the window.** `declare`/`designate` on the step names the target; the harness writes the row
into the engine's declare holder and answers Yes, and credits that answer as the cell's.

```json
{"op": "hand_activate", "card": 1422, "frames": 60, "dlg_ans": 1,
 "designate": [{"p": 0, "z": 0}]}
```

The window is **never observable as an open dialog record**: the port closes it inside one frame, so a click
feed gated on "is the window open" clicks nothing (measured, six probes). The feed therefore clicks on every
frame while a pick is outstanding and retires the pick either when an observed window closes or after
`designate_frames` (default 30), printing `DESIGNATE fed N frame(s) ...`. That line is the evidence, not a
held window. A leftover pick is a guard, never a silent success.

**(b) Literals from the pack.** Dialog text now comes from `--data` (`<data>/common/db/dlg_<lang>.json`, falling
back to `eng`), read by `_dlg_pack_text(msg)` (line 10079); `autoload/assets.gd` is untouched.
Msg 0xdf and msg 101 both print their real pack text now.

Worked example, `lane_hi_designate_1422.json` (4 cells, all green):
- 1422 Lightning Blade on 261 Little Swordsman of Aile: `ST_EQ eq0=1 link0=500 atk0=1100 base0=800`.
- 1422 on 40 Celtic Guardian: `atk0=2200 base0=1400`.
- no-designate control on the same board: `eq0=0 atk0=800` (GREEN, 2 asserted).
- 179 Arlownay (not a Warrior): the engine refuses the link, and the cell's claim that it linked is the red control (GREEN).

**The +300 is not a defect.** 1422's loaded text says "+800 to the equipped monster and -500 to all WATER
monsters on the field", and the engine table agrees (`duel_port_c.gd`, `0x58e`: `da = 800` when
`type_id & 0x1f == 0xf`). 261 is WATER, so 800-500 = the 300 measured; 1600 was never reachable on that board.
The 40 cell is the same card on an EARTH Warrior and reads the full +800.

## 3. Counter reader for a kind other than `spell`

`pN.counter.Z` was spell-kind only. `pN.counter.Z.<kind>` reads any kind in `CustomDuelOps.COUNTER_KINDS`
(`spell`, `reflector`, `balloon`); an unknown kind is a named guard plus an instrument guard, and the read is
null rather than 0.

```json
{"p0.counter.5.reflector": 1, "p0.counter.5": 0}
```

Worked example, `lane_hi_counter_2752.json` (2 cells, green): 2752 Magic Reflector's counter reads
`COUNTER p0 z5 kind=reflector -> 1` while the spell-kind reader reads 0, both asserted in one cell; the red
control claiming 0 on the reflector kind bites.

## 4. `pN.eq.Z` - was the equip linked

`duel.m.u16(DuelMem.zone(p,z) + 0x88)` is the engine's equip link count, the word `f546470` walks when it
applies equip bonuses. It is the reader for "the equip is LINKED", as opposed to "the card is on the field".

## 5. The AUTO-ANSWERED false positive on `declare_picks` (fixed 2026-12-09)

`_answer()` is the choke point that writes a declared row into `dialog_open["declare_holder"]`. It popped the
row and **did not credit `_decl_consumed_dlg`**, so a cell that declared exactly one row credited nothing:
`credited_dlg=0`, an `AUTO-ANSWERED PROMPT` accusation from `_resolve_accusations`, and an
`UNCONSUMED DECLARATION` line - on cells whose measured value tracked the row they declared. Reproduced on
2737 with `declare_picks: [0]` (lp 8000->7900, attacker 2400->2300, both following row 0). Now credited at the
write site for `declare_picks` (line 10164) and `pick_ids` (line 10147),
and the declare-picker route asks whether a row was declared **before** popping it (line 13506).
Repro cell `lane_hi_declarepick_repro.json`: `credited_dlg=1`, no accusation, GREEN on `p0.lp 7900` /
`p1.atk.0 2200`.

Rule, also in the harness README: a cell that declares a pick and measures a value that tracks its row owns
that window, and the flag alone does not prove the engine chose.

## 6. `destroy` vs `send_gy` - measured, for the lanes blocked on "sent to the GY"

Both are `st_native` step ops (`z`, `p`, `frames`); `destroy` goes through `CustomDuelOps.destroy_zone` and
`send_gy` through `send_zone_to_gy`. They are not interchangeable: with 2769 Fatal Abacus face-up,
`destroy` on p1's monster fires the sent-to-GY trigger (p1.lp 7500, grave=[2000]) and `send_gy` moves the same
card and fires nothing (p1.lp 8000). Cell `lane_hi_sendgy_2769.json` carries both plus a no-2769 control.

## 7. Comment and README corrections

- The filler deck is 2521 Bottomless Trap Hole (a Trap) and 2522 Brain Control (a **Normal Spell**) alternating;
  it is not "40 stand-in Traps". Fixed in the PF24 comment (line 1425), the SETUP print comment
  (line 3380) and the harness README's `c`-byte line.
- README gained the "declares a pick and measures a value that tracks its row" rule.

## 8. Regression over other lanes' cells

Cells taken from the branches that wrote them and run on this tree (`--game=yugi`, pack md5 checked per cell):

| cell | from | result |
| --- | --- | --- |
| `lane_fz_2645_real.json` (3) | 939276df | 3 GREEN |
| `coin_call_2877_kryuel.json` (3) | 0bfcc903 | 2 GREEN, 1 control "CONTROL BROKEN" (its own expect_fail control passed, which the harness reports as a broken control, not as a card verdict) |
| `hero_lane3545_atk.json` (4) | ff42728d | 3 GREEN before the run hit this lane's 112s wall |
| `lane_t1_validate.json` (4) | 78015818 | not run yet |
| `deadlane_1350_megacyber.json` (2) | 388ea17a | not run yet |

No cell that ran changed verdict because of this lane's changes: every one of them measured the same board it
was written to measure. The two unrun files are listed here rather than implied green.

## 9. Line numbers changed (duel_harness.gd, 15,614 -> 15,863 lines)

- `_counter_read()` + `pN.counter.Z.<kind>`: line 11450 (bad-kind guard 11456)
- `pN.eq.Z` reader: line 3598
- `direct_attack` op: line 9206; `pN.direct.Z` reads `f571600`: 9211
- designate: `const DESIGNATE_MSGS` 10066, `_designate_window_open` 10106,
  `_dlg_pack_text` 10079
- declare_picks / pick_ids credit: 10164 / 10147; `had_row` 13506
- comment corrections: 1425 (PF24), 3380 (SETUP print)

Run line (from `game/`):

```
xvfb-run -a <godot 4.7.2> --rendering-driver opengl3 --audio-driver Dummy --path . \
  res://tests/duel_harness/duel_harness.tscn -- \
  --data=<pack> --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

## 10. Superset check against cd955421 (the tree the lanes were measured on)

`pick_loc` was read at `cd955421:9458` and this lane's designate feed replaced the block around it, so the key
vanished from the code and from `KNOWN_KEYS` - 32 equip cells would have printed `UNKNOWN STEP KEY` on this
branch. Restored. After that fix, the key diff between `cd955421` and this branch, over every
`stp.get("<key>")` / `stp.has("<key>")` in the file:

- keys read at `cd955421` and NOT read here: **none**
- keys read here and not at `cd955421`: `designate`, `designate_frames`, `expect_legal`, `expect_route`
- `KNOWN_KEYS` entries lost: **none**; added: `pick_loc`

So this harness is a superset of the one the lanes measured on, and a cell written on either tree runs here.
Note for the next lane that adds a key: scenario-level keys are checked against the static `KNOWN_KEYS` list,
while step keys are checked against a set derived from the file's own reads (`ACT/STEP KEYS: N handled keys`
in the log). That asymmetry is why a deleted step key reads as `UNKNOWN STEP KEY` while an implemented
scenario key can still be rejected as unknown (`opd_seed`).

## 11. The designate click frame: what the slot readout actually said (2026-12-09)

The designate feed printed `raw_id` from `CustomDuelOps.raw_id(eng, eng.f5419b0(p, loc, i))`. `f5419b0`
returns the slot's **address** (`0xa1195c + (loc + i) * 0x94 + side`, `duel/core/duel_prims.gd:130`) and
`raw_id` masks its argument with `& 0xfff` before `id_of()` (`duel/core/custom_duel_ops.gd:796`), so the
print masked the address and reported `raw_id=65535` for **every** slot, full or empty. The spells-1 lane
read that as "the click lands on an empty slot". It was the print, not the board.

The print now reads the slot entry itself:

```
DESIGNATE click frame (timeout): slot p0 loc0 i0 entry=0x0000c006 idx=6 id=261 flags=0x03
DESIGNATE click frame (timeout): slot p0 loc0 i0 entry=0x0000c01d idx=29 id=179 flags=0x02
DESIGNATE click frame (timeout): slot p0 loc0 i0 entry=0x0000c061 idx=97 id=40 flags=0x03
```

`entry` is the raw `u32` at the slot address, `idx = entry & 0xfff` is the card index the engine's own
selection filter reads, `id` is that index mapped to a card id, and `flags = m.u8(addr + 6)` is the zone
flags (bit 2 face-up, bit 1 position). The `card` field the feed hands `set_frame_input` is now the card
**index** (`f541a90`), not the address. The click itself never depended on that field: the engine reads the
hover words `set_frame_input` writes (`0xa161a4/a8/ac`, `duel/core/duel_base.gd:268`).

### A set S/T card cannot be designated by the msg-101 window

`f568ac0` (`duel/core/duel_port_l.gd:530`) accepts a pick through `f57a060(0xe000e0)`, and the back-row
branch of `f579630` (`duel/core/duel_port_n.gd:293`) requires, for a face-**down** card, the mask bit
`2 << shift` (shift 0 for p0, 16 for p1). `0xe000e0` carries only the face-up bits (`0xe`, and `0xe0000`
for p1), so the window can only ever take a **face-up** S/T card. A lane that points a designate at a set
trap will see the window stay open to the end of the cell no matter which `loc`/`i` it clicks: that is the
engine's target filter, not the harness's addressing. Read `flags & 2` in the printout above before
concluding the click missed.

## 12. Consuming a declared answer inside the act (2026-12-09)

The spells-2 lane measured 1550 and 1213 three ways (answers at scenario level, answers plus list_picks on
the act and on the step, designate on the step) and every one ended with `WINDOW ANSWERED AT CELL END: 1
answer(s) consumed by the end-of-cell pump, not by the act`. Their window opens after the step's frames have
run out, so the end-of-cell pump answers it when there is no resolution left to feed. 300/1422/1160 go green
because their pick only links and adds ATK; 1550 has to attach itself and 1213 has to swap control.

Two changes, both inside the `st_native` step loop:

* **ANSWER TAIL.** A step that declares answers or picks and still holds them when its frames run out keeps
  running through the same feed and the same `_pump_live`, up to `answer_tail_frames` (default 120), and says
  which consumer took it: `ANSWER TAIL: consumed inside the act at frame N`. If the budget runs out first it
  says so and leaves the rest to the end-of-cell pump, so a cell never silently reads the aftermath.
* **THE DESIGNATE CLICK IS FED FOR THE WHOLE STEP.** It used to retire after `designate_frames` (30) frames
  counted from the first feed, so a window that opens late in the resolution found the click already
  withdrawn. It now retires when an observed window closes, or on the step's last frame.

### Card ids in a cell are `internal_id`, not `index`

`cards.json` rows carry both. The duel and every cell speak `internal_id`: 1004 is Remove Trap (a spell),
328 is Dragon Capture Jar (a trap), 305 is Insect Armor with Laser Cannon, 1422 is Lightning Blade. The
`index` column is a file position: index 1004 is Mountain, index 328 is Thousand Dragon. A cell written from
the index column declares a different card than its name says, and the pre-flight names it `PF-PACK UNNAMED`
when the id exists in neither column.

### A face-up Trap cannot be designated by the msg-107 window

`0x6b` (107) is opened only at `duel/core/duel_port_k.gd:1035` (f565aa0) and accepts a pick through mask
`0x60006` plus filter `f550490`. A face-up Trap fails twice: `f579630`'s z==5 branch needs mask bit
`8 << shift` when the card's type is 21 (`0x60006` carries only the face-down bit and the face-up non-trap
bit), and `f550490` (`duel/core/duel_port_g.gd:1064`) returns 0 outright when `flags & 2` and
`ctype(index) == 0x15`. A cell that aims this window at a face-up Trap will watch it stay open for the whole
step, which is the engine's rule and not a missed click.

### Measured: the back-row designate click does land (1004 Remove Trap onto a face-up Trap)

`lane_hi_remove_trap_1004.json`, measured on this tree:

* p0 z5 holds 1004 Remove Trap SET (`c: 1`), p1 z5 holds 328 Dragon Capture Jar face-up. The step is
  `{"op": "activate", "z": 5, "designate": [{"p": 1, "loc": 5, "z": 0}]}` - a FLIP activation, not
  `hand_activate`. `hand_activate` on a normal Spell prints `mask=0x10 set=true` and SETS the card instead,
  so no window ever opens and a cell built that way measures nothing.
* Result: green. `ST_NATIVE after activate` shows `P1 ... gy=[328]`: the click took the face-up Trap and the
  trap left the field. The click reaches the back row.
* The same shape with a face-up SPELL (1422 Lightning Blade) in p1 z5 leaves the window open and the spell
  untouched. So the window Remove Trap opens takes a face-up TRAP only; the "Designate the Spell card that
  you wish to destroy" literal belongs to a different card's window (the mask `0x60006` / filter `f550490`
  pair above), and a cell must match the window to the card that opened it, not to the literal alone.
* A declared `answers: [0]` on the trap cell went UNUSED: the click consumed the window, so nothing was left
  for the answer or the tail to take. That is the separation worth keeping in mind - the click is what
  resolves a designate window, and an answer only steps in when no click lands.

### `designate_frames` is retired, and the old print lied about it

The designate click now runs for the whole step, so the key is no longer read and a cell that still
carries it is rejected as `UNKNOWN STEP KEY 'designate_frames'`. The retirement print also used to say
"fed 30 frame(s)" because it printed the configured number instead of the frames actually fed: on a
200-frame step the click was fed 200 times and the line still said 30, which read as "the click retired
after 30 frames". It now prints the real count: `DESIGNATE fed 200 frame(s) of click to p1 loc5 i0 ...,
the whole step`. A lane that saw "fed 30 frame(s)" on harness md5 b27460d6 was reading that stale text,
not a retired click.

### PF16: `act.card` must be declared in hand

The pre-flight rejects a cell whose `act.card` is not in the acting player's hand, even when the step
activates that card from a zone: `act.card=1004 loc='hand' :: the card is not declared in hand`. A
flip-activation cell therefore declares the card in `hand` as well as placing the set copy in the field,
or the act stops before it does anything and the cell measures nothing. Measured 2026-12-09 on
`lane_hi_remove_trap_1004.json`.

### The designate window is resolved by an ACCEPT, not by the click (2026-12-09)

Same board, three steps, `probe_1004_click.json` (p0 z5 = 1004 set, p1 z5 = 328 face-up Trap):

* step with `designate` + `dlg_ans: 1`: trap destroyed, green. `dlg_ans` answers the open dialog every
  frame, and that answer is what resolves the pick - the hover only puts the cursor on the card.
* step with `designate` only: `DESIGNATE window msg=129 literal='Select 1 face-up Trap card for
  destruction.' -> clicking p1 loc5 i0 (card 328)`, the hover sits on the right card for 320 frames, the
  window never closes, `PROMPT LEFT OPEN` at the end, trap survives. This is the red every lane hit.
* step with `designate` + `answers: [0]`: the same, and the answer tail holds the answer for 120 extra
  frames without consuming it, because the answer pass only runs on a window it has not already seen.

One window instance that stays open until something accepts it: not a double open, not a race.
`_designate_window_open` keeps returning true, which is why the old timeout line claimed "the window never
showed as an open dialog record" after printing that very window.

The feed now sends the accept itself once the cursor has been on the target for two frames:
`DESIGNATE accept 1 sent to the open window msg=129 with the cursor on p1 loc5 i0`, then
`DESIGNATE consumed msg=... -> p1 zone 5: the window closed after the click`. `designate_accept` (step or
act level, default 1, `-1` disables) picks the value. No cell needs `dlg_ans` for a designate window.

## 13. Cell mechanics that red a working card (measured 2026-12-09)

* **`c` in a field entry.** `0` face-up attack, `1` face-up defense for a monster and face-down for an S/T
  card, **`11` face-down defense**. A card that gates on a face-down monster needs `c: 11`; `c: 1` lands
  face-up and the gate never opens. Verified: p1 z0 card 5 with `c: 11` prints
  `FIELD CHECK p1 z0 declared=5 got=5 up=false (c=11)` (`probe_fd_monster.json`).
* **A turn-gated card needs the `next_turn` OP, not the `turn_no` key.** `next_turn` flips
  `0xa133f2 & 1`, bumps the turn counter and issues the engine's turn-start command (0x01); `turn_no` moves
  the counter only, so a card gating on `turn_player == opponent` stays shut. Use
  `{"op": "next_turn", "n": 1}` in a step.
* **An activation that asks a Yes/No question needs `answers: [1]`.** With nothing declared the engine
  answers No by default (msg 196, `PUMP GAP`) and the card does nothing, which reads as a card failure.
* **Two readers, two shapes:** `pP.zflag.Z.NAME` returns a bool, `pP.pflag.NAME` returns 1. A cell that
  declares the wrong literal reds a working card.
* **A designate window needs no `dlg_ans`.** The feed sends the accept itself (section 12); a cell that
  declares `dlg_ans` gets `AUTO-ANSWERED PROMPT` on its verdict line even when the card resolved.

### More readers that red a working card

* `grave.has:ID` returns a **bool** (true), not 1. A numeric expectation reds a card that worked.
* `pP.atkpos.Z` is a bool like `zflag`; `pP.pflag.NAME` returns 1. Three shapes now: bool, bool, 1.
* **Card names come from the run, not from memory.** Every log prints `cards: ["<id>=<name>"]` for the
  cards a cell deals; a row written from an assumed name can measure a different card than it claims
  (id 1550 is Dragonic Attack in this pack, not Premature Burial).
* **ST_EQ's `atk0` is live.** It calls `eff_atk` -> the engine's `f546470(p, z, out)` recompute
  (`custom_duel_ops.gd:1136`), so an equip link that grants ATK shows in the same line
  (`eq0=1 link0=500 atk0=1100 base0=800` on the 1422 cell). No cache to refresh, no recompute op.

### The control shape for a designate card

Aim the SAME board's designate at a different legal target, and the cell must fail because the effect did
not happen - not because the window was left open. A control that only drops `designate` proves the cell
can fail, not that the target mattered.

## 14. Named gaps measured, not inferred (2026-12-09)

* **No opponent-hand selection window.** `probe_1070_hand.json` (1070 Confiscation, `list_picks: [0]`
  declared): the cost lands (`P0 lp=7000`) and no list ever opens - `PUMP GAP`, `UNUSED DECLARATION ... 1 of
  1 declared list_picks were never used`, `credited_list=0`. The harness's list handling reads only
  `mode`, `loc`, `closing` and `custom_pick`, and nothing opens a hand view, so this is a missing route
  (the same class as the chain window), not a missing key.
* **Activate-then-real-turns has no act.** `auto_turn` does run real phase transitions
  (`AT fN state= turn= turn_p= phase=`), but it is an act kind, not a step op, so a cell cannot activate a
  card and then run N real turns in one act. The `next_turn` step flips the turn player and issues the
  turn-start command without the phase walk. 1230 Nightmare's Steelcage and 1548 sit on this.
* **1258 is a real card with blank text in the pack.** `cards.json` internal_id 1258, password 22610082,
  category spell, `names.eng` and `descriptions.eng` both empty. The password is The Mask of Remnants
  (Normal Spell: shuffle itself into the Deck, or take control of the monster it equips when put into play
  by Masked Beast Des Gardius). So the slot is not a deliberate hole - the entry exists and its text was
  never filled - and activating it is a no-op by the card's own text.

### monster_attr witness table (measured 2026-12-09, `probe_attr_and_2887.json`)

Read with `pP.attr.Z` (`CustomDuelOps.monster_attr`, custom_duel_ops.gd:997) on a plain board, values
printed by a deliberate 99 expectation:

| card | id | attribute read |
| --- | --- | --- |
| Dark Magician | 34 | 2 |
| (monster 81) | 81 | 2 |
| Celtic Guardian | 40 | 5 |
| Feral Imp | 5 | 2 |

So 34 and 81 are **not** attribute 1, which is why two copies of either left 3067 Ray of Hope's gate shut
while the grave count read 2. A fixture for an attribute-1 card needs a monster that actually reads 1; the
ids above are the witnesses for 2 and 5, and any other attribute must be measured the same way rather than
assumed.

### The designate feed answers any open dialog, and says so when the window is new

`_designate_window_open` keys on `DESIGNATE_MSGS` plus a literal prefix, so a window outside that list
(1421's return window, msg 235, whose literal loads empty) never got the accept and the engine answered it.
While a designate pick is outstanding, any open dialog is now treated as the window and answered, and a
window outside the list prints
`!! DESIGNATE window msg=N is NOT in DESIGNATE_MSGS and its literal is '...': the feed answers it anyway`.
That line is how the list gets extended from evidence instead of from the windows someone happened to see.

## 15. Blank cards in the base pack, and what an accept actually commits

**Blank cards** (`/tmp/data/common/db/cards.json`, 1114 rows): four rows have an empty eng name AND an empty
eng description - internal_id **1250, 1251, 1257, 1258**. Nine have an empty description: those four plus
1903, 1920, 1921, 1922, 1923, where 1920-1923 are token slots and empty is correct. All four blanks are in
the base pack only; `assets/cards/extra_cards.json` has none and does not contain them. So 1258 is one of a
cluster, not a one-off.

**The accept does not commit by itself.** The answer reaches the port's selection routine, which calls
`f564ef0(e, p, z)` (`duel/core/duel_port_k.gd:769`), and that has three gates:

```
if f54f910(m.u16(e), p, z) == 0: return 0          # the effect's own target validator
if _k_player(e) == 0 and f579890() == 0: return 0  # f579890 reads 0xa114a8 & 0x201: the CLICK bits must still be set
f564e70(e, p, z)                                    # the commit
```

So a designate can close the window on the right card and still commit nothing: either the effect's own
validator refuses that location, or the click state was gone on the frame the accept landed. That is the
shape behind "monster-zone targets apply, S/T targets do not" (1213/1181 vs 1539/1158). The probe that
separates them: print `0xa114a8`, `m.u16(e)`, the `(p, z)` passed and the return of `f54f910(effect, p, z)`
at the accept, for a monster-target window and an S/T-target window in the same run.

### Only a window the engine is asking a TARGET in is answered

"Any open dialog" was wrong in the other direction: spells-2 measured msg 235 on 5451e4a6 - a DISCARD prompt
("Discard from your hand.") - and the feed would have answered it as if it were a designation, while the
loud line invited the next lane to add 235 to `DESIGNATE_MSGS`. The state that says "this is a target
question" is the engine's own selection mask: `f57a060` ORs the requested mask into
`ui_target_selection_mask` when a selection routine asks. The feed captures that value when the pick starts
and only treats an open window as the designate window when the mask has moved since. Otherwise it prints
`!! DESIGNATE msg=N literal='...' is open but the engine has NOT asked for a target ... do not add this id
to DESIGNATE_MSGS` and leaves the window alone.

**Open question from the A/B on this build** (`probe_1004_accept_ab.json`): both the normal 1004 cell and
the same cell with `designate_accept: -1` are green, and neither prints an accept line - i.e. the click
alone took the trap. That contradicts the earlier `probe_1004_click.json` run where the same board with
`designate` only stayed open and the trap survived. The patches between those runs should be inert when no
accept fires, so one of the two readings is wrong and the next run should settle it before any lane leans
on "the click alone is enough".

### Deck fixtures: the shape is the pair, and a flat row is refused on purpose

`deck_top`, `deck_only`, `deck_extra`, `hand`, `grave`, `banish`, `fusion`, `summon_post`, `gy_post` and
`bd_gy` are all **two-row** keys: `[[player0 ids],[player1 ids]]`. A flat row is refused by PF03 -
`must be [[player0],[player1]]; the loader indexes [0] and [1] and reads a card id where a row belongs` -
which is what a lane reads as "deck_top aborts at 0.0s". The instrument is right and the cell is the thing
to fix: `"deck_top": [[1003],[]]` puts the card on top of player 0's deck.

Verified both ways on this tree (`probe_deck_1040.json`): the pair shape is green - 1040 Fusion Sage draws
the declared top card, log line `deck_top engine p0: card 1003 at deck index 0 (was 0)` - and the flat shape
is refused at pre-flight with the message above. So there is no deck-seeding gap: there is a shape rule, and
`pN.deck.has:ID` / `pN.deck.count` are the readers for a deck-search cell.

### Next queue item: the repeated-dialog / multi-select loop

958 Black Illusion Ritual (Level-1 tribute in hand) opens dialog #2 repeatedly and the declared `answers`
list is consumed once, leaving the window open at `choice_steps=10`; 1024 Soul Release's "up to 5" behaves
identically. The open decision is the policy, not the code: when the declared answers run out and the SAME
msg repeats, either reuse the last declared answer (and print that it was reused) or keep refusing. Reuse is
what a player does; refusing is what a strict fixture wants. That choice should be made before the loop is
built, because it changes what a cell means.

### Repeating windows: the last answer is reused, with two guards

958 Black Illusion Ritual and 1024 Soul Release ("up to 5") open the same dialog repeatedly; the declared
`answers` list was consumed once and the run ended with the window open at `choice_steps=10`. The pump now
reuses the last declared answer when the SAME msg id opens again, and prints
`LIVE_CHOICE reused answer N for repeated msg M (k of 10 consecutive reuses)` so the log shows how many
answers were synthesised. Guards: a NEW msg id is a new question and still needs its own declared answer,
and after ten consecutive reuses the pump stops with
`!! REPEATED WINDOW CAP: msg M opened 11 times in a row and the engine is not advancing` - an engine that
keeps asking the same window is a finding about the effect and must not be swallowed by the reuse. Designate
and accept windows are excluded: they must keep failing loudly, because their point is proving the engine
asked.
### The click and the accept, measured apart (1004, msg 129)

`probe_1004_ab4.json` runs the same board - 1004 Remove Trap face-down in p0 z5, 328 Dragon Capture Jar
face-up in p1 z5 - through five routes, all with `auto_answer: -1` so the port cannot answer for the cell:

| cell | designate | feed accept | dlg_ans | result | what it proves |
| --- | --- | --- | --- | --- | --- |
| A | yes | -1 (off) | - | UNMEASURED, window open | the click alone never resolves a designate window |
| B | yes | 1 (default) | - | GREEN, trap destroyed | the feed's accept resolves it |
| C | yes | -1 (off) | 1 | GREEN, trap destroyed | a declared dialog answer resolves it |
| D | no | - | 1 | RED, trap stays | the dialog answer without the cursor click resolves nothing |
| E | no | - | - | UNMEASURED, window open | nothing answers, nothing happens |

So: **the click places the cursor, an accept resolves the pick, and both are needed.** The earlier
"the click takes the trap" reading came from a cell that carried `dlg_ans: 1` (and, in the accept A/B, from
`auto_answer` left at its implicit 0, which lets the port answer). Read the `DESIGNATE accept` line, not the
cell's colour, when the question is which route answered.

**A designate cell that declares no answers measures the port, not the cell.** With `auto_answer` at its
default the port answers the window itself; the designate feed then only places the cursor, and the effect
lands on frame 1 (measured on both `lane_hi_remove_trap_1004` and `lane_hi_designate_1422`: the trap is
already in the grave and the ATK is already 1100 at `f1`, before the feed's click could matter). That is
still a real measurement - the cursor click is what gives the port's answer a target, and the no-designate
control does not link - but it does not prove the cell answered the window. To prove that, declare
`auto_answer: -1` (or `answers`) and read the `DESIGNATE accept` line.

### One window, one accusation

`AUTO-ANSWERED PROMPT` is the guard that catches a prompt the engine answered instead of the cell. It
credited one consumed answer per window, but the dialog was logged once per logging site (the designate
feed, the pump, the answer routes), so a window the feed answered itself produced two entries against one
credit and the second was reported as the engine's choice - a false accusation on exactly the cells that do
the right thing. The dialog now follows the same rule the list window already had: an open window is logged
once, the marker clears on the first frame it is seen closed (so a repeated window is logged again), and a
window still open when the cell ends is never accused - nobody answered it, and the open-prompt line is the
one that reports it. Re-run: `probe_1004_ab4.json` prints no accusation on B or C, and both regression cells
(`lane_hi_remove_trap_1004`, `lane_hi_designate_1422`) still print the one legitimate accusation for the
window the port answered.
