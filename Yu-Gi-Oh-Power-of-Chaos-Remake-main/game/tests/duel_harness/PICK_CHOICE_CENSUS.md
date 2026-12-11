# The pick / player-choice census

The census below lived only in lane messages until 2026-12-11. A classification that lives in a transcript dies at the
next context boundary, so it lives here now. Numbers are measured unless a line says otherwise.

**Read at** `tmp-1.4.9-test` tip `d254feb9`, 2026-12-11 16:36 EET, and at `tmp-1.4.8-test` tip `596a7511` where a
line names it.

## The census

- 145 cards in the pool ask the player to pick something (a target, a pile card, a position, a name).
- 52 of them have a cell that drives the pick; 61 have no cell; 11 have no cell and none is possible.
- ZERO cards in the port layer choose for the player. The boundary is the 8 engine-bytecode cards whose choice is made
  inside the engine, listed under opponent-choice.
- The 61 undriven split as 2 that need a battle step, 9 optional_effect candidates, and 50 drivable with an act that
  already exists. The 50 are the work queue, taken in batches of five.

**CORRECTION 2026-12-11 16:44, measured rather than bucketed.** The "50 drivable" above came from bucketing the 61
undriven cards, not from reading the code. A scan of every `case` label in `duel/core/custom_effects_*.gd` whose body
calls a pick primitive (`choose_pile_then`, `choose_pile_card`, `choose_zone_then`, `ask_pick`, `pick_pile_then`,
`_pick_n_piles`, `optional_one_of`) finds **239 cards that ask the player for something**, and **20 of them have no
cell that names the card id anywhere in `tests/duel_harness/*.json`**:

    2539, 2560, 2569, 2583, 2618, 2706, 2758, 2767, 2794, 2817, 2967, 3001, 3032, 3062, 3064, 3085, 3115, 3126, 3127, 3140

Two of those are already known: 2758 is blocked on the undriven Damage Step and 3062 on its own summon condition; 3127 is
measured green in a cell that lives on the 1.4.8 lane tree and is not in this tree yet. So the real work queue in this
tree is about 17 cards, not 50, and each of them needs its printed text read before it is called drivable - the scan
finds cards that call a pick primitive, not cards whose pick is reachable in a cell.

## Measured green, each with a cell and a log

3127, 2673, 3137, 2863, 3277, 3186, 3295, 3699, 3296 (twice: the driven split-stat battle and the hook cell), 3005,
3067, 3171, 2853 (excavation half only), 2902, 2932 (cost half only), 3914 (clause 1 only), 3041, 3288, and from the
batch of 2026-12-11 16:34 on d254feb9: 3059, 3065, 3069, 3088.

Every cell header carries the act that drove the board, the provenance of each id, where the printed text was read, and
the tip it was measured on.

## Blocked, with the instrument or card reason named

- **2702** - not reproducible on 596a7511; the ship lane measured it green on `a354bced` with the credit line and
  answers [1,1]. A base difference, not a card difference. Do not re-run.
- **2938 Helping Robo** - `on_battle_end` never runs because the battle never resolves; needs a real attack drive.
- **2758 Spirit Ryu** - the clause lives in the Damage Step and no act drives it.
- **3062 Guardian Elma** - REFUSED, not measured: the summon does not happen in the fixture, so the grave window never
  opens. Needs its own summon condition met before the equip pick can be measured at all.
- **3914 clause 2** - see below.

## 3914 clause 2: the engine does not offer a set trap at attack declaration

The clause is implementable: `CustomDuelOps.end_battle_phase` exists at `custom_duel_ops.gd:3003`, its own doc comment
names this card, and the Glow Moss arm at `custom_effects_monsters_2.gd:3513-3520` already issues `negate_attack` then
`end_battle_phase` in that order (measured 2026-12-10: the phase change alone leaves the attack resolving). The comment
at `traps.gd:482` saying this tree has no facility to end a Battle Phase is FALSE and is corrected in the proposal patch
in `/downloads`.

What is missing is the measurement, and the probe says why:

- A real Battle Phase IS reachable: `auto_turn` with `turn_seed` enters BP through the engine's own panel
  (`AT f158 state=5 turn=2 turn_p=0 phase=3`).
- A real attack declaration IS drivable: `AT ATTACK declare attacker p=0 z=0 id=2000`, then
  `AT ATTACK select target p=1 z=0 id=1`, with the battle machine walking 0x1 -> 0x2 -> 0x0 -> 0x3.
