# Lane notes: read the fixture's own print before calling anything red

Written 2026-12-08 after three reds in one day that were mine, not the product's.

## 1. deck_top's LAST element is the top of the deck

`deck_top: [[2904, 3018, 3047, 3053], []]` puts **3053** on top. The harness prints the result on
its own SETUP/state line: `deck_top [3047, 2904, 3018]` gives `decktop=3018`. So list row 0 is the
card on top of the deck, and the rows read from the top down.

I read the same four numbers as a mirror (row i -> entry n-1-i) and reported a product defect on
that basis. There is no inversion: `duel_list_window._pick` stores the row index, `f4073a0` keeps
it in 0xa11622, and `f4073b0`/`f4073f0` both address the entry as `0xa11624 + index*4`. The cell
went green the moment the expectation matched the deck's real order.

## 2. A red whose only complaint is an unconsumed pick is a wrong-key red

- On the `net_destroyed` route the pick is steered by the act's numeric `answer` (the list row),
  NOT by `pick_ids`. Declaring `pick_ids` there leaves them unconsumed, the automatic choice takes
  row 0, and the cell reads as a wrong-card red.
- `ojama_match.json`'s "banished Ojama King goes back to the Extra Deck" cell is red only because
  `PUMP GAP: 1 of 1 declared list_picks were never used (no list window opened for them)`. All six
  of its asserts pass. It is a picker-shape red, not a Deck-membership red, and no pump changes it.

Read the guard line before the assertion lines.

## 3. Headless is a different measurement when a pick is named

Headless never queues optional prompts; it runs the automatic option and stops the cell at setup
with:

    !! this scenario needs a prompt, but the display server is headless and optional prompts are
    never queued headless (the automatic option runs instead). Run it under: xvfb-run -a <godot> ...
    !! NO EXPECTATION REGISTERED: act kind 'activate' - no verdict: the scenario stopped at setup

Measured on the same board and seed, 3084 with seed 8: xvfb destroyed the declared 37, headless
destroyed 81. Same branch, same verdict, different monster. A cell that names a pick says `[xvfb]`
in its own name.

## 4. Fixture limits fail at setup, which reads like "nothing to report"

- An eight-monster side is rejected: `FIXTURE REJECTED` on zones 5-7, then `NOTHING RAN`. Monster
  zones are 0-4, so a level probe is five ids at most.
- `deck_top` must be `[[player0], [player1]]`; a flat list is rejected the same way.

## 5. Seeded rolls: two traps

- `reseed_custom_rand` re-srands `custom_rng` at every phase change, overwriting the harness
  `rng_seed`. Declare the phase and roll in that phase.
- The die sequence is not shared across cards: seed 8 opens the picker for 3084 and not for 2935,
  because the two roll after a different number of draws. Discover each card's seeds on its own
  board.

## 6. Readers that return nothing, and the row claim (measured 2026-12-08)

- **`p0.st.5` is a reader that does not exist.** S/T zones 5-9 print INSIDE the `field` dict, so
  `p0.field.5` is the reader. `p0.st.5` answers `<null>` and the cell goes red with the product
  looking broken. Cost one run on 2911; it is the third reader error in this lane and every one of
  them cost a run.
- **`pick_ids` cannot answer a destroyed-trigger pick.** `net_destroyed` has no candidate list, so a
  declared `pick_ids` there is a loud failure by design ("NET_DESTROYED pick unresolvable"), not a
  silent row 0. A card whose pick is a card id needs an `activate` act.
- **A zone picker that offers two or more candidates is a list window**, so `list_picks` answers it by
  ROW. `list_picks` rows are the weaker claim: the rows are zone-labelled ("Face-down monster 1"), so
  the cell proves the picker honours the row the player names, not that the row names the card the
  player meant. Say `WEAKER CLAIM (row, not card id)` in the cell name (2839, 2587).
- **`summon_hook` names no card.** It reads `p` and `z` and derives the id from the zone. Adding
  `act.card` makes the pre-flight read `loc='hand'` and reject the cell PF16.
- Field `c` codes: `0` face-up attack, `1` face-up defense (and a SET S/T), `11` face-down defense.

## 7. The remaining static-read list, with the lines read (2026-12-08, harness a1d935b4)

Measured tonight on this tree: 3038, 3084, 2935, 2877, 2738, 2567, 2911, 2839, 2587, 2689.
What is left, and what each one needs. Line numbers are `duel/core/`.

- **1532 Skull Lair** - pred `custom_effects_spells.gd:360`, resolve `:793`. Pick: a zone pick over
  face-up monsters whose Level <= the number of monsters in your GY. The picked monster's Level is
  how many GY monsters get banished, so the pick decides the cost. Two eligible monsters make it a
  row claim; one makes it a single candidate. Act from the S/T zone (`loc: "st"`).
- **2519 BEUD** - pred `custom_effects_monsters_1.gd:775`, resolve `:1031`. Battle Phase only; zone
  pick over an opponent face-down monster or one special-summoned this turn. `beud_uses_turn` /
  `beud_uses_count` zflags cap it at 3 uses a turn.
- **2590 Horus Black Flame Deity** - pred `custom_effects_monsters_1.gd:855`, resolve `:1295`. Needs
  a face-up "King's Sarcophagus" and a Horus on your field, then a discard cost and a zone pick over
  ANY zone. Three-card fixture.
