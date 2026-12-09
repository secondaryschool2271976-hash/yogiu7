# Class A: cards that print an effect and have no handler in production source

Status: **38 cards**. The list was derived at **544da468** (harness
`cf9780da042f82dd2bdb62ac01ffcf30`, 14882 lines) and re-cut on the tip **fc3b2d5b** (harness
`33b7c0dc`), where it is **38**. The known-answer cell `bls_collision.json`
was 4/4 GREEN on that tree before the scan ran, so the instrument was trusted first.

This document exists because the first version of this list lived in a chat message and a
`/tmp` file. If the box turns over, this file is the audit.

## 1. The number

**38.** Of the 125 rows in the original card pool audit (build-135 at `0c33c416`, pck
`25c970ccefa30bb49e661e3e05916ecd`), 38 cards have no handler anywhere in production source and
do print an effect. **The 125 that was reported at 10:47 was wrong twice over.** Most of those cards were wired by
other lanes after the audit, and some were never broken at all, because the engine produces
their behaviour from card data. A smaller number here is not the audit shrinking its own
scope; it is the card work consuming the list.

The list moved three times on 2026-12-09: 105 at `0c33c416`, 48 absent at `9a9dd696`, 41 after
the printed-text pass, 39 after the two data-driven probes. Re-run it on whatever tip it is
quoted on.

**The 38 is a presence count on source, and §8 widens the method.** The six-representation rescan
is in `presence_125_rescan.md` (with `presence_125_rescan.tsv`), the data-image scan is in §8 and
`rom_scan.tsv`, and "no handler anywhere" now has to say which of the two places it means.

## 2. The list

```
219 Masked Sorcerer
257 Beastking of the Swamps
287 Dark Artist
366 Jirai Gumo
367 Shadow Ghoul
371 Kazejin
372 Suijin
373 Gate Guardian
391 Metalzoa
392 Zone Eater
393 Steel Scorpion
396 Leghul
397 Ooguchi
398 Swordsman from a Foreign Land
421 Jinzo #7
615 Hourglass of Courage
627 Witch's Apprentice
634 Queen's Double
641 Mystical Sheep #1
741 Red-Eyes Black Metal Dragon
744 Panther Warrior
761 Insect Queen
796 Total Defense Shogun
1113 Dark Zebra
1121 Ceremonial Bell
1170 Kiseitai
1201 Big Shield Gardna
1202 Dark Sage
1231 Rocket Warrior
1249 Cyber Harpie
1252 Fairy King Truesdale
1350 The Fiend Megacyber
1434 Fire Princess
1518 The Rock Spirit
1901 Kuriboh
3275 Bubble Blaster
3310 Rainbow Neos
3311 Reverse of Neos
```

## 3. Method, in enough detail to re-run

1. **Presence test on production source.** Take the audit's 125 rows, collapse to the 123 unique
   ids (two rows share an id). Walk every `.gd` under `game/duel/`, strip comments and `"""`
   docstrings, then look for each id as a standalone integer
   (`(?<![0-9])<id>(?![0-9])`). An id that appears nowhere is absent: 48 were absent at
   `9a9dd696`.
   Do **not** count `game/tests/` or `game/tools/`. A test that names a card proves nothing
   about the game running it.