- **No window opens for the face-down trap at that moment.** The engine never asks, and `auto_turn` clicks no backrow.
- A ctx-only activation opens the gate but leaves the duel outside the Battle Phase, where `end_battle_phase` refuses
  by its own guard - measured: phase 2 before and after, both assertions green, the primitive never ran.

So clause 2 needs either an act that clicks an S/T zone inside an attack-declaration window, or a direct-call act that
invokes the effect with the engine genuinely in BP. Both are harness changes and belong to the corpus lane.

## The control sweep: how many controls cannot fail

Population: every cell in the committed corpus that is setup-only by construction - no `act` at all, or `act.kind`
`hold`. Measured on b271dfbf over the 1347 committed cell files.

- 136 setup-only cells in total.
- 22 excluded as network rigs, "not measured, net rig, own budget": `core_link.json` 4, `dna_net.json` 5,
  `flows.json` 5, `net_negate.json` 2, `net_negate2.json` 2, `net_raw_send.json` 1, `net_raw_send_guest.json` 1,
  `zz_chainp_bad.json` 1, `zz_chainp_own.json` 1.
- 114 non-net cells, of which **64 were judged and 15 carry the harness's own verdict "the cell asserts the board it
  set up, not a change the act made"**: 15 confirmed controls that cannot fail, out of 64 judged, out of 114 non-net,
  out of 136 in the population.
- The 50 unjudged are the tail of chunks the 55s per-chunk cap cut. The harness has no resume: a timed-out file
  restarts at cell 1, so 13 chunks of about 9 cells is the only way through the set in bounded runs.
- On the 1.4.8 tree the same population was 131 cells, 66 judged, 13 static, 65 unjudged. The two are not
  interchangeable; the release-tree one is the one to cite for anything that ships.

### The four fixed, with the mutation that witnesses each

A control that asserts only values the act does not change cannot go red, so it proves nothing. The harness refuses to
count it unless the cell declares `allow_static_expect` and names a `static_expect_mutant` twin that went RED earlier
in the same file. A twin must carry a real `mutant` memory write; a twin that only asserts a false value is absorbed by
`expect_fail` and registers nothing (`duel_harness.gd:3021`).

| control | mutation | address |
| --- | --- | --- |
| 3214 Prisma | card 2555's pack index written into p0 grave slot 0 | 10560056 (value 1170) |
| 3227 Honest Neos | card 3227's pack index written into p0 grave slot 0 | 10560056 (value 1827) |
| 3212 Spirit of Neos | p0 monster zone 0 cleared | 10557788 |
| 3296 Neos Wiseman | p1 LP written to 7000 | 10561176 |

Measured on b271dfbf: 8 cells, 8 green, 4 witnessed, all four twins red on the same addresses they were read at on
596a7511. Address arithmetic, read out of the readers and not derived: `pile_addr` (`duel_prims.gd:130`) gives loc 14 ->
`0xa12238 + p*PS + i*4`; `DuelMem.pl(p) + P_LP` gives the LP word. A grave entry holds the card's PACK INDEX
(`extra_cards.json`, field `index`), not its printed id.

Two mislabelled addresses, caught only because a claim refused to move: p1's LP written at 10561200, which is p1's
MONSTER ZONE 0 (`pl(1)` 0xa12698 plus `P_ZONES` 0x18), and p0's grave slot 0 written at 10560052, four bytes before the
array. Both writes landed and printed a tidy before/after. Read the address; do not derive it.

## Instrument notes that cost a run each

- A fresh worktree has no `.godot` import cache, and the first run dies at rc=124 with nothing measured. Fix:
  `--headless --editor --quit --path .` (about 20s). The README documents this; it is repeated here because the sweep
  and the batch work both cut new worktrees and both hit it.
- An optional ("you can") clause leaves its window open at scenario end and the cell reads RED with the window named.
  `auto_answer: -1` plus `answers: [1]` answers it; the pump then reports the answer as consumed at cell end rather
  than inside the act.
- A charged `can_activate` mismatch can leave `failure_events=0` while `failed_scenarios=1` when the cell was also
  refused for an unconsumed pick, because the refusal takes the count. Any lane counting greens off `failure_events`
  alone can miss a real mismatch - read the `!!` lines. (Routed to the instrument lane for INSTRUMENT_GAPS.md.)