- **2705 Woodland Sprite** - pred `custom_effects_monsters_1.gd:935`, resolve `:1573`. Needs an
  equip link on itself: an Equip Spell placed in an S/T zone (2729 is an equip Spell per another
  lane; the subtype test in this codebase is `CustomDuelOps.csub(d, idx) == 3`, see
  `custom_effects_monsters_2.gd:1893`) plus `preequip` with `eq` = the S/T zone index and `tgt` =
  the monster zone. `allow_st_zone_monster: true` is the declared PF08 opt-in if a Union monster has
  to sit in an S/T zone instead. Its cost is a zone pick over the links on it.
- **2903 Apprentice Magician** - resolve `custom_effects_monsters_2.gd:2915` (destroyed by battle ->
  deck pick of a Lv<=2 Spellcaster, summoned face-down DEF), plus `:1801` (summoned -> +1 Spell
  Counter). BLOCKED BY THE INSTRUMENT, not the card: it is an `on_destroyed` trigger, and
  `net_destroyed` cannot answer a card-id pick ("NET_DESTROYED pick unresolvable"), while the
  `defer_until_grave` in the effect needs the card actually in the GY, which the hook does not do.
  An `activate`-shaped route for a destroyed trigger is what this needs.
- **2995 Guardian Ceal** - pred `custom_effects_monsters_2.gd:781`, resolve `:1247`. Same equip-link
  fixture as 2705 (`preequip`), then a zone pick over opponent monsters.
- **3025 Cyber Raider** - pred `custom_effects_monsters_2.gd:1865`, resolve `:1862-1883`. Summoned:
  an `optional_one_of` dialog with two choices (destroy an Equip Card, or equip one to itself), then
  a zone pick. Two answer routes in one effect.
- **3100 Freed the Brave Wanderer** - pred `custom_effects_monsters_2.gd:789`, resolve `:1283`.
  Banishes 2 LIGHT monsters from the GY (a pile pick) then a zone pick over a monster with higher
  ATK. The pile half is answerable with `pick_ids`; the zone half is a row claim.
- **2546 Dark Paladin Wave-Motion** - the only hits are the stat delta at
  `custom_effects_monsters_1.gd:2933` and the chain-negate path at `:808-809` / resolve `:1190`.
  On the field it is a continuous +500 per other monster and asks nothing, so it is not a
  designation card by the field route. Its pick lives on the chain-negate path only.
- **2613 Millennium-Eyes Illusionist** - pred `custom_effects_monsters_1.gd:871`, resolve `:1192`
  area. Needs an Eyes Restrict on your field (2614) plus a free S/T zone and an opponent monster.

Two routes this lane proved are NOT needed for any of the above: no new act key, and no change to
`net_destroyed`. 2839/2587/2689 all ride existing acts.

## 8. Corrections to section 7, and the phase rule (2026-12-08, later)

- **2546 Dark Paladin Wave-Motion is OUT OF CLASS on the field route.** Its only hits in
  `duel/core/custom_effects_monsters_1.gd` are the stat delta at `:2933`, the chain-negate predicate
  at `:808-809` and the chain-negate resolve arm at `:1190`. On the field it is a continuous +500
  per other monster and asks nothing, so there is no pick to designate. If chain-negate picks ever
  belong to this class that is a separate sweep, not a cell here.
- **2903 Apprentice Magician is WAITING ON THE HARNESS, not blocked by the card.** Its first
  `choose_pile_card` is not a question (it scores and returns one); the real question sits in a
  deferred callback that never runs under `net_destroyed`, because `defer_until_grave` waits for
  the card in the GY and the hook never moves it there - and `ask_pile_card` only asks a local
  human, so the network shape suppresses it by design. The harness line is adding a move-to-GY
  option on `net_destroyed` and a local-owner destroy variant. Do not write a cell for it until
  that lands.
- **Every cell states the phase its run was measured in.** A cell that declares `phase` and a run
  that never leaves Standby is not a measurement - the same class of trap as a one-candidate
  picker that goes green off the wrong window. 1532 is the first card in this lane measured with
  the phase named in its commit message (MP1).
- **1532 has two pickers, and only the first is declared.** The target picker is answered by the
  declared row; when the named target is Level 1 a second picker opens over the GY for which card
  to banish, and the file leaves it on the default row 0 while asserting only the COUNT banished.
  Read the cell name before believing it named both.

## 4. Asserting the TEXT of a custom Yes/No prompt: dlgtext, not expect_prompt_options

A custom `ask_optional` prompt is not a list. `expect_prompt_options` compares against
`extra["declare_options"]` (duel_harness.gd:3626), which is empty for `ask_optional`, so a cell that
uses it to claim a Yes/No prompt opened asserts nothing and stays green whether the prompt fired or
not. Measured 2026-12-09 on 15204 lines.

The key that works is a prompt-log text search in `expect`:

    "p0.dlgtext.has:<substring of the prompt>": 1

Custom prompts land in the log as the engine's `literal` with `msg: -1` (harness comment at :204), so
the substring can be any distinctive part of the question. Two things cost two runs each:

- the value is an **int**, not a bool. `true` fails with `!! expected ... == true, got 1` even when
  the text matched. Declare `1`.
- a cell whose board claim is that nothing changed still needs `allow_static_expect`, or it comes
  back UNMEASURED with "every asserted key already held its expected value before the act". That is
  the right use of the key: an unchanged board is the claim.