2. **Printed-text read.** For each absent id read the printed English text from the pool dump
   (`card_pool_dump-*.jsonl`, fields `id` / `name` / `type` / `text`, built from the pack's
   `cards.json` plus the repo's `extra_cards.json`). Four rows in that dump have no name and
   nine have no text; filter them rather than assuming.
3. **Ritual-line exclusion.** Seven cards drop out here: 359 Zera The Mant, 364 Fiend's
   Mirror, 703 Skull Guardian, 715 Garma Sword, 716 Javelin Beetle, 718 Dokurorider,
   1411 The Masked Beast. Their entire text is the ritual-summon line plus the Tribute line,
   which is the ritual procedure and not an effect clause, so they are vanilla for this
   purpose. The audit's "15 ritual monsters" shrinks to these 7 still-absent ones.
4. **Activated-GY exclusion.** A card whose only clause is an effect the player activates from
   the Graveyard belongs to engine gap 5 (no hook for a player-activated GY effect), not to
   missing code, and is excluded. At `9a9dd696` this removed **nothing**: no remaining id had
   an activated-GY-only clause. Recorded so the next person does not re-run it.
5. **Spot probes** on the shapes most likely to be handled from card data. See section 5.

## 4. Caveats that travel with the number

- **It is a presence test.** A card implemented only through a name-string path would be
  miscounted. The printed names of all 48 absent ids were checked against the tree and none
  appears, so this did not bite on this pass; the method cannot rule it out in principle.
- **It moves, and one card already moved.** Other lanes land handlers continuously. 3700 Dark
  Fusion was on the list at `544da468` and came off at `fc3b2d5b`, where its handler is three
  real code lines in `core/custom_effects_spells.gd`: the `IDS` row at line 24, the
  `if cid == 3700` guard at line 543 and the resolver at line 1066 - not a comment and not a
  table-only row. That is the only change between the two trees; 3185, 3699, 3295 and the
  HERO series were already off the list before `544da468`.
- **Some of the remainder may be data-bit continuous effects**, which the engine runs without
  any code naming the id. Three of the six most likely shapes were probed:
  - **491 Hoshiningen** (`probe_spotcheck_491_hoshiningen.json`): face-up next to Sparkman
    (LIGHT, printed 1600) the ATK reads **2100**, the control with Sparkman alone reads
    **1600**. Engine-handled, **removed** from the list.
  - **1111 Flash Assailant** (`probe_spotcheck_1111_flash_assailant.json`): face-up with a
    five-card opening hand the ATK reads **0**, which is 2000 minus 400 per card.
    Engine-handled, **removed** from the list.
  - **1249 Cyber Harpie** (`probe_spotcheck_1249_cyber_harpie.json`): the probe **fails**.
    `p0.isnamed.0.Harpie Lady` reads false with Cyber Harpie in zone 0, and the control with
    Avian in the same zone correctly reads false, so the reader works and the answer is real.
    **1249 stays in the list** as a genuinely broken card.
- **Three of the six are unprobed**: 396 Leghul, 1201 Big Shield Gardna, 1901 Kuriboh. All
  three need a battle-shaped probe, and the corpus's only attacker-side battle cell
  (`p20_flip_2603.json`) names the **defender** in `act.card` with `turn_p` set to the
  attacker's turn. Written the wrong way round the control fails too, which is how the
  mistake was caught. Get the shape from the harness owner rather than re-deriving it by
  trial.
- **The six were a sample, not a sweep.** Two of the sample were engine-handled and one was
  not. If that ratio held across the list the number would move by roughly a dozen, so 39
  must not be read as fully classified. The 38 survivors were re-checked at `fc3b2d5b` by the
ship lane, which has the tip and ran the same whole-token scan with hash comments and
triple-quoted blocks stripped.

## 5. The probe cells

| Cell | What it decides | Result at 544da468 |
| --- | --- | --- |
| `probe_spotcheck_491_hoshiningen.json` | is Hoshiningen's ATK bonus engine-handled | 2/2 GREEN, removed from the list |
| `probe_spotcheck_1111_flash_assailant.json` | is Flash Assailant's ATK penalty engine-handled | 1/1 GREEN, removed from the list |
| `probe_spotcheck_1249_cyber_harpie.json` | is Cyber Harpie treated as named Harpie Lady | probe RED, control GREEN, stays in the list |

Every probe carries its control in the same file. A cell that cannot fail proves nothing, and
a control that fails tells you the instrument is wrong rather than the card.

## 6. Measured after this list was committed (2026-12-09, harness `8db49fa9`, 15,250 lines)

Three of the 38 have since been read on the rig. **The number in section 1 is unchanged**, because a card comes off
this list when the scan is re-run and does not find it, not when a note says so. These are the readings the next scan
is checked against.

- **1901 Kuriboh works, and its clause is engine-handled.** `probe_battle_1901_kuriboh.json` (md5
  `754ee53d50909bb4a18b27db0cba1157`), three arms, all GREEN at rc=0. Answered `dlg_ans 1`: P0's LP stays at 8000,
  `p0.grave.has:1901` true, `p0.grave.has:2000` true, P1's LP stays at 8000. Answered `dlg_ans 0`: P0's LP 6500 and
  1901 still in hand. Control with no Kuriboh in hand: P0's LP 6500. The four facts the cell had to witness were
  Kuriboh in the Graveyard, P0's LP still at 8000, P1's attack resolved with no battle damage, and the fate of the
  DEFENDING monster. It does not survive: the 2000 defender is destroyed by battle in the same arm, because Kuriboh
  removes the damage and not the destruction. A cell written to the expectation that the monster lives would have
  failed on a card that works.
- **615 Hourglass of Courage is not dead, and it has a base.** The printed ATK is **1100** and the field reads
  **550**. The base comes from the pack through the engine's own formula, not from a card database:
  `base_atk = ((prop >> 9) & 0x1ff) * 10` (`custom_duel_ops.gd:1026`), with `prop` read out of `card_prop.bin` via
  `card_tables.gd:184`. Card 615 is row index 1025, prop `0x2914dc78`, ATK 1100, DEF 1200, type 17. The decode is
  checked against rows the engine already displays: 2000 reads 3000/2500 and its state line prints `2000@3000`, and
  1901 reads 300/200, which is Kuriboh's printed ATK. `probe_summon_615_hourglass.json` (md5
  `3b85bea4cc4cb1b61464f9ea5e4fa316`), 3/3 GREEN at rc=0. **The 550 was printed by the state line, not asserted by
  a cell**: the probe asserts the card is in the zone. Section 7.1 puts the number into an assertion.
- **1201 Big Shield Gardna's clause is native, and the engine's own code names the card.**
  `duel/core/duel_port_i.gd:372`, inside `f557660`: the activating card is `0x3ff` (1023 Tribute to The Doomed) or
  `0x4bb` (1211 Thousand Knives), the targeted card is `0x4b1` (1201), and `(m.u16(zone + 6) & 3) == 1`. It then
  issues `0x80` to that zone, calls `f54eed0(p, index, z)` and returns 0 without destroying. The same target test
  appears again at `:656`. Nothing here is a missing handler; what is missing is a way to drive it (section 7.2).

One data fact that travels with every stat reading, and the harness README now says it too: `base_atk` covers only
the 1115 rows in `card_id.bin`. 2555 and 2620 have no row there at all because they live in a different table, so
"the pack has no stats for this card" can be a lookup that never covered the population rather than a missing row.

## 7. Three cell specifications for the cards still parked

Each spec is written so the builder does not have to re-read the card: the printed clause, the board, the act, the
assertion, the control arm, and the instrument capability the cell needs. Every cell below carries a control that
would go red if the rig, rather than the card, were producing the number.

### 7.1 615 Hourglass of Courage: the three-turn expiry, then the doubling

**Printed clause (verbatim, from the pool dump):** "For 3 turns (including your opponent's) following the Summon of
this card (including Flip Summon), the ATK and DEF of this monster is halved. After that, both ATK and DEF are
doubled for the remainder of the Duel."

**Already measured:** 1100/1200 printed, 550/600 on the field, in both the summon arm and the placement arm.

**The two facts the cell must produce, and the one it must not assume.**

1. The halving ends at the printed turn count. The clause says 3 turns including the opponent's; whether the summon
   turn counts as the first of the three is a reading of the clause, not a value in it. The cell's job is to find the
   turn at which the number changes and report it, with the reading it used stated in the cell name.
2. After that change the value stays changed.
3. **Do not assert a doubled value read off the text.** "both ATK and DEF are doubled" does not say doubled from
   what. Two values are defensible: 1100 (double the halved 550) and 2200 (double the printed 1100). The cell
   records which one the engine produces. The printed text belongs in the cell note as the claim, not in the
   `expect` as the expectation.

**Board.** P0: `hand` [615, filler], `field` empty. P1: one weak monster in defence, or an empty field. Keep both LPs
out of reach of a lethal attack or a deck-out, because the cell needs several turns and a duel that ends early
measures nothing.

**Act.** Summon through the player path and assert the halved numbers, then walk the turns, then assert the value the
walk produced:

```
{"kind":"core_hand_action","card":615,"loc":"hand","p":0,"action":0,"post_frames":300,
 "expect":{"p0.field.0":615,"p0.atk.0":550,"p0.def.0":600}}
```

`p0.atk.Z` and `p0.def.Z` are `CustomDuelOps.eff_atk` and `eff_def` (`duel_harness.gd:11005`, `:11007`), the same
numbers the state line prints. Assert the zone the card actually landed in; `p0.field.0` is where the fixture put it,
not necessarily where the summon put it.

**Control arms, both required.**

- **The same turn walk with a card that has no such clause** (2000, printed 3000/2500) summoned the same way. Its ATK
  must read 3000 at every step. If it moves, the turn driver is moving stats and the 615 number means nothing.
- **615 in hand and never summoned**, walked through the same turns. Its ATK must not change while it is in hand, and
  it must not halve when it arrives by a route the clause does not cover. That arm is also arm B of section 7.3.

**What the instrument cannot do yet.** The gap is narrower than "no phases". A single phase can be entered:
`draw_standby` with `set_phase 0` is a real Draw Phase and four fixtures do it. What cannot be done is advancing a
TURN, and three drivers were measured failing at exactly that: `next_turn` writes the turn counter without passing
through a phase, `engine_standby` with `from_phase 1` sat at phase 1 for 240 frames, and `auto_turn` on P0 for 300
frames left the decktop unchanged. The harness README's own reach list names this card as the instance of that class
(commit `34ce6108`: the class is "three turns later"). So the capability to ask for is **one op that ends the current
turn through the engine and lands in the next turn's Draw Phase, repeatable, with the turn counter moving each
time.** When that lands, this cell is ten minutes of work.

**A green here must not come from a written byte.** A cell that writes the turn counter and reads the number is
measuring its own write. That is why the control arm above is a different card rather than the same card twice.

### 7.2 1201 Big Shield Gardna: a native Spell with a target

**Printed clause (verbatim):** "When this card is face-down and targeted by a Spell Card whose effect targets only 1
monster the Spell Card is negated and this card is turned face-up in Defense Position. When this card is attacked, it
is shifted to Attack Position following the Damage step."

**The engine site:** `duel_port_i.gd:372` in `f557660`, and again at `:656`. Activating card `0x3ff` (1023) or
`0x4bb` (1211), target `0x4b1` (1201), `(m.u16(zone + 6) & 3) == 1`; then `issue(0x80)` to the zone, `f54eed0`, and
`return 0` with no destroy.

**Board.** P1 `field` zone 0: `{"card":1201,"zone":0,"c":11}`, which is position 1 with the face-up bit clear, i.e.
face-down defence (measured in `batch_54_z_cbyte_monster.json`). P0 `hand`: [1023, filler].

**Act.** Activate the Spell through the player path and answer the target selection:

```
{"kind":"st_native","p":0,"steps":[
  {"op":"hand_activate","card":1023,"frames":240,"dlg_ans":1,"ui_ans":0},
  {"op":"expect","expect":{"p1.field.0":1201,"p1.grave.has:1201":false,"p1.up.0":true,"p1.atkpos.0":false}}
]}
```

`p1.up.Z` is `is_face_up` and `p1.atkpos.Z` is `is_atk_pos` (`duel_harness.gd:11042`, `:11043`). The state line shows
the face-up bit but not attack versus defence, so a cell claiming Defence Position must use `atkpos` and not the
print.

**The facts, in the clause's own words:** 1201 still on the field, 1201 not in the Graveyard, 1201 face-up, 1201 in
Defence Position. A fifth if the run shows it: the Spell in the Graveyard, i.e. it resolved rather than being
cancelled.

**Control arms.**

- **The same Spell at a face-down monster with no clause** (a vanilla at `c:11`). It must be destroyed: `p1.field.0`
  empty and `p1.grave.has:<id>` true. Without this arm the negation could be the Spell never resolving.
- **1201 face-up in defence** (`c:1`). It must be destroyed. Face-down is a condition in the clause, not decoration.

**What the instrument cannot do yet.** The harness README's reach list keeps this class open: `p16_steps`' `source`
and `spell` ops fire the custom hooks with a synthetic effect source, and `net_spell` runs
`CustomEffectsSpells.resolve`; both measure the fixture author's synthesis rather than the port. `st_native` does
have `hand_activate` (action 3 from hand, `duel_harness.gd:8644`) and answers `ui_pending` with `ui_ans` in its step
loop, so the pieces look present, but no cell in the corpus has been shown to reach a native Spell's target window
that way. **The capability to ask for is one diagnostic run, not a rig: print `ui_pending` and the state after a
`hand_activate` of 1023, to establish whether the target window opens there at all.** If it does, the cell above is
buildable and the park comes off. If it does not, the README's class stands and the cell waits with it. The
diagnostic must carry no `expect`: a print with no verdict is a diagnostic, and a cell that asserts before it has
looked is the false-red class this harness has hit three times.

### 7.3 Does placement run a summon-equivalent?

**The question in one line.** 615 reads 550 whether it was really Normal Summoned or merely placed by the fixture, so
either the fixture's placement runs a summon-equivalent, or the halving is not gated on the summon at all. The same
question decides whether every stat-reading cell in the corpus that places a monster is measuring the summon path or
something else, which is why it earns a cell of its own.

**Four arms, one number read in each.**

- **A, fixture placement:** 615 in `field` at `c:0`. Reads 550, already measured.
- **B, real Normal Summon:** `core_hand_action` with `action: 0`. Reads 550, already measured.
- **C, a route that is definitely not a summon:** the card arrives by Special Summon (`CustomDuelOps.special_summon_by_id`
  through the `special_summon` act) or by being Set face-down and flipped. This is the arm that separates the two
  explanations and it has not been run. If C reads 550, the halve is not gated on the summon. If C reads 1100, the
  field-entry route matters and A's 550 means placement is summon-like.
- **D, control:** a vanilla (2000, printed 3000) through all three routes. It must read 3000 in every arm, which is
  what makes the A/B/C readings about the clause rather than about the routes.

**This one needs no new instrument**, which is why it is first in section 7.4. It needs one thing in the cell names:
which route each arm took.

### 7.4 Which to build first

**7.3 first.** It needs no new capability, it is four arms of one act, and its answer decides whether the two
readings 615 already produced mean anything. It also tells every lane that places a monster by fixture whether it is
measuring the summon path, which is a fact about the whole corpus rather than about this card.

**7.2 second**, because the diagnostic that settles it is one run with no assertions, and its outcome either removes
a park or closes a class in the README with evidence. Cheap in both directions.

**7.1 last**, and only when a real turn advance lands. It is the most valuable of the three, since it settles a card
with a number rather than a shape, and the easiest to get wrong, because a turn that was never taken produces a
number that looks like a verdict. The harness README's own reach list names this card as the instance of that class,
so the rig that closes it will be built for this card.

### 7.5 What 7.3 measured (2026-12-09, harness `add46f6a8`, 15,569 lines, pack `00129527`)

`game/tests/duel_harness/probe_placement_615.json`, 6 cells, 18 assertions, all GREEN at rc=0, and the same file
under `--control` gives `controls=18 caught=18 holes=0`, so every assertion in it can fail.

| arm | route onto the field | 615 reads |
| --- | --- | --- |
| A | the scenario `field` array, no summon act for 615 anywhere | 550 / 600 |
| B | `core_hand_action` action 0, a real Normal Summon | 550 / 600 |
| C | `ss_prims` `{"do":"by_id"}`, a special summon, not a Normal Summon | 550 / 600 |
| D1 | vanilla 2000 placed the way arm A places 615 | 3000 / 2500 |
| D2 | vanilla 2555 Normal Summoned the way arm B summons 615 | 1000 |
| D3 | vanilla 2555 special summoned the way arm C summons 615 | 1000 |

**The answer.** The halving is not gated on a Normal Summon. It applies on field entry by every route measured, so
the question "does fixture placement run a summon-equivalent" does not have to be answered to explain 615's reading,
and the two readings that looked like a contradiction in section 6 were the same behaviour. The half of the clause
that halves is engine-modelled from card data. The three-turn expiry and the doubling are still unmeasured and still
wait on a real turn advance (section 7.1).

**Two things this cost, recorded so the next lane does not pay them again.**

- The `special_summon` act is gated on the card's own custom special-summon handler, so it refuses 615 and it refuses
  a vanilla: the card stays in hand and the field assertion goes red with `p0.field.0 == 0`. A route that is
  definitely not a Normal Summon needs `ss_prims` with `{"do":"by_id"}`, which calls `special_summon_by_id` directly
  and lands the card with a `special` event.
- A 2000 cannot be Normal Summoned without a tribute: the summon opens the tribute dialog, the cell ends with a
  prompt still open and the verdict is PROMPT LEFT OPEN, which is the cell's fault and not the card's. The control
  arm uses 2555, which summons cleanly and reads 1000.

**A reading is not a measurement until it is an assertion.** Arms A and B were GREEN in section 6 as field-zone
assertions with the ATK printed by the state line. Here the numbers 550, 600, 3000, 2500 and 1000 are all in
`expect`, which is why `--control` has 18 claims to flip and no holes.

### 7.6 What 7.2's diagnostic measured (2026-12-09, harness `add46f6a8`, 15,569 lines)

`probe_1201_diag.json`, two arms, and **it asserts nothing**. The harness counts both cells as RECORD, and its own
line says so: "record-only ... never a pass, never a card finding". The trailer reads `asserted=0 record=2`, so
`EXIT code=0` on this file means nothing failed, not that anything passed. Read it as a print, not as evidence.

What the print shows, in both arms:

- `hand_activate` of 1211 does move the Spell into P0's S/T zone 5 and start the native handler:
  `handler ret=10557780 reenters=2 pending_list=1 chain_list=0 step=2 running=false`.
- The target choice never reaches the harness. The trailer's `scripted_windows=2` line says it in the instrument's
  own words: "the port answered these windows itself; none of them was opened for the harness".
- The board is unchanged when the act ends. 1211 sits in zone 5, 1201 is still in P1's zone 0 (face-down in arm one,
  face-up in arm two), and neither Graveyard has a new card.

So the 1201 park is now witnessed on the rig rather than inherited from the README: the window that would name the
target is answered inside the port, and the harness is never offered it. The cell in 7.2 cannot be built until a lane
makes that window reachable. When one does, the four facts are already written down there.

**A verdict shape worth knowing.** A cell that ends with a prompt or a list still open has measured nothing, and the
harness now reports that as its own state rather than as a red on the card: `PROMPT LEFT OPEN` (nobody told the cell
what to press), `SCRIPTED_WINDOWS` (the port answered it itself), `PUMP GAP` (the window opened inside a step that
does not pump), and `RECORD` (the cell declared no claim). All four are more useful than a green, because each names
which part of the instrument, rather than the card, is missing.

## 8. The seventh representation: the emulated data images (2026-12-09, harness `add46f6a8`, 15,569 lines)

The six representations (decimal, hex match-arm, hex array, hex comparison, passcode, no literal at
all) all search **`.gd` source text**. The engine's data-driven dispatch tables are not in source:
they are in the emulated data images that `DuelMem` loads into the duel's memory model.

| image | bytes | md5 | base constant |
| --- | --- | --- | --- |
| `common/duel/yugi_image.bin` | 86,016 | `e7c4a51257d1382cf6342e4c1aae3e8d` | `DuelMem.BASE = 0x59a000` (`duel/core/duel_mem.gd:15`) |
| `common/duel/kaiba_image.bin` | 86,016 | `16d254231f52472e1a1f747810873a42` | `DuelMem.BASE = 0x59a000` |
| `common/duel/joey_image.bin` | 4,734,976 | `45816925c5c3295b7836ed0bf0f16364` | `JoeyMem.BASE = 0x5da000` (`duel/joey/joey_mem.gd:14`) |

**Method, and the bound it carries.** Every one of the 123 ids was searched as a **u16
little-endian at even offsets** and as a **u32 little-endian at 4-byte-aligned offsets**, in each of
the three images. Raw hits are in `rom_scan.tsv` (id, game, width, address). Not searched, and this
is the bound: odd offsets, big-endian, single bytes, tables keyed by something other than the raw id
(an effect id, a card index, an alias), ids computed at run time, and anything in an image that is
not a literal occurrence of the id. **A miss here is an absence under those encodings at those
alignments, not an absence in principle.**

**Result.** 70 of the 123 ids appear somewhere in an image. Of the 21 with no source literal, 15
appear in an image and 6 do not: 708, 709, 717, 3275, 3310, 3311.

**What this retires.** "Named somewhere in production code" was itself a single-representation
claim, the same defect as the original decimal-only test. A card can be named in production
**source**, named in the **data image**, both, or neither. Every count in this document says which
of the two it means.

### 8.1 The six-row attribute-modifier family

`duel/core/duel_port_c.gd:799-804`, inside `f546470` (the stat routine that `CustomDuelOps.eff_atk`
and `eff_def` delegate to):

```
# Tabla 0x59e3e8: 6 filas de 8 s16 (id de carta y modificador por atributo).
for r in 6:
    var row := 0x59e3e8 + r * 0x10
    var cid := m.s16(row)
    var n := f543010(1, cid) + f543010(0, cid)
    l50 += m.s16(row + ((m.u8(out + 2) >> 5) & 7) * 2) * n
```

The same table is read a second time, as a membership test, at `duel_port_g.gd:337-338`. Decoded
from `yugi_image.bin` at `0x59e3e8` (file offset `0x43e8`):

| row | card | light | dark | water | fire | earth | wind |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 491 Hoshiningen | +500 | -400 | 0 | 0 | 0 | 0 |
| 1 | 627 Witch's Apprentice | -400 | +500 | 0 | 0 | 0 | 0 |
| 2 | 523 Star Boy | 0 | 0 | +500 | -400 | 0 | 0 |
| 3 | 597 Little Chimera | 0 | 0 | -400 | +500 | 0 | 0 |
| 4 | 526 Milus Radiant | 0 | 0 | 0 | 0 | +500 | -400 |
| 5 | 608 Bladefly | 0 | 0 | 0 | 0 | -400 | +500 |

Each row is eight s16: slot 0 is the card id, slots 1-7 are the modifiers for attribute index 1-7.
The index is `(attr >> 5) & 7` from the stat word's attribute byte, and the codes are the ones
`prop >> 29` carries: light 1, dark 2, water 3, fire 4, earth 5, wind 6. `n` counts face-up copies of
`cid` on **both** sides, which is why the clause reads "all DARK monsters" and lands on the
opponent's board as well as yours.

Six cards, one table, two reader sites, no source literal for any of them. This explains 491, 523,
526, 597, 608 and 627 together instead of one footnote at a time. The same six rows are present in
`kaiba_image.bin` at the same addresses and in `joey_image.bin` at `0x5dcf98`+ (row stride 0x10).

### 8.2 What 627 measured, and the rule that came out of it

Card text, from `cards.json` verbatim: "As long as this card remains face-up on the field, increase
the ATK of all DARK monsters by 500 points and decrease the ATK of all LIGHT monsters by 400
points." Continuous, face-up, ATK only, both sides. It is not a FLIP effect and it names no
Spellcaster.

`probe_627_witchs_apprentice.json`, 8 cells, 10 assertions, all GREEN (`p30_627_green.log`):

| board | reads |
| --- | --- |
| 627 alone | 1050 = printed 550 + 500 (it is DARK and counts itself) |
| 57 Kuriboh (DARK, 300) beside it | 800, DEF still 200 |
| 57 alone | 300 |
| 512 Guardian of the Throne Room (LIGHT, 1650) beside it | 1250, DEF still 1600 |
| 512 alone | 1650 |
| his 57 beside it | 800 |
| his 512 beside it | 1250 |
| his 512 alone | 1650 |

**The control that fails.** Zeroing the card-id word of row 1 at `0x59e3f8` in a **copy** of the
data dir (`/tmp/rig/data_627mut`; the repo and the shared data dir untouched, nothing else changed)
turns all five probe cells RED - 627 back to 550, 57 to 300, 512 to 1650 on both sides - and leaves
all three controls GREEN (`p31_627_mutant.log`, judged claims failed=5, exit 1). The table row is the
cause, not the neighbourhood.

**The rule: no mutant, no green.** A continuous modifier is computed on read, so every cell already
held its expected value before the act, and the harness refused all 8 as UNMEASURED ("no delta - the
cell asserts the board it set up") until the file declared `allow_static_expect`. That flag switches
off the harness's best guard, so a static expectation is only a measurement when a mutation control
on the same cells goes RED. The file's `_note` names the mutation and where the mutant log is. A
static-expect cell without one is a RECORD, not a measurement.
