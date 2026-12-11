# False greens: the ways a test result lied, 2026-12-07

> **Reading note (corpus lane, 2026-12-11).** This file carries **two** numbered series: 1-18 is the first pass
> ("Instruments written on the night of 2026-12-07/08") and 1-32 is the second, which is current. `grep '^## [0-9]'`
> therefore reports duplicate numbers **by design**; do not "fix" the numbering, and add new entries at the end of the
> second series with the lane that wrote them in the heading.
>
> **The instrument at the time of writing: `a6e9a8240b5d677234b4fa59a2affd61` @18,477 lines.** The earlier
> `1e1a38d4` @18,438 and `81a88605` @18,476 differ from it **print-only**, and that is measured, not assumed: the same
> file (`heat3615.json`) run on `1e1a38d4` and on `81a88605` produced identical CELL lines, identical
> `refused_by_rule=R-AA:1,R-SENT:0,R-GA:0,R-DU:0,R-OP:0,R-KEY:0,R-UA:0` and identical
> `BUDGET idle_calls=169 idle_frames=20400`. A verdict measured on any of the three is comparable; say which one.

**Running count, measured 2026-12-08.** **Seven instruments produced a wrong verdict** on the way through this audit, and
the scope of the count is exactly that: an instrument, including the harness's own pre-flight, that said something
false about a cell. They were the `summon_hook` route in `hero3_ss.json`, `declare_picks` for a list window at 3273, a
dialog answer where the prompt is a target picker across the eight flip-on-attack cells, 3214's answer that was never
consumed, 3212's claim asserting a zone its text does not fix, PF08 refusing a legal board - a Union monster equipped
in the Spell & Trap Zone, which is where the game puts it - and the `deck.has` assertion reading a deck array that carries a
spare copy of every declared card. Six of the seven invented a defect that was not there. The seventh is the first that
could have **hidden** one, which is the direction nobody was watching. **One product was confirmed along the way** (2641) and 3223
stands on a gate-versus-handler disagreement; the product column is **two**. This is a count, not a summary of the rules
- the rules are the sections, and each one is there because a number was wrong before it.

Each section is one variant: what happened, the evidence that it happened, why the result looked
trustworthy, and the rule that prevents it. The mechanism is the point. A summary of the rules at
the top would be exactly the failure this document describes.

**Where the line numbers are.** All paths are relative to
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/`. Every `file:line` was read on build-100 at
`18075375`, the tree the harness and the corpus ship from. This note is on `reference`, which
carries an older `tests/duel_harness/duel_harness.gd` (4289 lines at `1db86d82`, against 12,337 on
build-100 at `18075375`), so a line number checked out on this branch will not match. Commits named
below are on build-100 unless a branch is given.

**Which harness a finding was read on.** A defect found in an instrument that is not the shipped instrument is a defect
in a fork, and it has to say which. The shipped harness on 2026-12-08 is `a8315e4e` (12,853 lines, origin/build-100 at
`6053f299`). Sections 10 and 11 name the harness md5 for each finding; section 11's are fork-only (5737d926) and are
marked that way, because the shipped harness already charges the case it chases.

---

## 1. The inert fixture

`tests/duel_harness/p2529_settrap_picker.json` landed at `d3fb1e69` and
`tests/duel_harness/p3098_owner_side.json` at `d6303ac8`, both at 12:21 on build-100. Both fixtures
make their claims through the prompt-log query keys: `p0.dlgmsg.0`, `p0.dlghas.204`,
`p0.dlgtext.has:Choose the target`, `p0.listloc.0`, `p0.listcount`.

At `d6303ac8` the harness contains none of those names. `git show
d6303ac8:Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/duel_harness.gd | grep -c
dlghas` returns 0, and the same for `dlgmsg` and `listcount`. The readers first landed at
`5cc8f5c0` (13:04, patch 0001, md5 `0c81bb92`, clean apply on `657697d3`), which is the dispatch at
`tests/duel_harness/duel_harness.gd:8939-8961` at `18075375`. An earlier attempt, `8cd8220d` at
09:25, exists only on `origin/fix-not-run-charged` and `origin/record-only-harness`. It never
reached build-100, which is the patch-number collision in section 9.

**Why it looked trustworthy.** The cell exists, the file parses, it names a card and a behaviour a
reader can check against the printed text, and it sits on the branch under a commit message that
says what it proves. At that tip `_query` has no branch for `dlgmsg`, `dlghas`, `dlgtext`, `listloc`
or `listcount`; a key it does not know falls through to a pile lookup on a name that is not a
location, so the claim cannot be evaluated at all. Nothing on the branch contradicted the fixture.
A reader who greps the fixture finds the assertion and has no reason to grep the harness.

**Rule.** A declared key with no reader is a failure, not a pass.

## 2. The declared-but-unread mechanism

`block_screen` is the same defect one level up, and it is the worst version of it: a red hiding in
plain sight.

Four fixtures declared it in seven cells: `probe_ask_queue.json` (4 cells), `probe_3155_ecall.json`
(1), `probe_e_chunk1.json` (1), `probe_e_chunk2.json` (1). At `2de3480b^` the string `block_screen`
appears nowhere in `duel_harness.gd`, not even in `KNOWN_KEYS`: `git show
2de3480b^:.../duel_harness.gd | grep -c block_screen` returns 0. So the key registry refused it by
name ("UNKNOWN ACT KEY 'block_screen' ... this cell would be credited for a drive that did not
happen"), all seven were red on the instrument's own guard, and none of their claims was ever
observed.

The harness now records the finding in its own source, at
`tests/duel_harness/duel_harness.gd:9497-9502`, and reads the key at 471-484 (shape check),
3026-3043 (the hold) and 1935 (a hold that never finds an open prompt is a PUMP GAP, not a pass).
Landed at `2de3480b`, 12:54.

**Why it looked trustworthy.** Seven red cells are visible work. A red that says "unknown key" reads
as a fixture bug, not as a claim about the game, so nobody had given the key a chance to mean
anything. The seven titles describe screen-blocking behaviour that was neither confirmed nor
refuted.

**Rule.** The registry of declared keys and the set of read keys must be checked against each
other.

## 3. The control that cannot fail

`tests/duel_harness/flip_1048_1521.json` carries this pair, and its record-only twin
`zzdr_flip_1048_1521.json` carries the same pair:

- subject: "1048 The Stern Mystic FLIP: the opponent's face-down monster turns face-up", expect
  `p0.up.0: true`
- control: "CONTROL 1048: expects the opponent's card to stay face-down (must fail)", expect
  `p0.up.0: false`, `expect_fail: true`

1048's printed text is: reveal every face-down card on the field (Flip Effects are not activated),
then return them to their original positions. The handler is at
`duel/core/custom_effects_monsters_1.gd:1752-1776`, and 1048 is in `NATIVE_OVERRIDES` at
`duel/core/custom_card_effects.gd:27`. Before that handler existed the card had no flip effect at
all (`duel/core/custom_card_effects.gd:26`).

So the control's expect is the card's end state under its own correct behaviour: revealed, then
face-down again. It also holds when the card does nothing. Both readings satisfy the control's
"must fail" requirement without the control ever failing, so it reads RED with "CONTROL BROKEN: no
check of its own failed" (`tests/duel_harness/duel_harness.gd:2030`). The subject was then
withdrawn to record-only at `42c18f9e`, whose message says why: a final board cannot prove a reveal
that is taken back.

**Why it looked trustworthy.** A must-fail control with the exact inverse of its subject's expect
looks like the strongest possible control, and the harness's own rule ("a control passes only on a
failure of its own checks") makes it read red rather than green, which is at least loud. The
inversion is the trap: the two expectations differ, so a check comparing them finds nothing wrong.

**Rule.** A control must be able to fail for its own reason, and must be retired with its subject.

## 4. The absolute count over a padded setup

`tests/duel_harness/p20_flip_c.json`, cell "3059 Iron Blacksmith Kotetsu -> equip spell to hand":
field `p1` zone 0 is 3059, act `native_flip_summon`, expect `{"p1.hand.count": 6}`, and no `hand`
declared. The hand is the 5-card filler opening hand, so 6 means "5 fillers plus 1". The claim
cannot tell "the equip was added" from "the count happened to land at 6".

The harness already warns about this shape when it sees the key, in `_check_expect`: "the hand is 5
fillers off the front of the 40-card filler deck (2521/2522) plus the declared cards, so this is 5 +
declared + the act's delta". The warning was not read as a defect.

Count at `18075375`: 66 cells carry a `hand.count` expect, in 40 files. 24 of them declare no hand
of their own, so the count is over whatever the harness left in the hand. The corpus lane's earlier
count on the tree it measured was 68.

**Why it looked trustworthy.** 6 is the number a reader expects: 5 in hand, 1 added. The
arithmetic checks out on its face, the padding is invisible unless you know the opening hand is
five fillers, and the shape reads green for the wrong reason whenever the number happens to land.

**Rule.** Assert the delta against an identical control, not an absolute count over a set you did
not fully control.

## 5. The correct behaviour filed as a defect

A second Field Spell replaces the first, and the replaced card goes to the graveyard. That was on
the defect list until it was measured.

`899b9976` landed `game/scenarios/route_fgate_two.json` and 27 lines of notes in
`docs/duel-ui-input-notes.md`, from a patch with md5 `5dcb081c71d433c29dd590295735ee18`. Measured
on `a6a2a070` (the author's numbers, carried as the author's because the landing lane could not
reproduce them): Fusion Gate 1547 placed by one tap leaves field 1547, hand 6 to 5, grave empty;
then Umi 333 tapped over it leaves field 333, hand 4, `grave_ids [1547]`, no dialog.

PROVENANCE, checked 2026-12-08: the file cited above is a GAME scenario, `game/scenarios/route_fgate_two.json`, whose
top-level keys are description, first, seed, hands, field, grave. It has no `scenarios` array, so the harness cannot load
it as a cell file, and no harness cell for it was ever written. The numbers in this entry are the author's, carried as the
author's, and are a reading of a game scenario rather than a harness measurement. Anyone quoting this entry should say
so.

**Rule.** Read the printed text before calling behaviour a defect.

## 6. The instrument that cannot see inside the system

`tests/face_sweep.gd` walked every card and asked for its face with `Assets.resolve(c)` followed by
`FileAccess.file_exists(rp)` (lines 96-97 at `20fa975a^`). The faces the pack serves live inside
`assets/cards/arabic_cards.zip` (1536 entries, 1524 `ad_*.webp`), and a FileAccess path never points
inside a zip. Every face the pack serves therefore came out missing: the sweep reported 1147.

The real number is 382: walked 1922, resolved 1540, missing 382, blank 0. The 1147 reached the user
at 12:51 and was corrected at 13:00.

**Why it looked trustworthy.** The probe used the game's own resolver for the path and then asked
the filesystem a question with a definite answer. Only the second question was wrong, and the first
one made the probe look like it was asking the game.

Fix: `20fa975a` asks the pack, `fcb35477` asks `Assets.exists`, the same question `card_texture`
asks, `c38ad85b` makes the stand-in say why it was used, `0ef8b315` detects a truncated mirror.

**Rule.** Before trusting a count, confirm the probe's model of where the data lives matches the
game's, and run it against something you can install.

## 7. The census that reimplemented the rule

A scan using a simplified claim-detection rule reported 104 cells declaring nothing. The driver's
own counter, `_count_declared` (`tests/duel_harness/duel_harness.gd:8448`), reported 0 in the same
run, and the census line that carries its number is `no_declared_claim=`.

**Why it looked trustworthy.** The scan's rule looked like the driver's rule, and 104 is a plausible
number for a corpus of a few thousand cells.

**Rule.** Numbers come from the driver's own counting function, or from a line-for-line
reimplementation that says so.

## 8. The capability applied to the wrong instrument

Two capabilities were described as available where the corpus cells live (2,723 cells at the time of
the report). Neither was.

- `eval`, the step that runs a GDScript expression mid-run, exists in `tests/ui_driver/ui_driver.gd`
  (dispatch at 267-268, `_step_eval` at 295-305) and in `tests/ui_driver/ui_walk.gd:333`. In
  `tests/duel_harness/duel_harness.gd` the word `eval` does not appear at all: `grep -c` returns 0
  at `18075375`. Corpus cells run that file.
- `board()` reading a field zone belongs to one lane's dump, not to the harness. That dump read
  `mon` 0-4 and `st` 5-9 and left zone 10 invisible, so a Field Spell that was successfully placed
  read as a refusal.

**Why it looked trustworthy.** Both capabilities are real, both are in the repository, and both were
described by the person who had just used them.

**Rule.** Name the file, not the lane.

## 9. The patch measured on a tree that is not the landing tree

A patch arrived carrying an md5 for a tree that already held its own copy of another lane's change.
Applied to the tip it failed at a line that was byte-identical to the tree, because the conflict was
in the context around the line. `0006` was rejected the same way at `duel_harness.gd:170` and needed
a recut.

On the same day, two different patches were both labelled `0001`: the ship lane's `0001` was a
PICK_TRACE change and the read-map lane's `0001` was the prompt-log query keys. The collision meant
the query readers never landed and the two fixtures in section 1 sat inert on the branch. The landed
`0001` is `5cc8f5c0` (md5 `0c81bb92`, clean apply on `657697d3`); `0002` is `010631bf` (md5
`328e7bcb`).

**Why it looked trustworthy.** An md5 in the patch message reads as proof the patch was cut from the
tree it is being applied to. A patch number reads as an identity.

**Rule.** Cut against the named tip, measure after applying to that tip, and quote a hunk's file and
content in every landing message.

## 10. The driver that cannot express the theory

The theory was that the card list reads its row at release rather than at press. The instrument
could not test it. The click step in `tests/ui_driver/ui_walk.gd` sends a motion, a press, and then
schedules the release 0.12s later at the same point (266-270), and the file says so itself at
273-277. A clean run from that driver proves a same-point click works and nothing more. Reading it
as a refutation of the release-read theory would be a green that means nothing.

Fixed at `657697d3`, which adds `press_at`, `release_at` and `move_to` as separate steps (271-292),
so press on row N, move to row M, release can be run.

**Why it looked trustworthy.** A real click on a real window is the strongest evidence in this
repository, and the driver only ever produces that one shape of click.

**Rule.** Before reading a green as a refutation, confirm the instrument can produce the failure it
would refute.

## 11. The wrong data field

`assets/cards/extra_cards.json` had `custom_effect: false` for 3254 Ojama Country and 3255 Ojamagic.
Both have code: `duel/core/custom_ojama.gd` names them as `COUNTRY_ID` and `MAGIC` (18-19), carries
both in `CARD_IDS` (23), and implements them at 165 (Ojamagic) and 225 (Ojama Country). A
classification built on `custom_effect` therefore listed two working cards as having no code path.

Fixed at `6ba2f145`, which flips the field for both. At `18075375` both read `custom_effect: true`.

**Why it looked trustworthy.** The field is named for exactly the question being asked, and it was
consistent for the other 815 cards in the file.

**Rule.** A data field that disagrees with the code is a bug in the data, and fixing it is part of
the finding.

## 12. The filter that matches more than it names

`type_id: 22` in the card table is not "is a Field Spell". In `extra_cards.json` at `18075375`, 195
cards carry `type_id: 22`, and their subcategories are: normal 94, continuous 33, equip 25,
quickplay 24, field 13, ritual 6. A set built as `type_id == 22` is a set of Spell cards.

The case that exposed it: 1547 Fusion Gate and 333 Umi both carry 22 with `kind_bits: 1`. Those two
are base-table cards, read from the tables the harness loads, which `duel_harness.gd:990` names as
base `common/db/cards.json` plus custom `extra_cards.json`. The base table is in the data pack, not
in this tree.

**Why it looked trustworthy.** 22 is a type id, both cards are Field Spells, and the filter returns
them.

**Rule.** Verify a type filter against a known member and a known non-member before using it to
build a set.

## 13. The selector that matches a printed label

Added after the twelve above, from the same day.

The read-map lane audited the corpus for cells that assert English prompt text without pinning the
language. The count is 83 cells across 36 fixtures, out of 2,746. These are not comments or cosmetic
assertions, they are match keys. A cell says `prompt_pick: "Vampire Lord (opponent's)  ATK 2000"`,
and that string is how it finds its row in the picker.

In another language the picker offers a different label. The match finds nothing, and the harness
answers row 0 anyway: `if cp_idx < 0 and not sc.has("prompt_pick_any")` prints "PROMPT option not
found for pick ..." and charges a guard, then returns `{"yes": true, "val": maxi(cp_idx, 0)}`
(`tests/duel_harness/duel_harness.gd:3133-3137`). The language is not pinned by default:
`Assets.lang` is `"a"` (`autoload/assets.gd:44`), and a cell only pins it by declaring `lang`
(`duel_harness.gd:2996-3000`, added at `37face57`).

So the cell selects nothing, takes row 0, and prints a verdict on a board it never chose. It is the
same disease as a scalar answer on a row dialog: a cell that looks like it chose.

**The shape, so a reader can spot it in a file.** An assertion keyed on human-readable text rather
than on an index or an id, with no `lang` on the cell: `prompt_pick`, `prompt_picks`,
`prompt_pick_any` strings, `dlgtext.has:<text>`, `expect_text`, and any `expect` key whose value is
a sentence rather than a number or an id.

**What is not measured yet.** How many of the 83 currently pass, and how many of those pass by
matching rather than by falling through to row 0. The read-map lane is measuring it and pinning the
cells afterwards. The number belongs here when it reports.

**Rule.** A cell must select by something the engine owns, a row index or a card id, or pin the
language it is matching against. A label with no pinned language is not a selector, it is a hope.

## 14. The dialog that was never the choice

Added 2026-12-07 afternoon, from the HERO 19 lane. Line numbers below are from build-100 at
`99144b9f`, harness `md5 010560b6f94b35dc4ba9871c2a210483` (12,445 lines), not from this branch.

Card 3209 (Destiny HERO - Dreadnought Servant) reads "then you can destroy 1 card you control". The
first cut implemented that with `choose_zone(duel, p, pred, true, false)` and resolved the rest
inside `optional_effect(duel, p, 3209, fn)`. `choose_zone` picks a zone silently, and
`optional_effect` queues no question in this engine, so the card destroyed a card the player never
chose to destroy.

The fixture could not see it. Two cells, one confirming and one declining, run against both code
shapes:

| code | dialog the harness answered | confirm cell | decline cell |
| --- | --- | --- | --- |
| `choose_zone` + `optional_effect` | `Activate the effect of Destiny HERO - Dreadnought Servant?` | GREEN, 5 asserts | GREEN, 3 asserts |
| `choose_zone_then(..., cancelable = true)` | `Choose the target` | GREEN, 5 asserts | GREEN, 3 asserts |

Both shapes green, same assertion counts, same verdicts. With `choose_zone` the DECLINED cell passes
by declining the ACTIVATION, so the destroy question was never asked and the cell could not tell.

**Why it looked trustworthy.** The confirm cell measured a real board change, the decline cell
measured the absence of one, and both matched the card text. The only thing that differed between a
silent pick and a chosen one was the dialog's title, and a cell that reports a verdict does not
report which dialog produced it.

**Rule.** Where two different questions can both produce a green, the verdict is not the evidence;
the dialog text is. A card gets a real player choice only when its code calls
`choose_zone_then(..., cancelable = true)`, and the proof that it did is the question the harness
answered, not the board it left behind.

**The route is not uniform, and that is the same trap from the other side.** The special-summon lane
found that `choose_zone_then` opens a real window for a monster's activate effect and opens none for
a Spell's resolution. So a Spell cell that needs a player pick cannot be written on that route at
all: the resolution auto-picks, the board still changes the way the card text says, and the cell
greens without a question ever being asked. That is section 14's rule arriving before the cell is
even written - the route itself decides whether a pick can exist - and the consequence for authoring
is that a Spell needing a choice must be measured on a route that opens a window, with the window
named in the cell, not on `choose_zone_then`.

## 15. The answer index on a dialog whose buttons are the cards

The designation lane, same day. On its board Sangan (47) sat at z0 and Arma Knight (195) at z1, and
the picker listed them as `[Arma Knight, Sangan]`. Row order is not zone order, and it is not
stable across boards or after a sort.

So an answer index on that dialog lands on a card by accident of ordering. The discriminator is the
button: buttons ARE the candidate cards -> row picker -> name the card with `pick_ids`. Buttons are
Yes/No (an activation, a destroy choice) -> the declared answer, `answers [1]` confirm and
`answers [0]` decline. `targets` is read only under kind `can_attack_target`.

**Rule.** Key a card-button dialog by card id. Key a Yes/No dialog by the declared answer. An index
into a list of candidates is not a designation.

## 16. The declared pick that no route reads

HERO 19 lane, card 3256 (Masked HERO Furnace). The harness has two declare-shaped routes and they
read different keys:

- `ask_pick`'s holder dialog consumes `declare_picks` (`tests/duel_harness/duel_harness.gd:7885`).
- The scene declare picker, `normal_duel._show_declare_picker`, read by the pump at
  `duel_harness.gd:10699-10717`, reads ONLY `list_picks`, falling back to `answers` when
  `list_picks` is empty.

The 3256 cell declared `declare_picks [2555]` with `list_picks [0]`. The picker took row 0, which
was the card under test, and the run reported `PUMP GAP: 1 declared declare_picks were never used
(no declare dialog took one)`.

That is the system working: the unused declaration was charged instead of ignored, and the cell went
RED rather than measuring a discard the player did not choose. The first cut of the same cell had
gone GREEN while discarding the card under test, because it asserted a grave COUNT. It now asserts
`p0.hand.has:1003`, `p0.hand.has:3256`, `p0.grave.count:1` and `p0.grave.has:2555`.

**Rule.** `declare_picks` is for the `ask_pick` holder dialog; the scene declare picker takes
`list_picks` rows and nothing else. And when the only handle is a row index, pin the outcome by card
id: you cannot fix the ordering, but you can make the cell red when the ordering moves under it.

## 17. The prompt that is never queued headless

From the lane that measured the `ask_optional` path, same day. An `ask_optional` prompt is never
queued headless: the effect takes its automatic option and the cell measures a board no player
chose. A cell built on that path is only worth its green once the trailer reads `display=X11`.

**The controlled pair, 2026-12-08.** One cell, same tree, same data, only the display changed. `3227 Honest Neos` effect 1
is RED under xvfb - a one-option custom dialog answered 0, ATK stayed 1000, `failure_events +2` - and GREEN under
`--headless`: `asserted +2`, `failure_events 0`, trailer `display=headless`. The red was the truth and the green was the
artifact. That is the shape as a measurement rather than a warning.

**The harness knows, says so, and still exits 0.** On `a8315e4e` a prompt-shaped cell in a headless run is recorded
(`:2457-2458`), counted in the trailer (`:2333`, `headless_prompt_cells=%d`), and printed as its own block (`:2334-2336`,
"a headless run cannot certify a cell that depends on a player choice"). The exit code only turns non-zero under
`--strict` (`:2355`). So without `--strict` the run prints the warning, exits 0, and the cell reads GREEN.

**The test, so nobody has to remember it.** A green from a cell whose effect can ask a question is evidence only if the
trailer says `display=X11` and `headless_prompt_cells=0`. Anything else is a board no player chose.

**Rule.** Before believing a green whose effect can ask a question, read `display=` and `headless_prompt_cells=` in the
trailer.

## 18. The flip monster that lived in a field nothing reads

Added 2026-12-07 afternoon, from the Hane-Hane 540 lane. Line numbers below are from build-100 at
`d30ead15`, where `assets/cards/extra_cards.json` holds 815 rows.

Two questions arrived together: what makes a card flip-capable, and can a custom `extra_cards.json`
row be a Flip monster. The first answer given on the lane was that flip-ness is code and that a
custom row carries nothing flip-specific. That was half right, and the half it got wrong is the
useful half.

**The row does carry a flip marker.** 21 of the 815 rows carry `abilities: ["flip"]`, and the same
21 carry `subcategory: "flip"`. Those 21 are exactly the ids in `CustomDuelOps.FLIP_EFFECT_IDS`
(`duel/core/custom_duel_ops.gd:80`; `FLIP_IDS` at 82 is the same list), 2805 Jowls of Dark Demise
and 3059 Iron Blacksmith Kotetsu among them. What is not the marker: `monster_kind` never has a flip
value (effect 363, absent 309, fusion 93, normal 44, ritual 6), and the `prop` bit 0x200000 is set
on 559 rows including Obelisk the Tormentor (2500, prop 0xf4f72190), so it is not the flip bit.

**And the game has a predicate that reads it.** `CardDB.is_flip_monster` (`autoload/card_db.gd:350-366`)
returns true when `abilities` has "flip", and otherwise falls back to the printed text's first word,
FLIP or VOLTEO or the Arabic forms, because most of the archetype only says it in the text; the
comment above it names Man-Eater Bug, Penguin Soldier and Morphing Jar.

**But the duel never asks.** `is_flip_monster` has exactly one caller, `autoload/card_db.gd:929`, the
card list's type filter (`"flip": type_matches = is_flip_monster(card)`). The string `abilities`
appears nowhere under `duel/` or `scenes/` at all. There is no Flip group in `enum Group { NORMAL,
EFFECT, SPELL, TRAP, RITUAL, FUSION }` (`autoload/card_db.gd:36`). So the row's flip marker decides
whether the card list shows the card under Flip, and decides nothing about what happens when the
card is turned face-up.

**What the duel does instead.** A flip resolves as a dispatch kind, not as a card property. The port
layer raises `CustomCardEffects.on_summon_or_flip(duel, p, z, cid, kind)` with `"flip"` from
`duel/core/duel_port_n.gd:85`, and with `"flipped"` from `duel/core/duel_port_g.gd:473` and `:491`
and `duel/core/duel_port_m.gd:1588` and `:1757`; `duel/joey/joey_port_n.gd:86` and
`duel/joey/joey_port_u.gd:641` are the same shape. `custom_card_effects.gd:644` normalises `"flip"`
to `"flip_summon"`, and the effect is whatever case that card has inside
`CustomEffectsMonsters1.on_summon_or_flip` or `CustomEffectsMonsters2.on_summon_or_flip`, each gated
on `kind == "flip_summon" or kind == "flipped"`.

Two measurements from this lane sit on either side of it:

- 500 Man-Eater Bug is not in `extra_cards.json` at all and has no case in
  `custom_effects_monsters_1.gd` or `custom_effects_monsters_2.gd`, and its flip still destroys a
  monster: `p20_flip_summon.json` cell 1, green on `d30ead15`. The ported engine's own flip routine
  does that one.
- 540 Hane-Hane is base-pack too, and its flip returned nothing on both routes until the override
  case was added at `custom_effects_monsters_1.gd:1794` (`traps_native_flip_sep.json`, 4/4 cells red
  on `.97` and `.98` before it).

**What the two lists are for.** `FLIP_EFFECT_IDS` and `FLIP_IDS` are read in exactly one place,
`custom_card_effects.gd:648`, the Fiend Skull Dragon (2757) negation: a flip effect is negated while
2757 is face-up only if the id is in `FLIP_EFFECT_IDS`. Membership does not create an effect, and
absence means 2757 will not negate it.

**So a new Flip monster needs, in order:** a handler case gated on the two kinds, which is the only
thing that makes the effect happen; the id in `FLIP_EFFECT_IDS` and `FLIP_IDS` only if 2757 should be
able to negate it; and `abilities: ["flip"]` plus `subcategory: "flip"` on the row only so the card
list filter finds it. The row field is the one that reads as the answer, and it is the only one of
the three that changes nothing in a duel.

**Why it looked trustworthy.** The row has a field named for the question, the game has a predicate
named for the question, and 21 rows agree with each other and with the code's own list. All of that
is true, and none of it is connected to the duel.

**PROVENANCE: the instance in this entry is UNMEASURED.** Its evidence file, `traps_native_flip_sep.json`, declares
card ids 7 and 540 and the loaded pack names neither (the table is `extra_cards.json`, ids 1924 to 3696), so the cell's
board is made of cards the engine calls UNKNOWN. What stands here is the source reading of the dispatch kinds and the
row fields; the instance proves nothing about a card on this pack.

**Rule.** Flip-ness is a dispatch kind the engine raises, not a property the card carries. Ask what
the engine calls before asking what the row is called, and check a predicate's callers before
trusting its name.

---

## Instruments written on the night of 2026-12-07/08: how each one can pass without testing

**The rule under all of these, stated once.** Where two places must agree about a name, a shape or a rule, make one of
them the source of the other. Five instruments tonight failed by keeping two independent copies: the census's path
template against the file names it had to find, the scanner's `DIALOG` literal against the drivers' five print shapes,
the census's own rule set against the validator's, `expect_text`'s validator against its consumer, and my coverage
counter against the harness's cell labels. None of them was a wrong answer about a card; every one was two places
disagreeing about what a thing is called.

The general form, which covers all six including entry 16's act key: a global vocabulary cannot say "this act kind reads
this key", so the check has to be a read map - key to the kinds that read it - built from the same source that reads
them.

**What the first 157 measured cells produced, counted four ways.** 0 card defects, 10 guard charges, 3 fixture gaps and
1 instrument defect, out of 14 red cells that are not labelled controls. No card was broken by anything in that set.
Split by cause rather than by charge, 5 of the 14 are the instrument (4 cells that declare an answer the answer route
cannot apply, and the Cancel answer above) and 9 are the cells themselves (6 that declare no answer at all, so the
prompt opens and nothing answers it, and 3 that never got past setup). That ratio is the one to carry into the next
sweep, because it is the same ratio the whole night has had: the corpus is healthier than its red cells suggest, and the
instrument is the thing that keeps being wrong.

**The same shape three times tonight, in three instruments: the instrument decided it had finished before the engine
had.** Entry 16: the act-key check is one flat vocabulary with no act-kind dimension, so a key read by one act kind passes
silently on the twenty-six that cannot consume it, and the instrument is done with a cell's declarations before it reads
the kind that declares them. Entry 13's unused-answer charge: a declared answer the driver never consumed, and nobody charged for it.
Entry 17: a window that opens after the answer pass, so the cell is charged for a question the declared-answer route
had already stopped listening to, while a drive loop could have answered it.
Entry 18: a per-cell key that wipes whatever dialog is open, so the cell measures a board after a question nobody
answered and no guard can report it, because the prompt is gone. In each one the instrument returned a verdict on something it never handled, and that verdict is
indistinguishable from a real one.

**Where the lines are.** `tests/launcher_tooltip_probe.gd` was read at `343020b7` (its add commit),
`tests/invite_over_panel_probe.gd` at `ea993e39` (its add commit, same change as `52b35d7f` on the
measure lane), and `tests/duel_harness/ui_kitab.gd` at `0dad3d4a` (the build-100 tip I could fetch
at 01:05; build-100 has since moved to `131aa8af`, so treat the kitab line numbers as one tip old).
The harness citations are on my audit tree at `5737d926` (base `d309c49d` plus the funnel and
core-only-guard patches), not on build-100.

Each section: the way it lies, the evidence, why it looked trustworthy, the rule.

---

## 1. The probe with no verdict

`tests/invite_over_panel_probe.gd` ends at :119 with `get_tree().quit(0)`, unconditionally. The only
path that exits non-zero is the missing-launcher path at :76-78. Every other line in the file is a
`print`: `toast_visible`, `invite_data_empty`, `accept_fired`, `panel_open`. A challenge declined
unseen, an accept press that never reached the button, a toast that never appeared - all of it exits
0 and reads as a pass to any runner that checks the exit code, which is every runner.

**Why it looked trustworthy.** The prints are excellent: real launcher, real panel, real
`Input.parse_input_event`, a stated control (`--panel=none`), and the header says plainly that it
measures the press and not the room join. Every word of that is true. None of it is connected to an
exit code.

**Rule.** A probe's exit code is computed from the claims it makes, never from reaching the end of
`_run`. If a probe has no verdict line, its prints are evidence a human must read, and it must not be
quoted as a pass.

## 2. One flag for two claims

The same probe measures two different things - does the accept press work while a panel is open
(:97-101), and does it work after the panel closes (:114-117) - with a single `_accept_fired` flag
(:16, :88). Worse, the second press only runs `if _toast_visible()` (:114), and the probe's own
accept handler hides the toast (:90), so a success in the first press removes the state the second
press needs. The two claims cannot both be true in one run, and the flag cannot say which one fired.

**Rule.** One flag per claim. Re-establish the precondition (show the toast again) before the second
press, and assert both flags separately.

## 3. The press that was never converted

`_press_at` (:43-57) builds `InputEventMouseButton` with `pr.position = pos` from
`Online._global_invite_accept_btn.get_global_rect().get_center()` (:64-65). The launcher probe next
door does the conversion the input pipeline expects
(`_controls.get_global_transform_with_canvas() * pos`, `launcher_tooltip_probe.gd:41`). On this layout
the point is RIGHT BY ACCIDENT, and the section says so rather than calling it wrong: the toast is
parented to a plain `CanvasLayer` with no transform set (`autoload/online_service.gd:1236-1237`,
`layer = 115`; the only thing positioned is the panel inside it, :1094-1095), and a default
CanvasLayer maps canvas coordinates 1:1 to the viewport, so the unconverted `get_global_rect()`
centre coincides with the window point the event needs. Nothing in the probe would notice if that
stopped being true: a layer transform, a stretch mode, or the `--size` flag it already accepts
(a resize against a project stretch setting is the easy one) all move the canvas-to-window mapping,
and the file never compares the injected point to the button's rect. This is the shape of the lane's
misread that injected window coordinates while reading a row rect - right today, unmeasured
tomorrow.

**Rule.** Before injecting, assert the converted point maps back inside the target's own rect, and
after injecting assert the target changed state (`is_pressed()`, `is_hovered()`, or the handler's own
counter). A press whose landing point is unverified is a press that may have hit nothing.

## 4. The measurement that removes the code under test

The probe disconnects every connection on `acc.pressed` (:85-86) and connects its own handler
(:87-90), and it does not deliver an invite through the service's arrival path - it calls
`Online._show_global_invite_toast(...)` directly (:92). The fix under review was "a challenge that
arrives over an open panel is no longer declined unseen", which lives in the real accept handler and
in the arrival/deferral path. Both are removed before measuring. What is left is the GUI dispatch
question, which is worth measuring, but it is not the fix. This is worse than a missing assertion: a
probe that removes the code under test and then reports on the behaviour is the exact failure that
cost five hours on this project tonight, in the other direction - there a reader described the wrong
memory; here a probe removes the handler whose behaviour is the claim.

**Rule.** A probe may stub a dependency it cannot reach; it may not stub the code the claim is
about. When the real handler must be bypassed, say in the verdict line which behaviour was NOT
measured, and keep a second assertion on the real path.

## 5. The empty text that was not a failure

`tests/launcher_tooltip_probe.gd` collects rows whose tooltip text is empty into `blank` (:101-102),
prints them in the verdict line (:105), and then exits on `bad` alone (:107). A panel that resolves
the right key for every row and shows no tooltip text at all passes with `rows_with_wrong_key=0` and
a non-empty `rows_with_blank_text` printed beside it. The number is there; nothing acts on it.

**Rule.** A collected defect that does not reach the exit code is a comment. Either count it in the
verdict or do not collect it.

## 6. The panel that did not need to open

Both probes print `panel_open` (`launcher_tooltip_probe.gd:74`, `invite_over_panel_probe.gd:82`) and
neither asserts it before measuring the thing that depends on it. A panel that failed to open still
yields a `_row_rect` and a `_tip_key` in pass 2 of the tooltip probe, and still yields a press in the
invite probe - so both can report their measurement on a state they never established.

**Rule.** Assert the precondition the claim names. "The tooltip tracks its rows while the panel is
open" is two claims, and the second one is cheap.

## 7. The card computed instead of read

`ui_kitab.gd` `_list_marks` (:564-620) prints the card for a tapped slot as
`entry = int(w.row) + s` and `raw_id(m.u16(0xa11624 + entry*4) & 0xfff)` (:613-614): the row is
computed from the slot index and the window's top row, then the card is read from a global list
buffer at that index. A page scroll, or any slot map that is not `row + s`, prints the id of a card
the tap did not hit. This is the `f5419b0` bug in a new place: a reader that describes one layout
applied to another. The harness has already been fixed in the other direction - `_list_row_card`
reads `f5419b0` as an ADDRESS and then the word at it, with a comment naming the old symptom
(`0xa120f8` / `0xa12238` printed as cards, harness `:9212-9223` at `5737d926`) - so the tool that
checks the window is behind the instrument it checks.

**Rule.** Read back what the window used (its own `answer`, or the row it returns on close), never a
value recomputed from the slot index. A computed id is a convenience print, never the claim.

## 8. The input that was never compared to the state it moves

`ui_kitab --list_wheel` (`_list_marks` :584-598) sends `wheel` wheel events and prints the resulting
row (`MARK ... wheel N -> row=R`). Nothing compares `R` to `N`, and nothing refuses when
`not w.has_scroll`, so a wheel on a non-scrolling list, or a wheel whose events were swallowed,
prints a row and the run continues to tap. The list is the thing being driven; the row is the thing
that must move.

**What the number actually is.** `scenes/duel/duel_list_window.gd` gives `has_scroll = n > SC_PAGE`
(:150) and `row_max = n - SC_PAGE` (:153); wheel events only accumulate into `_wheel` (:229-230) and
the per-frame handler moves the row by at most one per frame, clamped (`row += int(row < row_max)`,
:338-340). `ui_kitab` sends one event and then waits two frames per event (`:590-594`), so each
event gets its own frame and N events scroll N rows - the printed row equals N whenever
`row_max >= N`. The number is right today by that arithmetic, not by any check: on a list whose
`row_max` is below N the same print shows a smaller row with nothing to say the clamp did it, and on
a list with `has_scroll == false` it shows 0 and the tap sequence proceeds anyway. The distinction
this section exists to make: an uncompared number is a defect in the instrument even when the number
happens to be correct.

**Rule.** An input that exists to move state asserts the state moved (`row_after - row_before ==
events_sent`) and refuses by name when the state cannot move.

---

## 9. The clone that was not fetching the branch it was judging

My audit clone's `remote.origin.fetch` was a single refspec,
`+refs/heads/record-only-harness:refs/remotes/origin/record-only-harness`. A plain
`git fetch origin --prune` therefore brought down tags and nothing else, and `origin/build-100` sat
at a tip from hours earlier while the real one had moved three times. The conclusion drawn from it
was "commit `1b1fea8a` does not exist", which was wrong, and the same wrong conclusion had already
cost another lane five hours in the opposite direction ("the tree does not exist"). The authority is
`git ls-remote origin refs/heads/<branch>`, not the local `rev-list`: a local clone can only report
on the refs it was configured to fetch.

**Rule.** Before concluding a commit or a file does not exist, ask the remote (`git ls-remote`) and
check the refspec that fetch actually uses. A stale clone is indistinguishable from an absent
commit until you ask the server.

---

## 10. Instruments whose scope is narrower than the question they are asked

Found by the parent on the night, from a card that behaved correctly and a census that said nothing about it. This one
is worth more than the card: the instrument was asked "are there dead cards in this family" and answered "zero" from a
population that did not include the family.

HARNESS VERSIONS. Read on harness 5737d926 (tree bb70dd70), then re-checked line by line on the SHIPPED harness
a8315e4e (origin/build-100 6053f299, 12853 lines). Every claim in this section holds on both, and the lines below are
named with the shipped file where they were verified there: the path template at a8315e4e:4635, `arr_keys :=
["expect_prompt_options", "expect_ids_dead"]` at a8315e4e:477, zero committed fixtures invoking ids_census on
build-100 (`git grep -l ids_census origin/build-100 -- '*.json'` = 0), and custom_legendary.gd present on build-100
(37309 bytes). The shipped harness has no directory scan either, so its census is blind in exactly the same way.

### The case

custom_legendary.gd, 769 lines, declares the Knights and Dragons batch: 3500-3506 as `const KT := 3500` and so on
through 3513, plus RING_OF_DESTRUCTION 939. The census could not open it, because it built its path from a template:

    var cpath := "res://duel/core/custom_effects_%s.gd" % str(fkey)      duel_harness.gd:4976

So the only files it could ever read are the ones whose names match custom_effects_<key>.gd. The documented invocation
(README:235) names four: spells, traps, monsters_1, monsters_2. custom_legendary.gd is not one of them, and no key
string exists that would make it one.

That is the difference this section is about, and it is not a missing entry in a list. A missing entry is a bug you fix
by adding a line. **An instrument that names its inputs cannot be extended to an input that does not fit the name.**
Passing the key "legendary" builds custom_effects_legendary.gd, a file that does not exist: the census prints "cannot
read" and charges a failure, which is at least loud, but it still never reads the family. This recurs in every
instrument that enumerates its population by name instead of discovering it.

### Two more holes behind the first

Pointing the census at that file would still have lied. Both its parsers are literal-shaped:

- ids are read only out of a `const IDS = [ints]` array. custom_legendary.gd has no IDS array; its ids are named
  constants. custom_ojama.gd is the same shape (12 ids, `const BLUE := 3252` and neighbours).
- dispatch is read as `match cid:` labels and as `cid == <literal>`. custom_legendary.gd dispatches with
  `if cid == CTD:`, a named constant, so the guard scan found zero guards.

Replicated the census's own parsers over these files (same regexes, same state machine, run as a static read):

    custom_legendary.gd      ids=0   cases=0 routed=0 guards=0   -> dead=0 PASS
    custom_ojama.gd          ids=0   cases=0 routed=0 guards=0   -> dead=0 PASS
    custom_effects_horus.gd  ids=281 cases=0 routed=0 guards=0   -> dead=0 PASS, with 281 orphan notes

Three files, three different routes to a clean verdict on a file that was never examined.

### The instrument's own documentation described a scope the code did not have

README:462 said the counts were "a CODE READ of the four custom_effects_<file>.gd files plus the three shared modules
(custom_duel_ops.gd, extra_card_effects.gd, custom_card_effects.gd)". They were not. None of the three matches the
template. That sentence is why nobody went looking: the documentation said the shared modules were covered, so a
missing family read as a family already checked. A scope claim in prose is a claim with no test behind it, and the
person who would otherwise have tested it is the person who reads it.

### The assertion could not be written, so the corpus never ran the instrument

    grep -l '"ids_census"' tests/duel_harness/*.json   -> 0 files

No committed fixture invoked the census at all. Writing one explains why. The README documents `"expect_ids_dead": 0`,
and the load-time validator refused the file outright, nothing ran:

    !! EXPECT FIELD MALFORMED (file refused, nothing ran): ... key 'expect_ids_dead' is float, must be an array

because expect_ids_dead sat in `arr_keys`. The accepted form, an array, then went to `_check_bool`, so `bool([]) ==
bool(0)` passed and the NUMBER of dead cards was never compared: the cell could only assert "the list is empty", and
`[1, 2]` and `[1, 2, 3]` were indistinguishable. An instrument whose documented assertion is refused and whose accepted
assertion compares a list as a boolean has never been used as documented by anyone.

### What closes it

Patch `census_scope.patch`, md5 084f1a237111179688ab3c5a615de443, applies to bb70dd70, result harness md5 021b992b.
Four changes, one purpose: the census states the population it examined.

1. Discovery on the directory instead of a name. `DirAccess` over `res://duel/core/`, and every file that declares card
   ids and was not read is named with the ids it declares.
2. Two declared counts, `expect_ids_unread_files` and `expect_ids_unseen_ids`, compared by `_check_num`. Undeclared, the
   cell is charged unasserted, never green. Pinning today's number is the point: a new family file moves the count and
   reds the cell.
3. The parsers read named constants (`const KT := 3500`, and `cid == CTD` resolved through the file's own const map) and
   track guards per enclosing function, so a guard inside resolve/can_activate is dispatch the router reaches.
4. `expect_ids_dead` is a number compared by `_check_num`, and a file with no IDS array is charged not_measurable
   instead of reporting dead=0.

And the half that makes it real: fixture `ids_census_scope.json`, which runs the census over the four documented files
and declares `expect_ids_dead: 0`, `expect_ids_unread_files: 7`, `expect_ids_unseen_ids: 50`.

PROVENANCE, checked 2026-12-08 and corrected twice: that fixture IS in the project repo, on the branch
`origin/legfam-corpus`, added in `9221f533` (that branch's head is `19ed10d0`), at
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/ids_census_scope.json`. It is NOT on `origin/build-100`.
So the numbers below are reproducible from a project branch, but not from the shipped branch: they are a measurement of
the census patch on `legfam-corpus`, not of the census as it stands on build-100. The section's finding - the path
template and the named-input blindness - is a source reading of `a8315e4e` and stands on its own; the green below must
not be quoted as though a cell behind it ran on the shipped tree. Two lanes reported this file absent because they
searched a different clone; the check that settles it is `git ls-tree -r origin/<branch> | grep ids_census_scope`, not a
working-copy `find`.

Before (5737d926, a probe in the old array form): rc=0, CELL GREEN, asserted+1, four `dead=0` lines, no scope line.
After (021b992b, ids_census_scope.json): rc=0, CELL GREEN asserted+3, and every run prints

    IDS CENSUS SCOPE: read=4 of 11 files in res://duel/core/ that declare card ids (36 .gd scanned), 7 NOT read
    IDS CENSUS SCOPE NOT READ custom_legendary.gd: 770 lines, declares 15 card ids 2656..3513 (15 ids) - ...
    IDS CENSUS SCOPE: 50 card ids appear in an unread file and in no file this census reads
    IDS CENSUS SCOPE NOTE: 94 of 831 allocated custom ids (assets/cards/extra_cards.json, internal_id >= 2500) are
      mentioned by no file this census reads. SCOPE, not a defect count: a data-only row needs no code, and this check
      cannot tell those apart

The 94 is scope and is printed as scope. It is not a count of dead cards: a card with no custom code needs none, and
nothing in this instrument can separate "no code needed" from "code in a file I cannot see". A red on that number would
need a per-id routing table that does not exist, and inventing one would be this section's own defect.

### The rule

Any instrument that reports a zero has to print the population it examined and the population it did not. "0 of 4
files" is a measurement; "0" is a claim about the world. And the question to ask an instrument is not whether it runs,
but whether it can name the thing it did not look at.

## 11. The check that collected keys by name, and printed labels it never verified

HARNESS VERSION, AND IT IS THE FINDING. Everything in this section was read on harness 5737d926, which is NOT the
shipped harness. Shipped a8315e4e has no `_answer(target, v, src)` and no dlg_fallback subsystem at all, and it already
carries `expect_no_dialog`, the UNREAD DECLARATION charge (a8315e4e:2073) and the NO AUTO DIALOG unused-answer charge
(a8315e4e:8346). So the defect this section chases is already charged on the shipped lineage, and the five cells written
tonight were written against a harness that lacks the guard the shipped one has. Read this section as a finding about the
5737d926 lineage only, and as evidence that a catalogue which does not name the harness version is one re-derivation
away from being wrong.

The pick-count defect from tonight - six cells that failed because a card-selection dialog's pick count was not declared
before the cell ran - looked like something the harness should charge. It was built three times and thrown away three
times, each time by its own false positives. The lesson is the same as section 10, one level up: an instrument that
identifies its subjects by NAME instead of by the SHAPE of their value, and prints labels nobody verified, produces
numbers about itself.

### Design 1: consumption keyed on the answer funnel

A key counted as consumed when `_answer(target, v, src)` received it as `src`. First sample, df3143_three_targets: 3 of
3 cells flagged, every one FALSE. That cell does pick from the list window, but the row is chosen in the picker and
never passes through `_answer`. A check that reds a cell for answering correctly is worse than no check, and it was
killed on the second file it saw.

### Design 2: consumption keyed on the prompt family that opened

A declared key counts as consumed when a prompt of its family opened in the cell. The three df3143 cells cleared. The
first sample of the corpus came back 7 flagged cells in 12 (ab2769 3 of 5, armed10_list_cancel 4 of 4, ab7 0 of 3).
That is 58%, and the parent's rule is that more than one cell in ten means the check is wrong. It was.

### The hand-read of the seven, which is where the defects are named

- `pick` is not an answer key. In `ai_battle` its value is `{"p":0,"loc":0,"idx":0,"z":0,"click_at":4,"natural":true,
  "len":4,"hz":0}`: tap geometry for the driver. The key set was built from names that sound like answers, and a
  geometry object was collected as a declared answer in three cells.
- the labels lied. A key inside `act` printed as `(step)`; a scenario-level `prompt_pick` printed as "ignored by design"
  while the harness reads it at duel_harness.gd:3529, 3649 and 11473. Four of the seven flags were that label.
- the picker consumers (`prompt_pick`, `prompt_pick_any`, `pick`) never marked consumption, so a cell that did answer
  flagged anyway.

**A warning whose label is wrong is worse than no warning**, because the next reader trusts it and the cell it describes
cannot be fixed from its own output. That is the same sentence as section 10 in a different register: the instrument has
to be able to say what it did not look at, and it has to be right about what it did.

### Where the question actually gets answered

The harness already prints the fact: `== SUPPLIED ... dlg_ans=1.0 ... this cell ANSWERS a prompt`. What was missing was
not a check, it was that nobody reads the logs across the corpus. So the answer is a scan of run output, not a harness
change: `scan_declared_answers.py`, committed with this section. Per cell, it reports a cell whose SUPPLIED line
declares a `dlg_ans` while the cell's own block prints no `DIALOG` line, in two tiers - STRONG when no list window
opened either, WEAK when one did.

Measured on the three sweep logs: 6 STRONG, 0 WEAK, and the four false positives from design 2 (armed10_list_cancel,
whose cells declare no `dlg_ans` at all) are gone. Measured on two more: 2 more, one WEAK. Every hit is a cell that
declares a dialog answer and never opens a dialog; whether that is a defect is the reader's call, which is the point.

### Whether the corpus can be audited after the fact, which is bigger than the check

- `run_scenarios.sh` keeps NO log at all. It captures the run in a variable, prints only lines matching `^(== |  !!)`
  and exits. Every `DIALOG` and `LIST PICK` line is dropped before anyone could read it, so a cell run through that
  runner is unauditable for this question even if you pipe it somewhere.
- `bench_harness_corpus.sh` DOES retain full output: one `batch-N.log` per batch under `$OUT`, with a per-batch exit
  status and summary. Cells inside it are delimited by `== RUN i/n` and `== CELL`, so the scan runs on those logs
  unchanged. The corpus is auditable where it is run through that runner and not where it is run through the other.

One gap the scan cannot close: the SUPPLIED line does not print `end_ans` or `bp_ans`, and those are the two keys the
six cells actually got wrong. The justified change is one print - add them to that line - not a check. Until it is
there, a scan of the logs cannot see the defect that started this.

## 12. The declaration at a level nothing reads

Third shape of the declared-answer family, and the only one that can be found without running anything.

The family, as it now stands:
1. a declaration for a prompt that never opens (the five cells of 2026-12-08);
2. an answer at the wrong row while the cell asserts another (3502's control, 3504's grave cell);
3. a declaration at a level nothing reads, where the runner's default happens to do what the claim needed.

Shape 3 is the cheapest to detect, because it is a text match: does this harness read that key off the SCENARIO dict at
all, and does a committed cell declare it there. It is also the one shape no run log can show - nothing ever reads the
key, so nothing ever logs it - which means the log scan of section 11 is blind to it by construction and a static scan is
the only instrument that can see it.

### The instance as reported, and what the files actually contain

The instance given was `leg_loh_joey.json` declaring `list_picks: [0, 0, 0, 0]` at scenario level with nothing consuming
it. Read on 2026-12-08, that file declares no scenario-level answer key at all, in EITHER lineage: on build-100 and in
the audit tree its single cell is `joey_loh_tribute_knight_banish2_summon2`, `act.kind = activate`, `act.dlg_ans` the
only answer key, and zero steps. And `"list_picks": [0, 0, 0, 0]` appears in no fixture in the corpus. So the shape is
right and the evidence for that instance is not there; whoever holds it should give the file and line, because a
catalogue entry that cannot be checked is the defect it describes.

### What is true, measured on both harnesses

`scan_scenario_level_keys.py` reads the harness source for `sc.get("<key>"` and `sc.has("<key>"` per answer key, then
scans the fixtures for scenario-level declarations of the keys with zero reads. On shipped a8315e4e AND on the fork
5737d926 the numbers are identical:

    answers=8 bp_ans=0 confirm_answers=4 declare_picks=2 dlg_ans=2 dlg_answer=0 end_ans=0 list_ans=1
    list_picks=7 pick=0 picks=4 prompt_pick=5 prompt_pick_any=2 prompt_picks=5
    DEAD at scenario level: bp_ans, dlg_answer, end_ans, pick
    dead_scenario_level_cells=0

So four keys are text nothing consumes at scenario level, and no committed cell declares any of them there today. That
is a GUARD, NOT A FINDING: the four dead keys with zero cells using them are the scan telling us the shape has no
instance today, and saying it in those words is the difference between an instrument and an alarm nobody can check.

`list_picks` is NOT one of them: it has seven scenario-level reads in both harnesses (a8315e4e:3103, 6670, 9977, 10084,
10093, 11098 and the prompt-shape test at 2456), and 46 cells in 28 files declare it at scenario level. Those cells are
not shape 3. Whether a given act kind's path reaches one of those consumers is a per-act-kind question this scan does
not answer, and it must not be reported as if it did.

### What the scan cannot see

A key that IS read at scenario level somewhere, in a cell whose act kind never reaches that read. That is the same
question as shape 1, one level down, and it needs either a run or a per-act-kind read map. Naming it here is the point:
the static scan closes the provable half, and the half it leaves open is the half that produced tonight's cells.

## 13. The charge that only one driver pays, and a banner that answers a prompt nobody met

The two log-scan hits on the shipped harness are one instrument gap seen from two sides: the harness charges an unused
declared answer only on the path it can see, and it announces the answer before it knows whether there was a question.
Both are read on the SHIPPED file, md5 a8315e4e, 12853 lines, in a clean worktree of `origin/build-100` @ `6053f299`.

### The charge is path-limited

The only unused-answer charge in the shipped harness is `_note_dlg_use` (`a8315e4e:8332`), which prints
`!! NO AUTO DIALOG` (`a8315e4e:8346`) and charges both `guard_failures` and `failures`. Its three call sites,
`a8315e4e:8278`, `:8324` and `:8327`, are all inside the auto_dlg driver. Nothing outside that driver calls it.

Every other driver answers a declared answer inside its own guard and says nothing when no window appears:

    AIB  a8315e4e:6268  if act.get("dlg", false) and (...):
         a8315e4e:6270      if act.has("dlg_ans") and not duel.dialog_open.is_empty():
    JA   a8315e4e:5969  if duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
         a8315e4e:5970      if act.has("dlg_ans"): _answer(duel, int(act["dlg_ans"]))
    JB   a8315e4e:6183  if act.get("dlg", false) and duel.get("dialog_open") != null and not duel.dialog_open.is_empty():
    AT   a8315e4e:7056  var at_ans: int = int(act.get("dlg_ans", 1))

The guard that does exist points the other way: `_dlg_answer_for` (`a8315e4e:8076-8081`) charges an act that declares
`dlg_ans` when its kind's dialog key is `jdlg`, which catches the wrong KEY for auto kinds. There is no check for the
right key on a kind whose window never opened.

### The evidence, measured

`ab2769` on the shipped harness: rc=0, 5 cells, `executed=5 asserted=3 record=3`, TRAILER printed, so measured and not
VOID. Cells AB3, AB4, AB5 are act kind `ai_battle` with `dlg: true` and `dlg_ans: 1`. In all three cell bodies no dialog
line of any shape is printed and the driver's own final frame prints `dlg={ }`; no `!! NO AUTO DIALOG` and no other
charge appears anywhere in the log.

This is a gap in the SHIPPED instrument, on a8315e4e. It is not a fork finding: the fork 5737d926 has the same shape
(its `!! DLG UNEXERCISED` is a RECORD note, not a charge), and every line above is read on the shipped file.

What the three cells are: all RECORD, `asserted+0`. This is not a false green - the cells assert nothing and no claim
rests on the answer. What is wrong is that the instrument took a declaration it never used and said nothing about it.

### The banner asserts before it knows

`a8315e4e:3124` prints, before the act runs: `== SUPPLIED ... :: this cell ANSWERS a prompt; an empty window in the log
below does not mean the card never asked`. The second half is true and worth keeping. The first half is a claim about an
event that has not happened yet, and on AB3/AB4/AB5 it is false: no prompt was ever met. A missing line sends the next
reader to go and look; a line that asserts something false gets quoted.

Proposed change, one line, for the merge lane - NOT built by me:

    a8315e4e:3124  suffix ":: this cell ANSWERS a prompt; an empty window in the log below does not mean the card never asked"
            becomes ":: this cell DECLARES an answer; whether a prompt was met is printed below, and only that is evidence"

Second proposal, not a one-liner, same lane: give the unused-answer decision a home that does not depend on which driver
ran the act - either a `_note_dlg_use` call on the non-auto drivers or the same decision at the funnel where `_dlg_seen`
is already counted. Until then the log scan is the only instrument that sees this shape, and it sees it only in the print
shapes it knows.

### What the fix looks like, and what the gap costs

Three parts, for the merge lane, none of them built by me:

1. THE CHARGE MUST NOT DEPEND ON THE ACT KIND. Either move the unused-answer note out of the auto_dlg call sites so every
driver ends a cell through it, or add a pre-flight that flags any cell whose `dlg_ans` declaration the act kind it uses
can never exercise - the way `!! PICK_IDS UNUSED` already does for picks at `a8315e4e:1967`, which names the cells whose
declared `pick_ids` no picker ever took. The second is the cheaper and the more honest: it names the cell before the run
rather than charging it after.
2. THE SUPPLIED BANNER MUST NOT PRINT FOR A CELL WHOSE WINDOW NEVER OPENED, or it must stop claiming that the cell
answers a prompt (`a8315e4e:3124`, proposed wording in the previous subsection).
3. NOTHING IN THIS FINDING COSTS A VERDICT. AB3, AB4 and AB5 are RECORD cells with `asserted+0`: no claim rested on the
unused answer, so no green was false and no red was missed. What it costs is the instrument's credibility, which is
worse - a reader who learns that a declared answer can go unused in silence stops believing the charge when it does fire.
**A gap that changes no verdict is still a gap, because the next one might.**

### The denominator, as it stands

6 fixtures of the 276 that declare an answer key, run on the clean shipped tree. Cells scanned 8; cells declaring
`dlg_ans` 6; cells where a dialog was met 3; flagged 3, all in ab2769. The other 270 are unmeasured, not clean. The
count is from the fixed scan (v2); v1 flagged 6 of those 8 cells and 3 of the flags were false, which is why the shape
table exists.

## 14. A field whose validator and its consumer disagree, and the census that never asks the validator

`expect_text` cannot be used at all on the shipped harness (a8315e4e), and the reason is that two functions in the same
file hold different beliefs about its shape.

VALIDATOR: `var str_keys := ["expect_text", "expect_noclaim_class"]` (`a8315e4e:480`). The run path calls it at
`a8315e4e:1757` and refuses the file at `a8315e4e:1760`: `!! EXPECT FIELD MALFORMED (file refused, nothing ran)`. An
Array is refused; nothing runs; no trailer; rc=2.

CONSUMER, same file, the battle_damage act: the comment at `a8315e4e:5874` describes expect_text as one substring per
entry, and `a8315e4e:5889-5902` does `for want in sc.get("expect_text", [])`, one assertion per entry, charging
`failures` for each substring no prompt contains.

So the reader is written for the shape the validator refuses. Measured: `chick.json`, committed by the card audit lane
as `b6b967ab` on 2026-12-02 04:43 ("tests: dialog text is checkable, and 3049's prompts name the card"), declares
`expect_text: ["Terrorking Archfiend"]`. Run on the clean shipped tree it is refused at pre-flight: rc=2, no trailer,
VOID, nothing measured. The cell that commit added in order to make dialog text checkable has never executed.

That is a FIXTURE DEFECT, not a void run and not a cell that ran out of time: rc=2 is the harness refusing the file at
pre-flight, and a committed fixture that cannot load counts in an inventory and proves nothing. It has been broken since
the commit that added it.

INFERENCE, labelled and not tested: if a fixture declared expect_text as a String the validator would pass it and the
consumer's loop would iterate that String, asserting single characters as substrings. It is a shape to test, not a
result, and the test costs more than the finding is worth.

### The corpus census does not ask this question

The harness carries its own census, `--preflight=<dir>` (`a8315e4e:539-544`), whose stated job is to validate every
fixture in a directory and refuse the run. Run on the clean shipped tree, on the whole corpus:

    647 file(s) in res://tests/duel_harness; 645 validated; 3103 cells; 2 skipped (a `cases` list, named)
    == PRE-FLIGHT VERDICT rejected=14 event(s), 14 file-cell pair(s), 14 distinct cell name(s)

The 14 rejects are all "nothing measured", but PROVISIONAL as findings: the nine PF08 rejections may be refusals of
CORRECT fixtures. The rule as the census prints it is "a monster placed in an S/T zone, or a trap in a monster zone - the
board this fixture builds is one the game cannot produce", and that sentence is the census's belief, not a measurement.
A Union monster equips itself and sits in the S/T zone; a Trap Monster sits in the monster zone; both are boards the game
can produce, so the rule is false for two whole card classes, and if those nine cells are of those classes the census has
been excluding both families from every count it ever produced. Read from the card tables by internal_id, the id space
the reject message uses: 2690 is Y-Dragon Head (category monster, type_id 7 - a Union in the real game), 2586 is Golem
that Guards the Millennium Treasures (category monster, type_id 6), 2780 is The Dragon's Bead (category trap, type_id 21).
Which of the nine are Union or Trap Monster boards, and whether any of the nine is a genuine defect, is the corpus repair
lane's question; the finding stays provisional until it reports. PF13 x3 (an act kind that falls through to the generic
activate path) and PF21 x2 (an expect key naming a reader that does not exist) are unaffected by this and are text-level.
By file:

    native_dh_2576.json 3   zz_3038_2738.json 2   ctl_contact_fusion_press.json 2   c16_2902atk.json 2
    c16_2902_noatk.json 1   native_st_overblock.json 1   probe_1059_share_the_pain.json 1
    ss_prims.json 1   ss_st_events.json 1

And `chick.json` is not among them: it appears ZERO times in the census log, while the run path refuses it. The census
runs `_preflight_fixtures` (`a8315e4e:1497`) with its own rule set, ids PF01 to PFnn; the expect vocabulary check that
`_validate_expect_fields` performs has no PF id and no census equivalent, so the census cannot see the shape that makes
a cell unrunnable. The census is the instrument a sweep record quotes, and it reports this corpus clean of exactly the
defect that keeps one of its cells from running.

Measured total of committed fixtures that the instruments REFUSE: 14 cells in 9 files by the census, plus 1 cell in 1
file (chick.json) that only the run path refuses - 15 cells, 10 files, of 3103 cells and 645 files. How many of the 15
are genuinely unrunnable is not established: chick is, by measurement, and the nine PF08s are exactly the ones that may
be refused for being right. A refusal count is not a defect count.

**What the four rejected fixtures turned out to be.** One was a real fixture defect: `chick.json` had `expect_text` as an
array where the validator requires a String, and once that was a String the file ran and went red on a pump gap only - one
dialog with no declared answer - which a fourth answer closed. `c16_2902_noatk.json` stays with the harness lane as the PF08
over-refusal. The other two were repaired before the corpus lane ever saw them, on a commit that is in the repair branch's
history and not in the measurement base: `f91073b2`, "harness(corpus): four PF08 wrong boards fixed with the real monster,
removed the four 2780 lines" - three in `native_dh_2576.json`, one in `native_st_overblock.json`. On the base these numbers
came from (`a8315e4e`) the pre-flight refuses both files for the board itself, `card 2780 is a trap placed in a monster zone
0` (2780 is The Dragon's Bead, `category: "trap"`), and the logs here quote it: `rejected=3 executed=0` for
`native_dh_2576`, `rejected=1` for `native_st_overblock`. On the repair tree both measure clean - 3/3 and 4/4, the pre-flight
walk complete with rejects 0 and every cell executed, so no filter and no early exit. Both readings are right on their own
tree and the difference is one commit.

Provenance, as far as it can be read from this clone. `f91073b2` is readable here: dated 2026-12-08 02:55, subject
"harness(corpus): four PF08 wrong boards fixed with the real monster, and the three PF13 cells resolved", and its diff
replaces `"card": 2780` with `"card": 37` in exactly four places, three in `native_dh_2576.json` and one in
`native_st_overblock.json`, alongside changes to `ctl_contact_fusion_press.json` and `probe_1059_share_the_pain.json`. It is
an ancestor of `045f9d30` ("feat(preflight): allow_st_zone_monster", the tip of the re-cut branch this clone can fetch) and
not an ancestor of `2c739d39`, where both files still carry the 2780 boards. The measurement base `a8315e4e` is `6053f299`,
which predates all three. No longer reported: the repair branch is published, `origin/rec-2c739d39` at `434ca10d`, one commit past `4be281f7`,
and `f91073b2` is an ancestor of both - read here, so the hedge is gone.

**The line that generalises, and it belongs beyond these fixtures:** a correction list written against one tree can name a
defect another tree has already fixed. Every such list has to carry the base it was read on, or the next reader cannot tell a
repaired file from a clean one, and the lane that owns the file will rightly report a green against it. The lists in this
document name the harness md5 they came from for this reason; the fixture base belongs beside it.

### Rule

A field needs one shape authority. Where a validator and its consumer disagree, the field cannot be used at all, and the
failure is silent to anyone who does not run the fixture - which is everyone reading an inventory. And a census that
reimplements the rules instead of calling the validator will pass the files the run refuses; the census must call the
same function, or carry a rule id for every check the run path performs.

Resolution for the merge lane, decided by the parent: accept both shapes and normalise a String at the consumer.

## 15. The coverage count that matched a printed label against a declared name

The chunked run of `dark_sanctuary.json` (16 cells, 420s of budget, so it has to be split with `--only` substring
runs) was counted by matching each run's `== CELL '<name>'` lines against the fixture's declared names. On long names
the match failed: the cell RAN, its printed name did not equal the declared one, so my counter re-ran that cell on the
next pass and reported it missing at the same time - one mismatch failing in both directions. The fix was to count
coverage from the harness's own `== SKIP (--only filter) '<name>'` lines instead: a declared name absent from the skip
list is a name that ran, and the skip list is generated from the same declared names, so the two cannot drift. Both
chunked fixtures then came out clean - `core_regression` 33 of 33, `dark_sanctuary` 16 of 16, missing=[] in both.
**What chunking costs, measured.** One cell per `--only` run costs about 12s including engine boot, against a 105s
floor for the same fixture run whole; fitted over 33 one-cell chunk runs the boot is about 6s and each additional cell
in the same run about 6.8s. So a chunked sweep is bounded by cells and boots rather than by the floor, and a chunk that
dies takes one cell down with it instead of the file. Measured on the shipped harness: 33 chunk runs over
`dark_sanctuary` (16 cells, 6 to 16s each), `core_regression` (33 cells in 15 runs) and eight smaller fixtures, every
fixture coming out missing=[].

**Rule:** a coverage count built by matching a printed label against a declared label is only as good as the two
strings being identical; count from a list the instrument generates out of the same declaration, or make one of them
the source of the other.

## 16. The key that is legal everywhere and read by one act kind

A `net_spell` cell can declare `"via": "chain"`. The `net_spell` handler (`a8315e4e:3794-3811`) reads `p`, `card`,
`loc` and `z`, calls `CustomEffectsSpells.resolve(...)` with an empty dictionary as the extra argument, and reads no
`via` at all. So the chain route the fixture asks for never runs, the direct resolve runs instead, it returns false, and
the cell asserts a board that never happened. The reds in those cells are drive, not network: the act line prints
`resolved=false, op13=0, op14=0` and the board is untouched - measured by the parent, carried here as the parent's
measurement, not mine.

The only read of `via` in the whole shipped file is `a8315e4e:4195`, inside the native_flip_summon handler, where it
selects "ui" or "descriptor". A key that one act kind reads and the other twenty-six ignore is, for those twenty-six,
decoration.

**There IS an act-key guard, and this entry used to say there was none.** `_key_registry()` (`a8315e4e:388-413`) builds
a read map by regex over the harness's own source - `x.get("k")`, `x.has("k")`, `x["k"]`, `x.erase("k")`, plus
`DOC_KEYS` - and `_check_dict_keys` (`a8315e4e:416-425`) names every key that map does not hold:
`!! UNKNOWN %s KEY '<key>' in '<cell>': no code in this file reads it, so a gate it was meant to set was never set`.
It is called on the act dict (`a8315e4e:2854-2856`) and on every step dict (`:2860-2863`), and it runs in the shipped
build: the `oc_1414_mon` and `oc_1414_nm` runs printed `ACT/STEP KEYS: 537 handled keys, derived from this file's own
dictionary reads`, then `!! UNKNOWN ACT KEY 'list_marks' ...` for a key those two fixtures declare inside `act`.

How this entry got it wrong is the reusable part. The evidence was two greps for names: the literal phrase
`UNKNOWN ACT KEY`, which cannot match a templated emit (`"!! UNKNOWN %s KEY '%s'"` with `where` = `ACT`), and
`ACT_KEYS`, a table that never existed - the registry is `_key_registry`. Two empty greps for names read as an absence
of the check. A phrase that cannot match literally and a symbol nobody declared are not evidence that a guard is
missing; a guard has to be looked for by its call sites, not by its output.

The file has two key guards, and only one of them is a vocabulary. `KNOWN_KEYS` (`a8315e4e:192`) is a global scenario
vocabulary checked at `a8315e4e:1866-1872`, printing `!! UNKNOWN SCENARIO KEY`; its loop is `for _k in sc:`, so it
covers the scenario dict only. The act and step dicts are covered by the read-map registry above, which is the stronger
of the two because it is derived from the source rather than maintained by hand. Both share one limit:

1. NEITHER HAS A PER-KIND COLUMN. Membership is the only question either asks: the scenario guard asks whether the
   vocabulary holds the key, the act guard asks whether anything in the file reads it. A key read by one act kind is
   therefore legal for all twenty-seven and inert for the other twenty-six. `act.via` passes the act guard for exactly
   this reason - not because nothing looks, but because `native_flip_summon` reads `via` at `a8315e4e:4195` and the
   registry has no way to say "for that kind only".

Checked, so nobody has to re-derive it: `"via"` is NOT in `KNOWN_KEYS`, so at scenario level it would have been charged
as an unknown scenario key. Inside `act` it passes, for the reason above: `act.get("via", "ui")` at `a8315e4e:4195`
puts it in the read map, so the act guard accepts it for every kind. The kind-level guard is a different question again:
`a8315e4e:3416` and `:374` charge an UNKNOWN ACT KIND, which is about the handler, not about the keys inside the act.

**The consequence, said plainly.** Act-level keys are validated, but only against "something in this file reads it". A
key that one act kind reads and the cell's own kind ignores looks exactly like one that works: same green, and the only
way to tell them apart is to read the handler the cell's kind actually runs. `act.via` on a `net_spell` is that case,
and it is silent because the registry is flat, not because nothing looks.

**What is being built, and what it will settle.** The merge lane is extending the read map from "is this key read
anywhere" to "does the kind this cell declares read it" - every distinct act key against the act kinds whose handlers
read it, extracted from the source, no runs - and then auditing every cell's keys against it. That audit settles, for the whole corpus at once, which act-level declarations are live and which are
decoration: it will name each inert key, the cells that declare it, and the act kind that ignores it. This entry is the
reason the map exists, and the map is the thing that closes it.

**Rule.** A key vocabulary that is global cannot say "this act kind reads this key". The check has to be a read map -
key to the act kinds that read it - built from the same source that reads them, or the guard will keep passing keys the
cell's own act can never consume. This is the sixth instance of the rule at the top of this part: two places that must
agree about a name, and one of them was never asked.

## 17. A window that opens after the answer pass, and the one route that does reach it

The harness answers prompts two ways, and the difference decides whether a mid-resolution window can be answered at all.

**The declared-answer route runs once, after the act.** `_pump_choices` (`a8315e4e:10080`) is called once from
`_check_expect` (`:10300`), after the act has returned. It reads `answers` and `list_picks` (and `declare_picks` for its
loop), and it can only answer a window that is already open when it looks. `prompt_pick` is not in that pass at all: it
is a hook installed on the prompt surface before the act (`:3128`, `:3248`), so it answers a prompt raised during the
act and never one raised after it. Neither can answer a window the resolution opens once the act has returned.

**The drive route answers as it goes.** `_drive_auto` (`:3950`, and the same call at `:4073`, `:4206`, `:4263`) runs the
declared number of frames and answers whatever dialog opens during them, and prints what it met (`:8031`, `DRIVE %d
frames, dialog answer %d`). A window raised mid-resolution is reachable this way, and it is the only route here that can
reach one. Any count from 1 up reaches it: the ship lane ran a ladder on `leg7t_3513_equip_second_row_yours`, drive at 1,
2, 4, 10, 20, 40, 80 and 400 frames, and every one of them is GREEN with 8 asserts, while drive absent gives `EFFECT
STALLED`. So 1 is the floor, and 400 was the first number tried rather than a threshold.

**Which is why a tight count is the honest one, for every drive cell in the corpus.** A large count answers whatever
opens during those frames, including a prompt that should have blocked the effect. The cell then passes because the
driver was patient, not because the card behaved, and it cannot fail for the right reason. The count wants to be as
small as the card's own number of prompts allows: the committed count on the cell above is 4, tight against a floor of
1 with a small margin, because that card opens exactly one prompt.

**The two guards disagree about `allow_open_prompt`.** The end-of-scenario check reads it (`:2010`) and stays quiet when
the cell declares the open prompt as the thing under test. `_judge_stall` (`:10268`), which runs ten lines after the
answer pass (`:10310`) on a stall armed during resolution (`:8037-8042`), does not read it and charges `EFFECT STALLED`
anyway. That part survives every version of this finding: one key, two guards, one of them never asks.

**Evidence.** The cell-level facts are the ship lane's, and I did not reproduce them: `legfam_7def` is not in my corpus
copy (searched every branch in my clone, no hit). As written, two of its cells declare `prompt_pick` `"(yours)"` and
`"(opponent's)"` and declare `allow_open_prompt`; the label matches, `PROMPT OPTIONS OK` prints, and the cell is charged
`EFFECT STALLED` with an undeclared guard, because the prompt opened after the answer pass had run. The same lane then
measured the repair: `drive:400` printed `DRIVE 400 frames, dialog answer 1` and the cell went GREEN with 8 asserts, the
ladder above showed the count was never the constraint, and at `drive:4` both cells are GREEN with 8 and 6 asserts.
`legfam_7def` is 11 of 11 and is no longer a fixture-defect note in anyone's report. The mechanism above is mine, read
on `a8315e4e`.

**Why it looked trustworthy.** Three lines that each read as a check and none of which is a check that an answer was
delivered: the label matched, the options were printed and compared, and the fixture declared the open prompt. The
person who wrote the fixture did the reasonable thing, which was to declare the prompt.

**What it costs, stated correctly.** The cells measured nothing as they stood. That was a fixture defect with a known
repair, not a card that cannot be measured and not a defect in the card. Read the other way, as "the effect stalls", it
sends the next person into the card's code for a limit of the cell. And the repair has its own trap in the other
direction: a drive count large enough to answer anything will hide a prompt that should have stopped the effect.

**What closes it.** The drive route is measured, on the cell above and across the ladder. The other route the harness's
own message names, `answers`/`list_picks` applied at the window, is untried, and a key that is legal and unread
(`:192`, entry 16) is silent in the same way a working key is, so it is not worth guessing at.

**Rule.** An instrument with two answer routes has to say which one a cell needs, and the route that waits has to be
counted, not maximised: a drive that answers everything cannot tell a card that asked from a card that never did.

## 18. The key that wipes whatever dialog happens to be open

`clear_engine_dialog` is a per-cell opt-in key (`a8315e4e:192`). At all three of its sites (`:6526`, `:7268`, `:7972`)
the condition is the same, and it is the whole check: a dialog is open, and the dict has no `custom_yes`. Then
`duel.dialog_open = {}`. Nothing compares the dialog's type, its msg id or `response_prompt` - the three fields that
would say whether the open dialog is the engine's opening-phase message, which the comment at `:7972` says the key
exists to clear, or the card's own question, which it must not touch.

The comment at `:7271` states the assumption out loud: "A dialog carrying custom_yes is a card's own prompt and is never
cleared - only the engine's." So the key's identity test is one field, and everything not marked `custom_yes` is treated
as the engine's. I have not verified that every card prompt carries `custom_yes`, and until someone does, that is an
assumption holding up a clear that deletes whatever it finds.

**What that costs.** A cell that declares the key while the card's prompt is open has the prompt wiped. The cell then
measures the board after a question nobody answered, and nothing downstream reports it: no PROMPT LEFT OPEN, no EFFECT
STALLED, no guard, because the prompt is gone. That is a false green built into the instrument, and it is the same shape
as entry 16, one step worse: there the key was unread, here the key reads and destroys.

**And on one route it does nothing at all.** `clear_engine_dialog` is in `ATTACK_DECLARE_UNREAD` (`:199`, checked at
`:434`), so on the attack-declare path a cell that declares it is not cleared: the cell believes the engine's message is
gone and measures a board where it is still open.

**What it is not, and this matters for the fix.** This is the old per-cell key. It is not the harness-level setup clear,
which is a different mechanism and is not in `a8315e4e` at all. That clear landed on build-100 as `4eeab60f` (12,877
lines): it fires once, after `apply_scenario` and the setup idle and before any act dispatches, and it clears only
`type 1` / `msg 204` / `response_prompt true`, never a dialog carrying `custom_yes`. The ship lane reports it proven both
ways, seven cells green with `setup_clears+1` each and a cell whose prompt is open after the act staying RED with
`setup_clears+0`. I have not read `4eeab60f` (it is not in my clone), so that half of the sentence is their measurement
and not mine. The distinction is the finding: the key was the blindfold, and the conditioned harness clear is the fix.

**Evidence that the key is wrong in practice.** The sweep lane reverted its own use of `clear_engine_dialog` for exactly
this reason, and the replacement was the conditioned clear above.

**Rule, the eighth instance.** A key that states its purpose, with a check that cannot tell the thing it names from the
thing it must not touch, is not a guard. Where the decision depends on which dialog is open, the dialog's identity has
to be part of the test: read `type`, `msg` and `response_prompt`, and leave anything that does not match.

## 19. The answer that is given to a button that is not there

The cell is `ss_hand_pick_no_cancel_offered` in `cancel_pile_gates.json`. It declares `prompt_cancel: true` with
`expect_cancel_offered: false`, and it expects `p0.grave.has:335` true and `336` false. The log shows this, 584 times:

```
PROMPT opt Choose a card mode=list
PROMPT options: ["Dark Hole", "Raigeki"]
CANCEL offered=false as expected
PROMPT answered CANCEL
```

The answer rule is at `a8315e4e:3206` (Core) and `:3289` (Joey): if the cell declares `prompt_cancel`, print `PROMPT
answered CANCEL` and return the no-answer. It never tests whether a cancel was offered, although `offered_c` was computed
two lines above and printed as matching the cell's own declaration. So the cell's claim is satisfied - `offered=false as
expected` - and the answer is given to a button the window does not have. The window reopens, the pump answers again, and
the loop runs until the cell's budget ends; the expects then fail and the cell reads as a card defect.

**The cell's own name is the correct reading.** It says what should happen: 2932's text has no "You can" at the cost
pick, the one-of menu was the optional decision, so the hand list offers no declining Cancel, and closing it pays the
first spell. The right answer is to close the list with the option the cell names, not to press a Cancel that is not
there.

**The loop is why nobody noticed.** The cell does not fail at the answer, where the defect is; it fails at the expects,
after 584 repetitions, with the run's time budget spent. A reader looking at the verdict sees a card that did not pay its
cost, which is what a real card defect would look like. The instrument's own line says the opposite of what it did.

**The count.** 1 of the 157 cells measured in this sweep, and the only one of the 14 unlabelled reds where the verdict
changed rather than the label: it is an instrument defect wearing a card defect's clothes. It is the most consequential
of the three entries tonight for that reason, because the other two cost coverage and this one costs a card its name.

**Rule.** An answer rule has to test that the answer exists before giving it, and a claim that the option was absent must
never sit next to an answer that assumes it is there. A satisfied claim and a wrong answer can live in the same two
lines.

## 20. The capture layer that held nothing, and the blank check it passed

The summon lane's visual rig measured the wrong layer. The real duel screen is `replay_viewer` plus `normal_duel`, and its
per-frame `_redraw()` builds a `_board` layer that draws every card in `table.field` at `DuelGeometry.zone(p, z)`. That is
the layer a player sees between animations. The rig's SubViewport held only `duel_presentation`, so a frame with no effect
was flat clear colour and the per-zone baseline it diffed against was itself a flat frame: "the card is not drawn" and
"nothing is drawn" were indistinguishable.

The lane then mounted the field terrain the way `replay_viewer` does it - constructed, then `reset(duel, game)`, then
`refresh(duel, game, visual_tick)` every frame - and the frame numbers were identical before and after. That is the
sentence to keep, because it separates "the rig was wrong" from "the rig was wrong and the product is fine": the terrain
layer was cosmetic and nothing more, and the defect was real rather than an artifact of the fix. Harness
`game/tests/summon_shot/summon_shot.gd`, md5 `1a1841a534b6692cbbb35cf6af9854d2`, measured on sha `eb9bc8da` on build-100,
local, 70 frames per case. The measurement is the lane's; I did not run that rig.

**What it invalidates.** The lane reports that every blank verdict it produced tonight is now untested against the real
screen, and it is marking them that way. Any blank-frame verdict inherited from that lane is UNMEASURED: not red, and
not green.

**The detection, which is the part worth copying.** Hide the drawing node for one frame and compare. If that produces the
same flat image as the "empty board" baseline, the baseline contains nothing it claims to contain. It is a one-frame
check any capture-and-diff cell can run, and it does not need the card under test.

**Why a diff can never catch it.** A rig that renders nothing produces a perfectly stable baseline, so the diff is
satisfied by construction. The check has to assert on the scene, not on the pixels, which is why a per-cell "the field
node exists and drew" assertion is the right shape: untried here, and a proposal for the merge lane rather than something
I built.

**Rule, the ninth instance.** A check that compares two things must first prove that either of them contains the thing
being judged. Where a capture can produce nothing, nothing has to be a failure and never a baseline.

## 21. The probe that is green because the bug is present

`probe_ep_busy_dialog.json` on build-100 `975469a1`, harness md5 `4eeab60f`. Its cell B is a Yubel End Phase board with an
engine dialog up, and it asserts that nothing happens. It is green on the tip, and the tip is broken: with a dialog up,
the question is declined for the player and Yubel neither tributes nor is destroyed. The cell is not wrong. It measures
the current behaviour and pins it. The danger is that a reader takes green for healthy.

The lane that found it wrote the counterpart cell, which asserts the fix. That cell is red on the tip and green with the
defer patch. Together the two say which side of the change a tree is on, and the pair is the artefact worth keeping.

**The class.** A probe whose expects were written from observed output rather than from intended behaviour. It pins
whatever the tree does today, so it passes while the bug is present and fails when the bug is fixed. That is the inverse
of a false green, and it is not a defect in the cell: the defect is in reading the green.

**Guidance.** A probe that pins current broken behaviour needs a sibling that asserts the intended behaviour, or a name
that says which side it is on. Neither is optional if a green from that cell is going to be read by someone who was not
there when it was written.

**Rule, the tenth instance.** A test that records what happens is a witness, not a guard. Where both are wanted, the
record and the requirement have to be separate cells, and the record's name has to say which it is.

## 22. The cell that never asked, on a path that answers for it

The shape: an act that takes a pump path - `block_screen` or `drive`, where resolution stops and the harness answers for the
player - and a cell that declares no window entry at all. The pump answers whatever opens, so the card's question is
resolved without the cell ever naming an answer, and the cell cannot fail on that question because it never asked one.

**The count.** Measured on work-2639-product, 652 fixture files and 3,118 scenarios: 28 cells sit on a pump path. 13
declare no window entry at all, 12 declare exactly one entry (so a second window stops there and the cell is silent about
it), and 3 declare two or more. None of the 28 mentions a second window in its note, and none sets `allow_open_prompt`.

**The same count on my tree, which is a different tree.** build-100 at `a8315e4e`, 645 fixture files and 3,103 scenarios,
same predicate: 27 cells on a pump path, 11 with no window entry, 13 with exactly one, 3 with two or more. The named
overlap is real - `dark_sanctuary` cells 7 and 8, `ha_b1_joey`'s Wrath of Neos cell and `horus_batch` cell 9 are in my 11
- and the two lists differ elsewhere because the trees differ. Neither count corrects the other, and the difference is
itself the evidence that this is a class spread across the corpus rather than a handful of files.

**The reproduction, which is what makes it a class rather than a count.** `ask_defer_2532` with its answers removed is a
`block_screen` cell with no declared entry. It goes green on the plain base, with 2532 still in the grave and no monster
summoned, because the pump auto-declined. A green that means "nobody was asked".

**Why it belongs beside the rest of this document.** Every other entry is an instrument that answered a question it was
not asked, or failed to ask one it was. This one is a cell whose green is produced by the absence of a question, on a
path where the instrument is built to answer without being told what to answer. It cannot be seen in the verdict, only in
the cell.

**The pump route does exist, and not on the trees that were searched.** The act kind is `pump_optional`, declared in
`ACT_KINDS` at `duel_harness.gd:89` and implemented at `:5840`, and it drains `state["optional_prompts"]` frame by frame
the way the product does. It has 0 hits on build-100, on origin/build-100 and on record-only-harness, and 2 hits on
merge/harness-union and the recut HEAD, because it came in through the union merge: 975469a1 and work-2639-product are
pre-union and a grep of them could not have found it. On build-100 the queue itself exists (`optional_prompts` appears 9
times) but nothing pumps it by that name.

**What the drive path can and cannot tell you on build-100.** A cell can be observed without touching the harness by
copying it into a scratch fixture with `dbg_eng: true`. For `dark_sanctuary` cell 7 that prints the line the finding
needs:

```
DRIVE 400 frames, dialog answer 1
  AUTO_DLG f0 { "type": 0, "msg": 22, "subs": [], "buttons": 0, "default": -1 } -> 1
```

The dialog the drive answered was `msg 22`, the engine's own turn/phase message. The same probe on `horus_batch` cell 9
(`H3405 Exxod Fires of Rage`, `drive: 40`, `dlg_ans: 1`) answers a different engine dialog, and the same one this document
has now met three times:

```
DRIVE 40 frames, dialog answer 1
  AUTO_DLG f0 { "type": 1, "msg": 204, "subs": [{ "prefix_break": true }], "buttons": 2, "default": -1, "response_prompt": true } -> 1
```

Both cells are GREEN, with 2 and 3 asserts. So the answer a cell declares is spent on the engine's own message, the card is
never asked, and the cell still reports a verdict about the card. `msg 204` here, in `leg7`'s 3513 cells and in `2660`
Exodia is the same dialog, which is why the conditioned setup clear in the harness-level fix is worth having and why the
per-cell key in entry 18 was the wrong tool for it. So that cell's `dlg_ans: 1` was spent on
the engine's message and the card was never asked anything: the entry looks like an answer and the answer went somewhere
else. On build-100 the drive prints only that it answered, not what a later window asked, which is why the dynamic
second-window count needs the union tree's `queued_before`/`queued_after` counters and cannot be had from here.

**What closes it, and it needs no new route.** Declaring the entry in each of those cells turns it from auto-answered into
measured, and that can start now rather than waiting on a harness change. If a cell goes red once it declares an answer,
that is a product defect surfacing: it belongs to whoever owns the product with the cell id attached, and not to the
fixture, and not to a quiet edit that restores the green.

**Rule, the eleventh instance.** Where the instrument can answer on the cell's behalf, the cell's silence is not a pass.
A cell that cannot fail on the question it exists to ask is measuring the instrument's default.

## 23. The anchor that matched the wrong occurrence, twice, and only once out loud

Two patch tools tonight inserted into the wrong place, both because the anchor string also occurred somewhere it should
not have.

1. Inserting an id into `const IDS: Array[int] = [` anchored on the closing bracket, searched from the start of the line.
It matched the `]` of the type annotation `[int]` and put the id inside the declaration. The class failed to parse and
every dependent script cascaded with "Could not resolve class".
2. Inserting a row into `extra_cards.json` anchored on `  },\n` after a row's start. That matched the close of the row's
nested `names` object, and the row landed inside another row.

The fix is not a longer string on its own: anchor on a longer unique string, assert the replacement happened exactly once,
and then assert the shape the file must have afterwards - the IDS tail ends with the id and then a closing bracket, the
rows array ends with the new row and then `]`.

**The half worth keeping.** The GDScript one failed loudly because it was GDScript: a parse error stops everything that
loads it. The JSON one compiled nothing, so a row that no card ever reads would have shipped. Same defect, and only one of
them told anybody. A patch tool that edits a data file has no compiler behind it, so the shape assertion is the compiler.

**Rule, the twelfth instance.** Where a tool edits text by anchor, the anchor has to be unique, the replacement has to be
counted, and the result has to be checked against the shape the file must have. An edit that cannot say how many times it
matched is not an edit, it is a hope.

## 24. Three ways to answer a custom dialog, and only one of them measures it

A custom dialog - a card's own question, or an engine dialog the effect raised - has one live answer key: `answers: [N]`,
the index of the button to press. Two neighbouring keys look like they do the same thing.

- `prompt_pick` is for list windows: it matches a printed option label. Used against a custom dialog it resolves the
effect, but it puts the cell in the SYNTHETIC QUESTION set (`a8315e4e:2289` names `prompt_pick`, `prompt_picks`,
`pile_picks` and `net_picks` as the keys whose answers came from the fixture), so the cell is flagged as one that proves
what the client does with an answer rather than what the card asks.
- `confirm_answers` answers the dialog with 0. On a custom dialog that leaves the effect unresolved: the cell has a
dialog answer and no resolution, which reads exactly like a card that did nothing. (That half is the investigating lane's
measurement, not mine.)
- `answers: [N]` is the one that presses a button and lets the effect resolve.

**What that costs.** A cell that answers a custom dialog with either of the other two is falsely flagged or falsely
green, and in both cases the fault is the key, not the card. It sits beside entry 17's headless green for the same
reason: the cell's verdict depends on a mechanism the cell never named.

**Rule, the thirteenth instance.** Where a window has one live answer route, the other keys that look like answers must
either refuse loudly or be documented as something else. A key that silently means "fixture supplied this" is not an
answer, and a key that answers a different window than the one that opened is not an answer either.

## 25. The activation gate and the target handler that disagree about what may be hit

The Elemental HERO Neos fusions decide the same question in two places: a can-activate gate
(`duel/core/custom_effects_monsters_2.gd:636-646`) and the target predicate inside each effect's handler
(`:876-900`). Read as one block, two of the five disagree, and they disagree in opposite directions.

**3223 Dark Neos, the gate is looser than the card.** `:641` returns
`can_opt(...) and not _faceup_effect_monsters(duel).is_empty()`. That helper (`:3699-3706`) loops `for pl in 2` - both
players - so it returns every face-up Effect Monster on either side. The card itself is a face-up Effect Monster, so it
satisfies its own activation condition. The card's text targets 1 face-up monster your opponent controls, and the handler's
predicate at `:878` never tests `pl == opp` either, so the picker can offer the activator's own monsters. Measured on the
cell `3223 Dark Neos RIDER CONTROL: with no Effect Monster to target the activation must be refused (a Normal Monster 2555
across the table)` in `hero19_riders.json`: `!! expected can_activate == false`, then `resolved: true`, and the board after
it is unchanged with 3223 still face-up. The harness asked the engine's own gate; this is not an instrument reading.

**3224 Grand Neos, the gate is stricter than the card.** `:643` requires
`not _faceup_monsters_of(duel, opp).is_empty()` - a face-up monster on the opponent's side - while its own handler
predicate at `:890` accepts any monster the opponent controls (`pl == opp and zz < 5 and zone_idx != 0`, no face-up test)
and the card returns 1 monster the opponent controls, face-down included. A board whose only monster is face-down refuses
an activation the card allows and the handler was already written to handle. Labelled a candidate, not a defect, until the
card text is confirmed.

**The three that agree.** 3210 Glow Neos (`:638`) and 3225 Chaos Neos (`:645`) match their handlers. 3222 Aqua Neos
(`:639`) additionally requires the opponent's hand to be non-empty; whether a cost-only activation is legal against an
empty hand is a ruling I did not settle, so it is not labelled either way.

**Why it reads as trustworthy.** Each site is correct-looking on its own, and one sibling card doing it the right way
(3224's `pl == opp`) makes the other look like a house convention rather than an omission. Nobody reading the gate can see
the predicate, and nobody reading the predicate can see that a gate already decided.

**Rule.** Where two places must agree about a legal-target rule, make one the source of the other: one target spec per
card, with the gate derived from it rather than written beside it. A gate written beside a predicate drifts, and the drift
is invisible until a board exists that only one of the two rejects. This is the catalogue's rule applied to card logic
instead of to an instrument, which is why it is recorded here: the same failure does not care which side of the test it
lives on.

**Provenance.** Harness `a8315e4e`, tree `origin/build-100` at `6053f299`. The card ids the claim runs through, 3223 and
2555, are both in the loaded pack (1924-3696), so the claim does not rest on unnamed cards.

## 26. The act that imitates a battle destroy and never runs the hook the battle runs

The harness has an act key `battle_destroy`. It is handled at `tests/duel_harness/duel_harness.gd:6388` and its body
calls `eng._m_battle_destroy(...)` at `:6398`. That call never reaches `CustomCardEffects.on_destroyed`. The real battle
path does: `duel/core/duel_port_m.gd:1446` and `:1450` call `CustomCardEffects.on_destroyed(self, p, atk_raw, true,
false)` - `by_battle = true` - for the attacker and the defender respectively.

**Measured** (the pile-pick lane, 2026-12-08; I did not re-measure it). Clean board, the act alone: 3038 stayed on the
field, the graveyard stayed empty, no hook fired, and the two arms of the comparison were identical - a card with a
destroyed-by-battle effect produced exactly the board of a card with none. A cell cannot tell those two apart, which is
the definition of a green from an absence.

**What that costs.** Every cell that has claimed a destroyed-by-battle effect through this act has been measuring an act
that does not run the product hook at all. The shipped `audit_battle_destroy.json` cells assert only the ATK change, so
they are honest about what they assert - but the act cannot support a destroyed-by-battle claim, and a future cell that
tried would read whatever the board happened to hold.

**The removal half is missing too.** `_m_battle_destroy` does not take the defender off the field either: 1255 is still
on the field at `BD after` in the shipped cells, and 3038 stayed in its zone through the bounce. So the removal half of
any battle-destroy claim is unmeasured until something drives a real battle.

**What the lane did instead, and why it is the right shape.** It added a separate act key, `destroyed_hook`, which calls
the same product hook with `by_battle = true` and prints a line saying the harness called it, not the battle path. With
it, 3038's block runs and bounces, and the control that flips one fact - destroying the 37 monster instead - moves
nothing. That is a real measurement with a stated route. The recommendation is that shape, not a silent repair of
`battle_destroy`: an act that announces itself can be reviewed, while a silent fix makes the provenance of every cell
that already used the act unknowable, and there is no way to tell afterwards which cells were measured before it.

**Rule.** An act key that imitates an engine path must run the same hook the engine runs, or say in its own output that
it does not. "Close enough to the real path" is the failure mode this whole document is about: the act looked like a
battle destroy, printed like one, and skipped the one call the product cares about.

**Provenance.** Measured by the pile-pick lane on 2026-12-08; harness `a8315e4e`, tree `origin/build-100` at `6053f299`.
The four line numbers above were read on that tree. Card 3038 is inside the loaded pack (1924-3696) so the effect arm
resolves; card 1255 is below 1924 and the pack cannot name it, so the "still on the field at BD after" half rests on an
unnamed id and should be re-read on a named board before it is quoted as a removal finding.

## 27. The battle drive that never enters the engine's battle block

Entry 26 is one act key that imitates a battle destroy and skips `on_destroyed`. This is a second route with the same
consequence: the `ai_battle` act kind, which drives a whole battle, never enters the engine's battle-resolution block at
`duel/core/duel_port_m.gd:1440-1455` - the block that calls
`CustomCardEffects.on_destroyed(self, p, atk_raw, true, false)` at `:1446` and `:1450`.

**How it was measured.** A scratch copy of the harness with a per-frame tracker on two state keys, on the cell
`NATIVE 500 Man-Eater Bug attacked while fd: flip effect destroys attacker 37`. `pending_flip` is written at
`duel_port_m.gd:1596` and `battle_rec` at `:1452`; both live inside the block above. Over the whole run, at every frame,
neither key was ever non-null. The battle still "happened" as far as the log is concerned - the destroyed monster left the
field, reached no pile, the attacker survived, `last_destroyed=500/0/true` was printed - but none of it came from that
block.

**The hypothesis this refutes, which is the useful part.** My first reading of the same cell was that a trigger window
opens after the answer pass and is never pumped (the class of entry 17). The probe kills it: `pending_flip` was never
queued, so there was nothing to pump. The second reading was a frame budget; `frames: 400` against the declared 120 gives
the identical state, `idle_calls=403 idle_frames=90000`, same phase, same board. What is left is the route itself.

**Consequence, in the same words as entry 26.** Any cell that claims a destroyed-by-battle effect through either route is
UNMEASURED: not green, not red, and not a card defect. A route that never enters the engine is not evidence about a card
in either direction, and a count that treats those cells as failures is as wrong as one that treats them as passes.

**Size, measured over the corpus (2026-12-08).** 113 cells of 3103 use one of the two routes: 3 `battle_destroy`, 110
`ai_battle`. 44 of those 113 carry an expect that claims a destroyed-by-battle fact (a graveyard key, or a field zone
expected empty). On the 555 cells measured so far, 31 greens sit on one of these routes and 12 of them make such a claim -
so a dozen greens in the running coverage number are not evidence. The 44 and the 12 are a proxy and they OVER-COUNT: a
field zone expected empty can also be a setup expectation rather than a destruction. Treat both as upper bounds until each
cell is read, and say "upper bound" wherever they are quoted.

**What this does not touch.** The routes invalidate destruction claims only. A green on `ai_battle` that asserts an ATK
change, an LP change or a card's liveness was never in question, is untouched by this entry, and stays green. A class
relabel that swept up those cells would throw away measurements that were never suspect, which is its own kind of wrong
count.

**Rule.** A driver that stands in for an engine path has to prove it entered that path, not just that the board changed.
The cheapest proof is a key the engine writes inside the path and the driver's own log prints: if the key never appears,
the path never ran, and the cell measured the driver.

**Provenance.** My probe, harness `a8315e4e`, tree `origin/build-100` at `6053f299`; the four engine line numbers were read
on that tree. The specific cell rests on ids 500 and 37, both below 1924 and unnamed in the pack, so the cell on its own is
not evidence about Man-Eater Bug - but the finding is about the ROUTE, which does not depend on which card was on the
board.

## 28. One guard sentence, three different faults, and only one of them is the cell's to fix

The harness books five different situations as the same `!! PUMP GAP` line, and charges each one a failure event:
`expect_cancel_offered declared but no list picker window opened` (`duel_harness.gd:10513` and `:10515`),
`dialog #N opened with no declared answer; answered 0 by default` (`:10153`), `list window #N opened with no declared
list_picks entry; row 0 was picked by default` (`:10160`), and `N of M declared answers were never used` (`:10226`).
Thirty-five corpus cells carry one. They are not one shape.

**Shape 1: the route cannot reach the effect at all.** Four cells (2544, 2588, 2660, 3139) declare
`expect_cancel_offered` and drive the effect through `activate` in Main Phase 1. A scratch copy of the harness with
prints at the answer pass (`_pump_choices`, `:10089`) and at every answer (`_answer`, `:8095`) showed the pass running
with `list_open` empty, no dialog, and no answer given - nothing was ever offered. The card side explains it: 2544's
pick lives inside `duel/core/custom_effects_monsters_1.gd:2704 static func on_end_phase`, at `:2772-2774`, guarded to
the turn it was summoned; 2588 is a damage trigger (`duel/core/custom_duel_ops.gd:388-406`, "al recibir dano"); 2660 is
in `CHAIN_RESPONSE_IDS` (`custom_duel_ops.gd:59`). None of them runs in Main Phase 1. 3139 is in the same family and is
not yet pinned to a phase, so treat that one line as unproven.

**Where the phase byte sits, because it decides what a declaration can rescue.** The byte is written at scenario
setup, before any act: `duel_harness.gd:2804-2805` reads `sc.get("phase", 2)` and calls `_set_phase`, which writes bits
1-3 of `0xa133f2` (`:8576-8578`) - exactly what `CustomDuelOps.phase()` reads back (`custom_duel_ops.gd:307-310`). The
offer is evaluated much later, inside the activate handler at `:7976`. So a Main-Phase-1 gate that reads the byte is
satisfied by default, and no phase-gated `activate` cell is refused for a phase reason. What fails for shape 1 is the
phase ENTRY, which the harness itself warns about at `:2807`: writing the byte is not entering a phase. A phase
declaration therefore rescues a gate that reads the byte and cannot rescue an end-phase effect.

**Shape 2: a default answer that declines.** Four cells (AD5, AD7, rev_faceup, 3078 C2 native) opened a real custom
prompt and the harness answered it with 0, the default, because the cell declared no answer: `PGANSWER v=0 dlg={ "type":
1, "msg": -1, "literal": "Choose a card\nRed-Eyes B. Dragon", ..., "custom_yes": <lambda> }`. On a two-button custom
prompt, 0 runs the `no` callback. This is worse than a default that picks, because the cell then looks like it tested
something and refuted it. The engine was never asked the question.

**Shape 3: a declaration for a question the engine is right not to ask.** Four cells (3210 Glow Neos, 3228 Marine Neos,
Alternative Black Dragon, Inferno Fire Blast) declare an answer, no window appears, and the cell's own claim holds -
the effect auto-picks a single candidate. The declaration is the defect.

**What a declaration fixes.** Shape 2: yes, declare the answer the cell means. Shape 3: yes, by removing the
declaration. The `list window opened, row 0 taken by default` and `dialog opened, answered 0` cases: yes, declare the
row or the button. Shape 1: **no.** There is no declaration that opens a window the effect cannot reach, and a reader
who tries will spend an hour writing a pick for a window that will never open. Those cells need re-pointing to the route
their effect actually runs on, which is a fixture change.

The general rule this belongs to: a guard that reports "the declared choice was not exercised" cannot tell a cell on
the wrong route from a cell whose answer was declined for it from a cell that declared a question nobody asks. One
failure event for all three is what made thirty-five cells look like one shape.

## 29. The dead key, and the guard that stopped it becoming a lie

The headline is the instrument catching itself. `_pump_live` charges a guard when a custom prompt opens with no
declared answer (`duel_harness.gd:11148`, "custom prompt '%s' opened with no declared answer; answered 0 by default"),
so on that route a declaration that cannot be read can only be inert - it cannot pass silently as a green. That is what
this entry found when it went looking for accidental greens and found none.

**The dead key.** `act.dlg_ans` is a legal scenario key, in `KNOWN_KEYS` at `:192`, and three routes honour it: the
`ai_battle` family through `_dlg_answer_for` (`:3681`, and the `_drive_auto` call sites `:3950`, `:4073`, `:4206`,
`:4263`), `auto_turn` at `:7056`, and `engine_standby` at `:4780`. A fourth does not. `_pump_live` (`:11079`) reads its
answers from the step dict and then the scenario - `:11101 var ans: Array = stp.get("answers", sc.get("answers", []))` -
and never looks at `act.dlg_ans`. It is called from `:7781` for an `st_native` step and from `:8014` for the `activate`
route.

**How it was measured.** The cell `3078 C2 native: the opponent's Dark Hole destroys Desrook with Pandemonium up` was
RED with a `!! PUMP GAP` reading "custom prompt 'Activate the effect of Pandemonium?' opened with no declared answer;
answered 0 by default". The cell declares `act.dlg_ans: 1`. Two runs on the shipped harness, scratch copies only:
adding `answers: [1]` inside `act` changed nothing (the `st_native` step path reads the step, not the act); moving the
same declaration to the scenario level made the cell GREEN with `LIVE_CHOICE dialog 1` and its expect
`p0.hand.has:3058 == true` satisfied. The card asks, the engine offers, the effect runs, the picker opens and Vilepawn
comes to the hand. The red was a declaration in a place the pump does not read, and the guard's sentence was false
about the fixture: the cell had declared an answer.

**How far it reaches.** Every corpus scenario that declares `act.dlg_ans` and declares no `answers` or `list_picks` on
the step or at the scenario level: 123 cells, of which 43 are GREEN, 18 RED and 62 unmeasured. Of the 43 greens, 36
have their declaration honoured (ai_battle 31, auto_turn 4, engine_standby 1) and 7 are on a route where the key is
dead but no prompt opens, so the declaration is inert rather than misleading (native_destroy 4, st_native 1, and the
two `dark_sanctuary` cells that fall through to `activate`). **No green in the measured set is accidental.** The damage
is two wrong reds, the 3078 pair; the 16 `ai_battle` reds in the set are unaffected because their route reads the key.

**The rule.** A key that `KNOWN_KEYS` accepts, that one pump honours and another pump ignores, is worse than a key that
does not exist: the fixture looks correct to every check except the one that matters. Where two places must agree about
a name, make one of them the source of the other - here, either `_pump_live` falls back to `act.dlg_ans`, or the key is
refused at pre-flight for the routes that ignore it.

**And the line worth keeping.** Three guards in this document have now saved a number rather than hidden one: the
headless guard that charges a choice made on a display that cannot show it, the `:11148` guard that charges an answer
the harness gave on the cell's behalf, and the PUMP GAP family in entry 28. A guard that charges a failure for
something that did not happen is worth more than one that stays quiet.

## 30. The bounce that was not a bug: 2620 is a Fusion Monster, and the cell that called it Blue-Eyes

The cell `3224 Grand Neos RIDER: target the opponent's Blue-Eyes 2620 and return it to the hand (their hand goes 5 -> 6,
the field zone empties)` reads RED. A clean probe on a scratch copy showed the handler reaching the target picker, the
pick completing, `bounce_zone` called on the right player and zone, and the card leaving the field - and landing in the
fusion pile while the engine's event list said `field_to_hand`. That looks like a defect. It is not.

**What the card is.** Card 2620 is `Neo Blue-Eyes Ultimate Dragon`, prop `0x381b857c`, class `(prop >> 0x12) & 3` = **2**,
type 1: a Fusion Monster. The cell calls it "Blue-Eyes", and the id for the plain Blue-Eyes is not this one. Card 3220,
`Elemental HERO Shining Neos Wingman`, is also class 2. The engine's return-to-hand handler `f548280`
(`duel_port_c.gd:1073-1101`) sends class-2 cards to `DuelMem.LOC_FUSION`, and the state move `f5437c0`
(`duel_port_b.gd:600-610`) makes the same split through `f542280` (`duel_port_b.gd:339-344`), which is the fusion-class
test over `f541950` (`duel_prims.gd:79-92`). A Fusion Monster that would be returned to the hand goes to the Extra Deck
instead; that is the rule, and the engine implements it. The presentation animating a return-to-hand while the state
puts the card where a Fusion belongs is not a contradiction.

**Measured, on the shipped tree with no patch:** 2620 bounced -> `fusion=[2620]`, hand unchanged. 3220 -> `fusion=[3220]`,
hand unchanged. Card 7 (a Normal monster) -> in the hand, board correct. Two greens in the corpus agree for the same
reason: `bounceprobe.json` returns a Field Spell (3078 Pandemonium, class 1) to the hand, and D.D. Warrior Lady (2541,
class 1) reaches the hand in `leg7_green_a.json`. Every green and every red in the 55-cell field-to-hand set is
consistent with the class rule, which is the best available evidence that there is no defect in this family.

**The trap, and the rule for it.** Read the card's identity - name, type, class - before reading the destination. Two of
us lost an hour tonight to a card that a cell calls Blue-Eyes and the pack calls Neo Blue-Eyes Ultimate Dragon. This is
the third card-spec error of the night and the second one that was mine to catch: I read the destination before I read
the card, and I told the main agent the engine was announcing one pile and writing another.

**The fix, and why.** Keep the board and change the claim: expect the card in the Extra Deck and the hand unchanged. The
cell's point is what the effect does to the opponent's board, not specifically a hand return, and its five siblings
(3210, 3222, 3223, 3225, 3228) all use 2620 as the opponent's monster - re-pointing this one at a main-deck monster
would make the family inconsistent and would drop the only cell that asserts the Fusion rule on a bounce. The cell's
name changes with the claim, since "their hand goes 5 -> 6" stops being true.

## 31. An expect that depends on an unseeded random outcome

`3225 Chaos Neos RIDER: the coin-toss ignition is offered at all (3 tosses, outcome random, so the expect is that it
stays on the field)` reads RED with `p0.field.0 == 3225 -> 0`. The card left the field, which looks like a card that
removes itself for no reason.

It does remove itself, and its text says so: "Once per turn, during your Main Phase 1: You can toss a coin 3 times.
3 Heads: Destroy all monsters your opponent controls. 2 Heads: For the rest of this turn, the effects of all face-up
monsters your opponent controls are negated. **1 Head: Return all monsters you control to the hand.**" The engine
implements all three branches at `duel/core/custom_effects_monsters_2.gd:893-909`, and the 1-head branch bounces its own
monsters, itself included. On a random toss the cell's expect is a one-in-eight gamble, and it lost.

**The rule.** An expect must not depend on an unseeded random outcome. The fix is not to pin the seed until the claim
passes: this cell says what it is testing in its own name - whether the ignition is OFFERED - so it should assert the
offer, and the board after a random resolution should not be part of the claim. Pinning `rng_seed` would also walk into
the reseed trap below.

## 32. The pick line that prints before anything is picked (corpus lane)

`ST_PICK` is issued at ARM time, before the click reaches the engine and before any validation of where it points. The
whole site is four lines (`duel_harness.gd:11176-11183`): it reads `picks[]` from a `st_native` step, builds
`spk = {"p": p, "loc": loc, "i": i, "card": eng.f5419b0(p, loc, i)}`, sets the button word, and prints
`ST_PICK f<frame> p=<p> loc=<loc> i=<i>`. There is no readback of the slot, no line when the window it aimed at closes,
and no check that `loc` names a slot at all.

Measured by the HERO lane on 3220: a pick at `loc=4` printed a clean `ST_PICK f40 p=0 loc=4 i=0` and selected nothing -
4 is not a pile location (the engine's are 0 field monster, 5 field monster zone, 10 field spell, 11 hand, 12 fusion,
13 deck, 14 grave, 15 banish). Re-run with `loc=11` and `loc=0`, the fusion completed first try.

**The answer to "can the log tell a real pick from a dead one": no.** The line has the same shape either way, it is
printed before the engine is given the click, and the one field that could carry evidence - `card` - is not a card id:
`f5419b0` returns the slot ADDRESS, and the `DESIGNATE` path already paid for exactly this (`duel_harness.gd:11148-11152`
replaced an `raw_id()`-of-address print with `entry=0x%08x idx=%d id=%d flags=0x%02x` because "every designate cell in the
tree printed raw_id=65535 whether the slot held a card or not"). The `ST_PICK` print never got that fix and does not print
the entry, the index or the id.

**What a cell should assert instead.** The consequence, at a location only a successful selection writes: the fused or
summoned id in a zone, the material in the Graveyard, the card out of the hand. Never the pick line. A cell whose claim
would hold with the pick removed is measuring the boost, the attack or the activation, not the pick.

**Exposure in our tree.** Read statically at `/tmp/rbcred` @`8a7d775e`, harness `1e1a38d4` @18,438 lines, committed
fixtures only (1,316 files, 5,116 cells, `lane_local_*` excluded):

- **143 cells declare `st_native` step picks; 294 pick entries.**
- Locations used: **`loc=11` 246, `loc=0` 48. Zero at an invalid location** - the 3220 instance is the HERO lane's own
  board, not a cell in this tree.
- **0 cells have an empty claim**, so no cell in this tree rests on `ST_PICK` alone.
- **2 picks never fire at all**: `heat3615.json` cells 0 and 2 declare `{"p": 0, "loc": 0, "z": 0, "at": 20}`. The loop
  reads `spick["f"]`, so a pick carrying `at` instead of `f` is never armed and no `ST_PICK` line is printed. Those two
  cells still assert a full board (ATK 1500, LP 7700, defender destroyed) and would pass with the pick removed - the
  declaration is decoration, not evidence.

**Landed, and what it found next.** The fix is in the tree at `a6e9a8240b5d677234b4fa59a2affd61` @18,477: the readback
prints (`ST_PICK f40 p=0 loc=11 i=0 entry=0x00000492 idx=1170 id=2555 flags=0x00` on `hero3213_route.json` - the slot
really held Avian), `ST_PICK CLOSED` prints only when a window was open on the arm frame, and a pick whose `loc` names no
slot or which carries no `f` raises `st-pick-loc-has-no-slot` / `st-pick-without-frame-key`. The guard is on the
parent's ruling: a cell that goes green while one of its steps is dead must not read as coverage.

Then `heat3615` cells 0 and 2 were repaired, and the repair found a **second** way a pick dies. Changing `at` to `f` on
the `hand_activate` step armed it (`ST_PICK f20 ... id=2555 flags=0x02`) and the step then raised an undeclared
`st-native-attack` guard: a field hover at frame 20 during a hand activation is not what that step wanted. Moving the
same pick to the `attack` step made it print **nothing at all** - the `attack` op drives its own frame loop and never
reaches the shared pick loop, so a pick with a correct `f` on that op is dead too. Both picks were therefore **deleted**
(the cells' notes never claimed a pick, and their claims are board reads: ATK 1500, LP 7700, defender destroyed). Final
run: GREEN / REFUSED (R-AA, the pre-existing control refusal) / GREEN, asserted 7/5/4, zero `ST_PICK` lines, zero
guards - the same verdicts as before the repair. **The general shape: a declared pick proves nothing unless the step's
own op reaches the pick loop, and no guard covers that case yet.**

### The 659 is not one class (corpus lane, 2026-12-11)

A static count of the corpus (1,316 files, 5,116 cells, harness `a6e9a82` @18,477) says **659 cells write the phase by
hand against 11 that use the engine's own `enter_phase`**. That number is a count of **declaration shapes, not
verdicts**, and it is not one class:

- **The `p16_steps` `phase` step op does not write the byte.** `typ == "phase"` calls
  `CustomCardEffects.on_phase_tick(eng, sp, step["phase"])` directly with the phase number (`:9400`), so the effect is at
  least CALLED; the phase is never entered.
- **The act-level `phase` key is the one that only moves a field**, through `_set_phase` (`:12558`). A cell using it
  asserts that an effect fires on a phase VALUE, not that the engine's phase machinery reached it.

**Measured on the convertible half.** `enter_phase` exists only as a `p16_steps` step op (`:9491`, branch at `:9158`), so
`st_native` and `ai_battle` cells cannot be converted without changing their act kind - that would compare drivers, not
phases. The convertible population is the **43** `p16_steps` cells carrying the `phase` op. Six were run both ways
(`lane_local_phase_sample_byte.json` / `..._enter.json`): 6 of 6 identical - REFUSED/REFUSED, RED/RED, REFUSED/REFUSED,
RED/RED, GREEN/GREEN, GREEN/GREEN, asserted 3/3, 2/2, 3/3, 2/2, 2/2, 4/4, `R-DU:2` in both arms, and every `enter_phase`
call printed `DONE from=2 want=1 phase=1 calls=1`. For those six the byte path was harmless: the effect fires when the
engine enters the phase too.

**What is still untested is the larger half**: the **365 `st_native`** cells that write the byte through the act-level
key. Whether their effects are wired to the field or to the phase machinery is unknown, and answering it needs an
`enter_phase` step op inside `st_native`, not a fixture edit.

**The fix, smallest first.** Print the slot readback at click time (`entry=0x%08x idx=%d id=%d flags=0x%02x`, the
`DESIGNATE` shape) so a dead pick and a real one differ in the log; print `ST_PICK CLOSED` when the window closes after
the click; and raise a guard when `loc` is not one of the eight engine locations or the pick carries neither `f` nor `at`.
None of the three changes a verdict; all three make the line honest.

## 34. The probe that does not reproduce the boot path

**What happened.** A probe opened the real duel scene, asked the pick question a FLIP effect asks, and
photographed the window. The button read "Auto-select" and the title "Choose the target", both in English,
over a board whose card names were Arabic. It went up as "a shipping English control on an Arabic build".
Neither string was the game's.

**The evidence.** `scenes/duel/card_name_picker.gd:128` is
`cancel.text = lang_text("اختيار تلقائي", "Elección automática", "Auto-select")`, and that `lang_text`
(`:22-27`) returns Arabic when `Assets.lang == "a"`. The probe printed `Assets.lang=e`. The title was the
probe's own literal, passed by hand: `ask_pick(duel, 0, "Choose the target", ...)`. The real path is
generic and translated - `choose_zone_then` defaults to
`lang_text("اختر الهدف", "Elige el objetivo", "Choose the target")` - and of the 196 `choose_zone_then`
call sites, the 39 that pass a title pass `CustomDuelOps.lang_text(...)` as well.

**Why it looked trustworthy.** A screenshot is the most convincing artefact this project produces, and it
was a real frame of the real client. What it was not was a frame of the profile a player boots into:
`Assets.lang` defaults to `"e"` and the boot path sets it from the profile, so a probe that skips the boot
path photographs a build nobody plays. This is the same rule as section 21's cells and it reaches further,
because a picture does not look like an assertion.

**Rule.** A probe reproduces what the boot path sets before it photographs a screen: language, window
size, profile, and the data pack. If it cannot, it says which of those it did not set, in the report, next
to the picture.

## 35. The screenshot is not a coordinate system

**What happened.** Two taps aimed from the screenshot's own pixels missed the drawn YES button of a dialog
by 25 px, and the run read "the press does not land" - a false negative on exactly the question the run
existed to answer.

**The evidence.** `tests/ui_driver/ui_walk.gd:_to_window` maps an 800x560 canvas to a 1000x700 window
non-uniformly: `CLICK canvas=(455.0, 300.0) window=(568.75, 350.0)` missed; `canvas=(455.0, 321.0)
window=(568.75, 374.5)` landed and the ATK went 0 -> 8000. The x scale is 1.25 and the y scale 1.1667, so
a coordinate read off the image is 25 px low in y and looks right.

**Why it looked trustworthy.** The image and the step file both talk about "the screen", and the first
miss is silent: the click is delivered, nothing happens, and the natural reading is that the control does
not respond.

**Rule.** Aim a tap in the space the step file declares, computed from the transform, never from pixels
read off a picture. When a press "does not land", the transform is the first thing to check and the
control is the last.

## 36. The helper that scaled a point already in render space

**What happened.** `ui_driver.press_zone(s, 0, 0)` reported the right card and clicked somewhere
else. It hit-tested `DuelGeometry.zone(0, 0)`, got the card, printed its id - and then aimed the
press 92 px right and 58 px below it. Every lane that drives the client by a zone or a coordinate
inherits the same miss, and the miss reads as "the menu does not open".

**The evidence.** On a 1000x700 window the card's own hit rect is `P(333,327) S(72,50)`, centre
`(369,352)`, and `DuelGeometry.zone(0,0)` returns exactly `(369,352)` - the same space the renderer
draws in. `_to_window` multiplied it by the canvas scale and produced `(461.25, 410.6667)`;
`461.25/369 = 1.25` and `410.67/352 = 1.1667`. The point was scaled twice, by the transform that
belongs to a step file's canvas coordinates.

**Why it looked trustworthy.** The function's own hit test used the untransformed point, so the log
line named the right card next to a click that landed on empty board. A reader sees `id=540` and a
rect and believes the press went there.

**Rule.** A point that is already in the space the renderer draws in passes through untouched; only
a point a step file writes in canvas coordinates is converted. The two are different functions with
different names (`_render_to_window` and `_to_window` in `ui_driver.gd`), because the fault was that
one function was doing both. Fixed 2026-12-11: `press_zone` and `hover_zone` now aim at `(369,352)`
and land on the card. The card menu still does not open from a press there, so this was one fault
and not the whole story - which is the point of recording it rather than closing the question.

## 37. Two ways a run tells you nothing: a load failure that looks like a spin, and an act that never commits the damage

### An import check is not a parse check

A harness script that read a variable declared 479 lines BELOW the handler did not parse at all. `--headless --import`
reported no error, because it ran against the cached copy, and the run that followed printed nothing. A run that prints
nothing is a LOAD FAILURE before it is anything else: not a spin, not a hang, not a silent pass. The hour spent
diagnosing a "stall" was spent on a script that never loaded.

### damage_calc runs the calculation hook and does not commit battle damage

Measured 2026-12-11 on the 2720/2737 pair: a real `damage_calc` act with a 3000 ATK attacker and a 300 DEF defender left
the defender's controller at 8000 LP, so neither the gain the card should have produced nor the battle damage landed. The
same act on the 2737 arm read 7500, which was the 500 LP the defending Fiend's own upkeep took, and no battle damage at
all. A cell that uses `damage_calc` and asserts an LP value is therefore asserting something the act never produces, and
one that asserts only ATK is asserting the hook ran, which is all that act proves. To measure damage, drive a real
attack: arm the card, two `next_turn` steps so it is the opponent's turn, then the attack step.

## 33. The two state machines nobody had mapped, and the byte that was read from the wrong machine

ONLINE CHAIN RESPONSE, AS TWO MACHINES, NOT ONE. This map cost an hour of code reading and it is written here so the next
lane starts from it instead of rebuilding it. Every `file:line` is on `bd96374`.

**The asker** runs `f53bd50` (`duel_port_f.gd:2182`, "decisión de respuesta humana/CPU en una cadena"):
- state 0 -> 1 unconditionally at entry (`:2183-2189`);
- state 1, and this is the online fork: `if p != 0 and not hot_seat: m.set_u8(0xa16090, 100 if (m.u8(0xa16181) & 1) != 0 else 200)` (`:2193-2195`). Local players take the Si/No dialog at `:2197-2200` instead, which is why a hot-seat board never exercises this path;
- state 100 issues the ask `f53ea40(0xf054, effect, 20)` (`:2269`), sets state 101 (`:2270`), and CLEARS bit 0x10000 of `0xa15a44` (`:2271-2272`);
- state 101 is one line: `return (m.u32(0xa15a44) >> 16) & 1` (`:2274-2275`) - it waits for 0x10000 to come back.

**The answerer** never touches `0xa16090`. Its window state is `m.u16(0xa16092) >> 9`, read by `f56a460`
(`duel_port_l.gd:1844`, "respuesta local a la ventana de cadena del rival remoto") at `:1846`, and advanced by
`_l_remote_advance()` (`:1817-1819`). It replies with `0xf056` (response) or `0xf053` (effect) at `:1930`, or `0xf055`
to decline at `:1851` and `:1867`.

**The gate that lets the window open** is `duel_port_n.gd:363`, inside `f5788f0`:
`elif (flags & 0x8000) and not (flags & 0x400): if f56a460(): m.set_u32(0xa15a44, flags & 0xffff7fff)`, where
`flags = m.u32(0xa15a44)`. Bit 0x8000 is raised by the 0xf054 handler itself (`duel_port_f.gd:2073`).

**The four kind numbers.** `0xf054` is the ASK and raises only 0x8000 (`:2066-2073`). `0x10000` - the bit the asker waits
on - is raised by the ANSWER kinds: `0xf052`/`0xf055` (`:2057`) and `0xf053`/`0xf056` (`:2061`). So the pairing is coherent:
asker at 101 is legitimately waiting on its peer, and a stuck asker means the answer never arrived.

### The false green: the same byte read on both machines

The stall was first described as "the guest is idle at response state 0, the host is at 101", comparing `0xa16090` on both
clients. It is not the same machine's state. `0xa16090` belongs to the asker; a guest showing 0 is exactly what a guest
with its response box OPEN looks like, because it has not asked anything. The reading was quoted to another lane as
"the guest is idle" before anyone noticed, and it sent that lane looking for a missing window that was never missing. Two
clients do not share one state variable, and a byte that means "asking" on one machine means nothing at all on the other.

**Measured afterwards, on two clients through the relay, probes reverted after each run:** the host's kind stream between
the activation and the stall is `0xf041`, `0xf002`, `0xf043` and none of `0xf052`/`0xf053`/`0xf054`/`0xf055`/`0xf056` - it
never receives a reply kind. The guest does receive `0xf054`, and `f56a460` is entered there exactly once with flags
`0xc000`, window state 0. In the run before, the guest's box drew and the driver answered it YES. So the window opens, the
box draws, the player answers, and the answer does not reach the host. Whether that is "never sent" or "sent and dropped"
is NOT measured here.

### The instrument fault that hid it, in one line

An online rig that injects the response link (`0xf072`) starts AFTER the ask/answer window, so it cannot see a stall that
happens inside that window - a rig that starts after the window cannot see the window. Mine did exactly this and reported
"no dialogs on either side" for a run in which the window path was never exercised at all.

Two more things a hand-press rig needs, both measured the hard way on the relay pair: the press needs `_pointer_pos`,
`_hover_card` (from the same `_hit_card` result) and `_press_bits = 0x200`, not the first and third alone; and the local
hand is player 0 on BOTH machines, with the engine mirroring the peer into player 1, so a rig that presses whenever it
likes is pressing the rival's hand and the engine correctly refuses every press.

## Traps worth their own line

**`deck_only` is the pile the opening deal draws from.** A cell that declares `deck_only: [[2555, 2555], []]` and then
expects the deck to hold them has accidentally emptied its deck: the five-card opening hand takes both, and the effect
that searches the deck finds nothing. Measured on `3212 Spirit of Neos` and `3214 Prisma`, both refused with
`can_activate: false` because their gate's deck term was false - two failed expects printed against a board the fixture
had emptied. `duel_harness.gd:1084` says it plainly: "The opening deal draws from deck_only, so a deck_only card can be
in the hand".

**`reseed_custom_rand` overwrites a declared seed.** `duel/core/custom_duel_ops.gd:1494` re-seeds `custom_rng` at every
phase change with a fixed expression, so a coin or die cell whose setup crosses a phase boundary measures an unseeded
roll while its fixture still declares `rng_seed`. No cell has been caught by it yet; 3225 is the first where it would
have bitten, because an `activate` act writes the phase byte.

**The headless guard covers OPTIONAL prompts, not every prompt.** With a headless display, optional prompts are never
queued and the automatic option runs instead; the harness charges a PUMP GAP when a declaration meets that
(`duel_harness.gd:10085`), so a silent automatic answer is impossible on that path. It is not universal: the pile-pick
lane measured a non-optional prompt with seed 8 taking 81 automatically headless where xvfb took the declared 37, same
branch and same roll. And nothing measured in this sweep is affected - all 450 trailers in the corpus run say
`display=X11`, zero headless.

## Provenance: how many entries above rest on a board this pack cannot name

Measured 2026-12-08, after the repair lane's CardDB dump: the card table this build loads is `extra_cards.json`, 836 ids,
min 1924, max 3696. The base-game table 0..1923 is entirely absent, so every id below 1924 is a card the engine cannot
name. Corpus-wide the census counts 1359 of 3077 declared cells with at least one unnamed id and 339 cells whose every
declared id is unnamed, and two independent methods agree on those numbers exactly.

The rule that follows: an answer key derived from a cell whose cards the engine calls UNKNOWN is not an answer key,
whatever the cell asserted. Such a cell is UNMEASURED, not evidence - and that includes evidence that a guard is
missing.

Applied to this document, with the declared-id extraction read from the fixtures' own card/id keys and checked against
the pack: 32 entries, 11 of which name a fixture file.

- ONE entry rests on a cell whose declared ids are ALL unnamed: entry 18 of the first catalogue, "The flip monster that
  lived in a field nothing reads", whose evidence is `traps_native_flip_sep.json` (ids 7 and 540, both unnamed). It
  proves nothing about a card on this pack. The mechanism it describes can be re-read in the harness source, but the
  instance is unmeasured.
- ONE entry rests on a cell where the ids that CARRY the claim are unnamed: section 13 below. `ab2769`'s AB3, AB4 and
  AB5 declare attacker 1411 and defender 81, and both are unnamed on this pack; the file also declares 2769, which is
  named. So the cells are mixed, and the two cards the claim is about are exactly the unnamed ones. The finding in
  section 13 is a reading of the harness's own call sites and stands as a code finding; its ab2769 instance must be
  quoted with that provenance attached.
- TWO entries name only fixtures whose ids all resolve: entry 2 (four probe files) and section 12
  (`leg_loh_joey.json`, 2 named, 0 unnamed). Section 14's `chick.json` also resolves (1 named, 0 unnamed), though the
  other eight files it names are mixed.
- FIVE more, now checked card by card against the ids each claim actually runs through. Two of them are affected and
  three are clean:
  - entry 1, `p2529_settrap_picker.json`: the claim is about card 2529's set-Trap action and its picker, and 2529 is
    NAMED. The unnamed id in those cells is 37, the picker's target, which the claim does not turn on. CLEAN.
  - entry 3, `flip_1048_1521.json` and `zzdr_flip_1048_1521.json`: the claim is about the FLIP effects of 1048 (The
    Stern Mystic) and 1521 (Tornado Bird), and BOTH are UNNAMED. The named ids in those cells, 2971 and 2859, are the
    Spell/Traps the flips act on, not the flipping monsters. So the entry's instance is made of cards the engine cannot
    name: AFFECTED, the same class as entry 18.
  - entry 4, `p20_flip_c.json`: the cell the claim rests on is 265 (Princess of Tsurugi) and 265 is UNNAMED; the other
    four cells in that file (3059, 2923, 3065) are named and do not carry the claim. AFFECTED in the cell that matters.
  - entry 18's `p20_flip_summon.json`: the flip-summon instance is card 500 (Man-Eater Bug) destroying 37, and both are
    UNNAMED; 2842 and 2933, the named ids in that file, belong to the other two cells. AFFECTED.
  - section 11: its subject is the check itself, a source reading of the harness, and the fixture it used for
    calibration was `ab2769`, whose claim-carrying ids 81 and 1411 are unnamed. The finding stands as a reading of the
    check; the calibration cell is the same one section 13 has to carry.
  - section 14: the nine files are the census's reject list, and the claims are readings of the validator and the
    census, so provenance changes nothing there. Four of the nine do carry unnamed claim ids, worth naming because the
    repair lane will touch them: `probe_1059_share_the_pain.json` (1059 Share the Pain, unnamed), `ss_prims.json` cell A
    (ids 40, 64, 81, 556, 1002, all unnamed), `native_st_overblock.json` (500 Man-Eater Bug, unnamed), and
    `native_dh_2576.json` (335, the DH card, unnamed; 2576, 2677 and 2780 are named).
- TWO entries name files that are not in this tree at all: entry 5 (`route_fgate_two.json`) and section 10
  (`ids_census_scope.json`). Their provenance is a tree I do not have.

The number that matters for a rebuilt pack: of the 11 entries that name a fixture, FOUR rest on cells whose
claim-carrying ids the pack cannot name - entry 3, entry 4, entry 18 (wholly unnamed) and section 13 - and section 11's
calibration cell is the same unnamed board. Two are clean (entry 2, section 12), entry 1 is clean once its claim ids are
separated from its filler, section 14's claims are code readings over files four of which carry unnamed ids, and two
entries name files not in this tree. The other 21 entries name no fixture and their provenance is the source read, not a
cell.

### Correction, 2026-12-08: the base card table was never missing, the namer could not see it

The section above reads "The base-game table 0..1923 is entirely absent, so every id below 1924 is a card the engine
cannot name". The second half of that sentence is a fact about one reader, not about the data. Read again on the same
tree, same harness `a8315e4e`:

**`extra_cards.json` carries no base names, and could not have.** All 356 rows of its `original_rows` have exactly two
keys, `{pack, image}` (`{"pack": 7, "image": "ad_5405694.webp"}`); the key-shape census over the whole object is one
shape, 356 of 356, and the count of rows holding any name-like string is zero. `original_art` is the same fact in
another shape: 818 entries mapping id to webp filename, no names. So the overlap between "rows that could name a base
card" and the unnamed ids is 0 by construction. The rows do sit in base territory - 331 of the 356 are below 1924, and
20 of them are ids this corpus actually declares - but a pack field and an image file name no card.

**The base names are on this machine.** `/downloads/ext/data/common/db/cards.json`: 1114 rows, ids 0..2389, 1110 with
an English name. It names `669` Black Luster Ritual, `1003` Polymerization, `7` Mushroom Man, `37` Gaia The Fierce
Knight, `500` Man-Eater Bug, `81` Red-Eyes B. Dragon, `1411` The Masked Beast - every id this document called unnamed -
and it names 149 of 149 distinct sub-1924 ids the corpus declares. What it does not carry is 2555 and 2620, which are
pack ids above 1924.

**The engine reads both tables.** `duel_harness.gd:662` names `<data>/common/db/cards.json (base set)` and
`res://assets/cards/extra_cards.json (custom pack)` as the engine's card source, `:707-710` loads both for the
pre-flight union, and `duel/core/card_tables.gd:21` is the engine side of the same merge. The census run agrees with its
own pre-flight line: base 1113 ids + custom 800, union 1913.

**What actually produced "unnamed".** The harness's name index reads the custom pack alone. `duel_harness.gd:608-610`
says so in the source: the index "must come from the custom pack alone: `_index_names()` reads only extra_cards.json ...
a base card is not in extra_cards.json at all". That is an instrument limitation. A base id is not a card the engine
cannot name; it is a card this harness's namer cannot name.

**The honest statement about runtime.** On a tree whose data dir carries no `common/db/cards.json` - this worktree has
none, `find` over it returns nothing - only 1924..3696 resolve at runtime, and the pack is all the engine has. The census
run pointed its data dir at `/downloads/ext` and got the union. So "base ids do not resolve" is true of some data dirs
and false of others, and it was never true of the card data.

**What that does to the provenance rule.** The rule above ("a cell whose cards the engine calls UNKNOWN is UNMEASURED")
stands as a rule about a specific data dir. Applied to this corpus with the base table counted, it frees everything:
across the 2708 cells in this corpus that declare at least one card id, the cells with an id unnamed by the pack alone
are 852 any / 353 all; the cells with an id unnamed by pack plus base are **0 and 0**, and the set of declared ids that
neither table can name is empty. The census's own figures, 1359 and 339 of 3077, collapse the same way; the difference
between 852/353 and 1359/339 is extraction, not disagreement - my extraction is the conservative one and both runs land
on zero once the base table is in.

**Therefore.** The four entries this document marked AFFECTED (3, 4, 18 and section 13), section 11's calibration cell
and the four section-14 files with unnamed claim ids all rest on cards that have names: 1048 The Stern Mystic, 1521
Tornado Bird, 265 Princess of Tsurugi, 7 Mushroom Man, 540 Hane-Hane, 500 Man-Eater Bug, 37 Gaia The Fierce Knight,
1411 The Masked Beast, 81 Red-Eyes B. Dragon, 1059 Share the Pain, 40 Celtic Guardian, 64 Silver Fang, 556 Steel Ogre
Grotto #1, 1002 Trap Hole, 335 Dark Hole. None of them needs a re-run to be named. Whether each needs a re-run for some
other reason is a separate question this correction does not answer.

**Inference, mine and labelled.** The earlier reading treated the namer as the engine. It is the same shape as the rest
of this document: a reader with a narrow view was taken for the system. Nothing was relabelled on the strength of this
correction; the numbers above are counts, and the relabelling decision belongs to whoever owns the corpus.

### The red set is not 90 defects, it is 75: the other 15 are controls

Measured 2026-12-08 on harness `a8315e4e`. The sweep's red set was being quoted as 90 cells. Read cell by cell against
each cell's own expect keys, not its name:

- **75 real red cells.**
- **7 must-fail controls sitting in the red set that belong on the harness's `expect_fail_ran` path instead:** `3059`
  hand.count 8, `3181` Extra Deck inverted, CONTROL 2660 Cancel-expecting-Set, CONTROL 500 attacker survives, CONTROL
  rev_faceup Ra not in GY, MM4 false control, MM7 false control. A control whose expectation is designed to fail is
  passing when it fails; counting it as red counts the control's success as a defect.
- **8 must-pass controls still failing, which stay red and are counted as controls:** the four optional_cancel CONTROLS
  (2617, 2732, 2894, 3049), DT CONTROL, the god live control, and the 3222 and 3223 RIDER CONTROLs.

The two cuts overlap - the four optional_cancel controls and the god live control are also members of the twelve-cell
zone-less act family below - so 75 + 7 + 8 = 90 partitions the red set while the family count of 12 is a different cut
of the same cells. The number that moves is 75.

**Why it moved.** The count was a count of cells the harness called RED, and a must-fail control is supposed to be RED
until it is declared through the path that turns its failure into a pass. Nothing about the game changed; a
denominator that included designed failures was never a defect count.

### One class, three spellings: the right answer of the wrong kind

Measured 2026-12-08 on harness `a8315e4e`. Three separate cells went red for what turned out to be the same reason, and
naming it once is cheaper than meeting it three times. In each, the cell declares an answer, the harness delivers it, and
the effect still does not resolve, because the answer does not fit the prompt that opened.

1. **`declare_picks` for a list window.** `hero3_ss2_3273_3271.json`, the 3273 Solid Soldier twin. After the engine's own
   "Activate the effect of Elemental HERO Solid Soldier?" is answered, a 2-row window opens and the harness prints
   "CHOICE opened a declare dialog with 2 row(s) and no declared list_picks; nothing answered", then "a dialog/list window
   is still open after choice_steps=10". The cell declares `declare_picks: [1]`. Its twin in the same file, 3271, declares
   `list_picks: [1]` on the same two-candidate board shape and is GREEN. The window wanted a list pick.
2. **A dialog answer for a target picker.** `p20_native_battle_dlg.json`, Hane-Hane 540 attacked while face down. The
   engine opens a custom prompt (`msg -1`, `literal: "Choose the target"`, `declare_mode: list`), and the log prints it 122
   times, each with `-> answer 1` from the harness's `dlg_ans`. The picker never closes because an answer cannot name a
   zone. The control is `p20_trace_battle4.json`: same card, same board, `ai_battle`, and the cell supplies
   `"pick": {"p": 1, "loc": 0, "idx": 0, ...}` instead of relying on the answer. It meets one numbered dialog (`msg 109`)
   and no picker at all, and it is GREEN. `p20_trace_battle2.json` is the same cell without the pick and it is RED.
3. **An answer the route never opens a prompt for.** `hero3_ss.json`, all three normal-summon cells, driven with
   `act.kind: "summon_hook"` which calls `on_summon_or_flip` directly (`duel_harness.gd:5906-5920`). The board is unchanged
   and the harness prints "1 of 1 declared answers were never used" - the answer had nothing to answer. The same card on
   `summon_trigger` is GREEN (3271).

**And the silent variant, which is worse.** An optional effect with no answer declared at all does not print a pump gap,
because there is nothing to charge as unused: it simply does nothing and the cell goes red on its expect. Six cells of
the 75 are exactly this - `ad3` Armed Dragon LV3's standby upgrade, `nachster`'s grave summon, `vampiric`'s Orchis, `vier`'s
Cyber Dragon Vier, `flip_blanks` 1116 Spear Cretin and `p20_3059` Kotetsu's flip add - each declaring a `summon_trigger` or
`standby` act with no `answers`, each with the board untouched afterwards.

**The rule.** Before a red is read as a card, find the prompt the cell's answer was meant for, and check that the answer's
KIND matches the prompt's kind: a dialog answer for a dialog, a list pick for a list window, a zone pick for a target
picker, and an answer declared at all whenever the effect is optional. A red with no prompt met and no answer declared is
not a measurement; it is a cell that never asked.

### The queued-move class, measured: one cell was exposed and it recovered

A custom card's move is not applied inline. For any card outside the native range 1920..1999 the port chain resolves
the real function, which queues opcode 0x82 and drains it in the engine's command queue, so a cell that reads the zone
straight after the act sees the card still where it was. That is a real instrument shape, and it was worth a census
before anyone called a card broken.

**The census, over 3103 cells, fixtures only.** Cells that assert a DECK membership (`*.deck.has:*`, the signature of a
return-to-Deck or send-to-Deck effect), driven by a single-call act kind (`activate`, `st_native`, `special_summon`,
`summon_trigger`, `summon_hook`, `standby`, `flip`, `fmenu`, `ns_check`), with no pumping declaration (`steps`, `frames`,
`drive`, `pump`, `idle`, `wait_for`, `end_phase_tick`, `auto_turn`): **14**. Three of them were red. One of the three is a
must-fail control. So two real reds sat in the class.

**Both were measured, and both were not what they looked like.**
- `hero19_b.json` "3212 Spirit of Neos: Main Phase ignition shuffles it into the Deck...": **recovered**. A minimal cell
  with 3212 alone on the field and Avian on top of the deck, settle 200, shows the Spirit leaving zone 0, Avian arriving
  and `decktop` 3212; the same cell without the settle shows the same after-state, so the act alone drains the queue. The
  card shuffles itself and summons, exactly as its text says ("shuffle this card into the Deck, and if you do, Special
  Summon 1 'Elemental HERO' Normal Monster from your Deck"). What is left is the corpus cell's claim, not the card: it
  asserts a zone the text does not fix. Three different zone values for the arriving Avian now exist in this tree -
  `hero19_b.json` says `field.0`, `hero_inert8.json` says `field.1`, and the minimal cell lands it at `field.1` - so the
  zone is an OPEN QUESTION and must not be asserted as a defect either way.
- `ojama_match.json` "3181 Match GY effect: a banished Ojama King goes back to the Extra Deck": **not this class at all**.
  The same scenario with and without settle 200 is byte-identical and all six asserts pass in both. What makes it red is
  "1 of 1 declared list_picks were never used (no list window opened for them)" - the picker class, one section up.

**So the class is a fixture rule with no real red behind it.** Fourteen cells are exposed; the one that looked like a
product was a claim asserting a zone the card's text does not fix, and the other was a different class entirely. The
product column is TWO.

**Running count.** This is the fifth time tonight that the cause was the instrument and not the card: the `summon_hook`
route at `hero3_ss.json`, the `declare_picks` for a list window at 3273, the dialog answer for a target picker across the
eight flip cells, 3214's answer that was never consumed, and now 3212's claim asserting a zone the text does not fix.
Five candidates, five instruments, one product (2641) plus 3223 standing. The document exists because that ratio is
expensive to discover one cell at a time.

### The same board pollution, second spelling: filler cards put the cards under test in hand

`hero19_b.json`'s 3212 cell, the one that looked like a card that summons without shuffling. On the corpus board the
declared hand already holds a 2555 and a 3212 before the act runs, because a declared hand is additive with the four
filler cards the harness deals. Both a body and a Spirit are therefore available without the shuffle ever happening, and
the cell cannot tell a working shuffle from a skipped one. Rebuilt to the minimal board it is green: the Spirit leaves
zone 0, Avian arrives, `decktop` is 3212.

This is the same defect as the two 3222 cells, which expected a one-card hand on a board that deals six - one spelling
is a wrong hand count, the other is the cards under test arriving for free. The rule is one rule: **a cell that reasons
about its hand must declare the whole hand, or account for the filler.** Where a cell's subject is "this card comes from
the Deck", a filler copy of that card in the hand makes the cell unfalsifiable.

### A cell note that is not an edit: the Union's body

`c16_2902_noatk.json` equips Y-Dragon Head 2690 to 37, and the Union's own text names "X-Head Cannon" (2686) as its equip
target. That does not touch the zone question PF08 got wrong and it does not touch the +400 claim the cell asserts, since
the bonus clause reads "a monster equipped with this card gains 400 ATK/DEF" and does not restrict the body. Recorded as a
note on the cell, not as a defect and not as a queued edit.

### Polymerization: resolved as a cell defect with two faults, and the tap-addressing rule

Recorded first as an open question, closed the same night by measurement: **the card resolves**. On a board built for it -
hand is Polymerization plus three Blue-Eyes (2000) - the window offers one row, 379; the row is taken; three material taps;
379 arrives at 4500 with the three Blue-Eyes in the Graveyard and 1003 in the Graveyard on the same frame. Tap order does
not matter. A tap on a non-material is ignored and the picker waits, which is the right behaviour.

The corpus cell had two faults, both named:
1. **Its hand is `[1003, 1003, 1003]`** - three Polymerizations where the cell's own name promises three Blue-Eyes.
2. **Its material taps address hand slots 1, 2, 3 while 1003 leaves slot 0 at activation**, so after the cost the three
   materials are at slots 0, 1, 2. That is exactly the measured symptom: the taps fire, nothing moves, and the Spell sits
   in no pile.

**The rule this adds to fixture authoring.** A cell that taps hand slots after an activation must address the hand as it
stands **after** the cost, not before. An activation that leaves the hand renumbers every slot after it, and a tap written
against the pre-cost hand silently addresses the wrong card - and does it without any error, which is why it reads as a card
that "did nothing".

**A limit on what a green engine cell proves.** This is not for the document's findings but for how a result is reported:
the engine resolving does not prove the in-game path reaches it. Polymerization is a card the user reported from playing,
so a green engine cell is not an answer to that report and must not be given to him as one.

### The six god cells: the pick was right, and the state machine and an unknown key were not

All six now measure GREEN, and neither cause was the pick the cells were built around. Two faults, both on the fixture side.
The state machine moves to state `0x60` for the third tribute (`duel_port_l.gd:1443`), so that pick has to be made again at
the third zone after the transition; with three picks the machine parks at `0x60` and nothing happens, and a fourth pick at
the same zone drives it. Separately, `act.check_in_handler` is an unknown act key that nothing reads, so it raised the
unknown-key guard on all six cells and did nothing else. Ra needed one more: its Summon opens a second dialog asking whether
to resolve Ra's effect, left open at scenario end and now declined, because the cell's claim is that the Set Trap does not
negate the Summon, not that the ignition resolves.

**One claim was rewritten rather than repaired, and it is flagged as such.** `god_core_pick`'s control asserted that the Trap
does not take the monster; measured, the Trap does fire on that board (banish 77, P1 grave 2521), so the claim was rewritten
and the name now says the window opens and the Trap takes the monster. A rewritten control is not a repaired cell: the old
claim is gone rather than satisfied, and the six greens are five repaired cells plus one cell carrying a new and narrower
claim.

### The deck assertion that cannot fail, and the first instrument that could hide a defect

Found by the corpus lane while probing 3212, on 2026-12-08, harness `a8315e4e`. Every other instrument in this document
invented a defect: it said a card was broken when the cell or the rig was. This one is the other direction. It could have
made a broken card look fine, and nothing in the corpus was checking that direction.

**The construction.** `duel_harness.gd:2597-2606` (the `deck_only` branch) appends `deck_only[p]`, then
`hands[p] + grave[p] + deck_top[p]`, then every `field[p]` entry's card id, then `banish[p]` into the player's deck array.
`duel_harness.gd:2608-2614` is the default branch and appends the same four groups minus `deck_only`. So in **both** branches
every declared hand, grave, deck_top, field and banished card also exists as a spare copy inside the deck. `p0.deck.has:X`
can therefore be satisfied while X is only on the field, in the hand, in the grave or banished - and the flaw is not
`deck_only`-specific, which is what it looked like when it was found.

**The counts, over 3103 cells.** 29 cells assert a deck membership with a `has`. Three of them use `deck_only`; **26 do not**.
Of the 29, **26 name a card the same cell also declares in hand, grave, deck_top, banish or field** - so in 26 cases the
assertion can be satisfied by the copy. The other locations are not built this way: grave, hand and banish asserts read the
engine's own piles after the deal, so this is deck-specific in one direction.

**The reverse is real and easier to miss.** A cell asserting `deck.has:X == false` fails for free when X is declared
elsewhere, because the copy is in the deck list.

**What it did not do, measured.** Three of the greens assert a deck membership, and none depends on it alone - each carries
other keys that read engine piles. So no green in the measured 560 rests on this. What exists is the structure: an assertion
that cannot fail in 26 of 29 cells.

**Marked, not relabelled: cells that cannot discriminate.** These are to be quoted with this caveat attached, and none of
them is evidence on the deck question either way.
- `leg7_green_i.json` and `leg7_red_twin_i.json`, cell "leg7k_3512_destroyed_by_effect_summons_nothing": identical
  declarations in a green file and a red file, both asserting `p0.deck.has:3501`, and 3501 is declared in `deck_top` in the
  same cell. The assertion cannot tell the two files apart. The same files' "summons_three_knights" cell asserts
  `p0.deck.has:3501 == false`, the same defect pointing the other way.
- The cells whose entire claim is a `deck.has` (every expect key is a deck membership): hero19_3690.json "3690 RED-BEFORE (expect_fail): the same destruction applied to a different Set trap, so 3690 never reaches the Deck" (`p0.deck.has:3690`); ojama_match.json "3181 control: Extra Deck expectation inverted (must fail)" (`p0.deck.has:3179`).
  Their whole claim is the unsupported kind. Neither is green.

**The fix, going to the harness lane, not to the corpus.** The deck assertion must read the engine's own deck pile rather
than the rig's constructed array; board construction is untouched. Then the 29 cells get re-measured, and this section gets
the movement when it lands.

### The board builder that sets a p1 Set card face up

Found by the merge lane's run, and it is not version skew: same build, same harness, same card, `c=1`, zone 5, the only
difference being which player owns the trap. Its two FIELD CHECK lines:

    FIELD CHECK p0 z5 declared=2644 got=2644 up=false
    FIELD CHECK p1 z5 declared=2644 got=2644 up=true

The reader and the engine agree on both sides - the card is where it was declared and reads as it was placed - so nothing here
is a reader bug. **The construction is asymmetric:** a card declared face down (`c=1`) in player 0's S/T zone lands face down,
and the same card declared the same way in player 1's zone lands face up. The 41-case corpus places on p0 and saw face down,
which is correct; every HERO-lane cell that saw face up was placing on p1, because 3270 destroys a card in the opponent's S/T
zone and its traps are always the opponent's.

**The consequence, as a fixture rule:** a cell that needs a Set card must place it on p0. Any cell that places a Trap on p1
and asserts face down is wrong for a reason that has nothing to do with the card, and any cell that places on p1 and asserts
face up passes for that same reason - so neither reading on p1 measures the card. The merge lane is building the two-cell
reproduction and will either symmetrise the builder or refuse `c=1` on p1 with a named reason.

Provenance: the two lines are the merge lane's run on `aa9cec4f` (13267 lines), the harness at `2c739d39`, which is build
448's tree; the lane named it in its report.

**And it is version-specific rather than side-specific, which is not what either of us first wrote.** On the merge lane's own
harness `80e9eb7f` every `c=1` placement in the narrow corpus was counted: 35 face down on p0, 6 face down on p1, and zero
face up on either side. So the newer harness sets a Set card face down on both sides, and the asymmetry exists only in 448's
harness - the builder was fixed between the two. The two-cell file is being run at `2c739d39` as well as at the newer tree,
and this paragraph stays pending until that closes it. If it comes back as the count suggests, the sentence is: **on 448's
harness a `c=1` S/T entry lands face down on p0 and face up on p1; on a newer harness it lands face down on both sides; so the
defect existed and was fixed, and a cell measured on 448's harness that needs a Set card must place it on p0.**

**And it closed 3212 from the other side.** The same cell re-measured on a plain filler deck instead of `deck_only`: the
Spirit leaves zone 0, Avian arrives at zone 1, the Spirit is on top of the deck, and the deck count is unchanged at 41 - one
card out for Avian, one in for the Spirit. So `deck_only` is what hid the shuffle: with a spare copy of every field card
already in the deck array, a return-to-Deck effect has nothing left to prove. **Fixture rule, the same rule as the instrument
above seen from the other side: a cell that tests a return-to-Deck effect must not use `deck_only`.** The cell's claim is now
`deck.has:3212` true, `field.0` empty, `field.1 == 2555`, no zone assertion for the summoned monster, and its `answers`
declaration dropped because no window opens on that path.

**3212 is closed, on a claim the append cannot satisfy.** The cell was rebuilt on `p0.decktop == 3212` with the board
declaring 2555 on top of the deck: before, `decktop` was 2555 and the Spirit was on the field; now the Spirit leaves zone 0 and
`decktop` is 3212, `asserted+3`, green, and it agrees with the plain filler reading (Avian at zone 1, deck count 41). A
top-of-deck claim is the one shape the append cannot supply, because the append only ever adds copies to the pile, never to
its top. Provenance: the rebuilt cell is not yet in the published tip `434ca10d`, where `hero19_b`'s cell still asserts only
`deck.has:3212`; the closed status rests on the corpus lane's run and gets re-checked against the cell once it is pushed.

**Version skew: the flaw is in the harness these numbers came from, and gone from the merged one.** The append is in both
deck branches of `a8315e4e`, the build-100 harness every measurement in this document was read on (`:2597-2606` for
`deck_only`, `:2608-2614` for the default branch). It is removed in the merged harness, `origin/merge/union-squashed` at
`51271064` (2026-12-07), whose `duel_harness.gd` is md5 `dbe07d4d` (13632 lines): both branches now append only the hand,
grave, `deck_top` and `banish`, with a note saying why - the placement manufactures the card from its id
(`duel_port_a.gd:334`) instead of taking an entry out of a pile, so a placed card was never a deck member. The same file says
`deck.count` and every `deck.has:` are honest now. The flaw therefore belongs to the revision the corpus was measured on and
not to the merged one. Five revisions are in play and only the merge branch has the append removed. The shipping build 448 is
head `2c739d39`, harness md5 `aa9cec4f` (13267 lines) - that is the harness the HERO lane ran, and it has the append. The
re-cut `045f9d30` landed after 448's dispatch, harness md5 `a1d935b4`, and it has the append too. So does the repair branch's
tip `434ca10d` (`79f96d15`, 13399 lines, three appends, no "NO FIELD ENTRIES IN THE DECK" note), and the merge lane's
`80e9eb7f` is newer still and not in this clone. Only `dbe07d4d` has the append removed. **So a cell green on the repair
branch is exposed to this too.** At that tip 28 cells carry a `deck.has`, and two of them use `deck_only` with a card on the
field, the shape the append poisons: `core_regression`'s "CONTROL for the Brain Controller cell" and `probe_fu_hook`'s
"FU-HOOK-2560" - neither of which was measured in the 560.

**The marking of the cells above stands until they are re-measured on the merged harness.** Anyone reading these numbers
later needs to know which revision produced them: `a8315e4e`, build-100, for every count in this document. And the rule that
follows from getting this wrong once already: name the harness md5, never the word "shipping" - 448's harness is `aa9cec4f`,
the re-cut after its dispatch is `a1d935b4`, and a green on one is not a green on the other.

**It was inside the measured set, and no green has been shown to rest on it.** Sixteen top-level fixture files in
`tests/duel_harness` carry a `deck.has` (29 cells), the same sixteen on both trees; with `deck.count` counted in as well the
figure is twenty-five files and 49 cells, the extra nine files and twenty cells asserting count only. That second number is
the merge lane's and it is the wider sweep's set, not this one. Four of the sixteen are in the measured set - `hero19_b`,
`leg7_green_i`, `leg7_red_twin_i`, `ojama_match` - and nine cells in those four files carry the assertion. Five of the nine
were executed: one per leg7 file, because each of those runs filtered to a single cell and skipped the other two, so the other
two cells in each leg7 file are inventory, not measurement.

One measured cell is known to have had a pass supplied by the append, and it is a RED cell, not a green: `hero19_b`'s 3212,
where 3212 was on the field and `deck_only` was `[2555, 2555]`, so the append is the only thing that put 3212 in the deck and
`deck.has:3212` could not have failed. The cell was RED overall on its `field.0 == 2555` assertion. The leg7 pair's executed cell asserts `deck.has:3501` true where 3501 is declared in `deck_top`, and a `deck_top` card is
appended to the deck once, so that half is a free pass from legitimate membership rather than from the field append; the same
file's "battle_summons_three_knights" cell asserts the opposite (`deck.has:3501` false, the card summoned out of the deck),
which is a real claim and not an append artifact. What defeats that pair is not either assertion but the files: their
declarations are byte-identical, so a green name and a red name cover the same board and the pair has nothing to discriminate
on. The corpus lane is surveying how many other pairs share that shape, because each one is a test that was never a test. **No measured green has yet been shown to
depend on the append**, which is a claim about what has been demonstrated and not a claim that the corpus was safe.

### The same declaration under two names: how much of the corpus is repeats

Measured here, statically, on the fixture tree at build-100 `6053f299` (harness `a8315e4e`): every cell's declaration hashed
with `name` and `note` removed, then grouped. Of the 3103 cells in the 645 fixtures, **2446 are distinct declarations and 657
are a second, third or fourth copy of a board already counted** - 21.2% of the denominator. There are 358 groups: 231 of them
lie wholly inside the `sweep_*` family (747 cells), where the same scenario appears in up to four snapshot files, and 127
groups touch a non-sweep file (268 cells). Six whole files are byte-identical to another file's cells: `god1`/`god1s`,
`leg7_green_d`/`leg7_red_twin_3511`, `leg7_green_e`/`leg7_red_twin_3513`, `leg7_green_i`/`leg7_red_twin_i`,
`probe_3217_act`/`probe_3217_favorite_hero`, `zz_sweep_cell`/`zz_wr3315`.

The corpus lane's survey is the green-and-red half of this and it corroborates: the three leg7 pairs and
`fd_optional_batch1` cells 10 and 11 (a control asserting exactly what the positive cell asserts) are identical here, and so
are the three cross-file coincidences it named - `hero19_b`[7] with `probe_clause_3203`[0], `p20_battle_dmg`[0] with
`probe_clause_3184_pierce_red`[1], `st_attack`[0] with `zz_attack_path`[1]. `leg7_green_a`[0] and `leg7_red_before`[0]
differ, as it reported. One of those runs was cut after its first cell, so two of `leg7_red_twin_3513`'s cells have no
verdict: unmeasured, not red.

**What it costs.** A green file and a red twin carrying the same declaration are not a test with a negative control. They are
one test run twice and reported as two, and the red half cannot fail for any reason except the engine's own nondeterminism. So
the coverage figure of 3103 cells is at most 2446 distinct boards, and every percentage in this document that divides by a
cell count is dividing by something that includes its own repeats. This is not a product finding - every one of these is green
on both sides wherever it ran - and it is not a defect in the fixtures either, except where the two names claim different
things. **The rule: before calling two cells a pair, hash the declaration with `name` and `note` removed; and count distinct
declarations, not cells, when the question is how much the corpus tests.**

### Re-measurement order on the merged harness, and what I expect to move

Expectations, not measurements: nothing here has been run on the merged harness.

1. `hero19_b`, cell 3212 - first, and the only one of the five where the append supplied the pass itself. On the merged
   harness the deck loses the phantom 3212, so `deck.has:3212` becomes a real question and the cell stays RED on the
   `field.0 == 2555` assertion until the corrected claim lands (`field.0` empty, `field.1 == 2555`); with that claim it
   should be GREEN with both halves honest. The card itself is not in doubt - the plain filler run already showed the
   shuffle, the deck count unchanged at 41.
2. `ojama_match`, "a banished Ojama King goes back to the Extra Deck" - expect no change. 3179 is in `banish`, never on the
   field, so the append never touched it and `deck.has:3179 == false` is honest in both revisions. Its RED is one failed
   assertion plus one guard, the guard being a PUMP GAP (one declared `list_pick`, no list window opened); the log does not
   name which of the six assertions failed, so that part stays open rather than being credited to the deck fix.
3. `ojama_match`, the inverted control - expect it to keep failing, which is its pass. Same reason: 3179 is banished in both
   revisions. If it turns green, the control has caught something and the cell is not what changed.
4. `leg7_green_i` and `leg7_red_twin_i`, the one executed cell in each - last, and expect **no movement at all**: 3501 is
   declared in `deck_top`, which the merged harness still appends, so `deck.has:3501` stays free in both files and the pair
   stays unable to discriminate. The harness fix does not unblock these two; only a fixture change does - assert the deck
   count or the deck order, or declare 3501 in the deck proper rather than on top of it. That is the one item in this
   section the merge cannot fix, and the marking has to survive it.

**How that run has to be diffed, and what it cannot recover.** By file *and* name, never by name alone: `leg7_green_i` and
`leg7_red_twin_i` carry the same three cell names, and a name-keyed diff would silently merge the pair that is the entire
point of those two files. And the before-side verdicts for these cells cannot be recovered: the manifests exist, only one log
survived per run, so the run is the measurement and there is no earlier reading to compare it against. A cell that moves has
to be shown to move against what this document records, not against a re-run of the old harness.

## Second pass: which of the nine shapes can still go green

Asked for after the nine shapes of 2026-12-07/08: for each one, is it now impossible, still possible, or fixed only by a
rule a person has to remember. Reviewed on the newest harness this clone can read, `79f96d15` (13399 lines) at `434ca10d`;
the merge lane's `80e9eb7f` is newer and not readable here, so "still possible" is a statement about `79f96d15` unless the row
names another revision.

1. **A guard that books three different faults as one - still possible.** The trailer carries `guards`, `guards_absorbed` and
   `guards_charged` (`:2426`) and every guard site prints its own line, but there is no per-class count and no rule id, so a
   reader of the trailer still cannot tell three faults from three instances of one. Enforce: a rule id per guard site, counted
   per id.
2. **A key one pump honours and another ignores - still possible, and it is structural.** `_pump_choices(duel, sc)` (`:10619`)
   takes no step dictionary at all and reads `answers`/`list_picks` from the scenario, while `_pump_live(duel, stp, sc, cnt)`
   (`:11625`) reads them from the step first and falls back to the scenario. A per-step `answers` on a route that pumps through
   `_pump_choices` is honoured by nothing. Enforce: pass the step in, or refuse step-level answers on those routes.
3. **An activate act that writes the phase byte without entering the phase - rule only.** `_set_phase` writes the report byte
   and the harness prints a warning naming the consequence (`:2920`: "writing the phase byte does not enter a phase ... use
   st_native end_phase / auto_turn"). No counter, no refusal. Enforce: charge a guard when a phase-gated claim is made and no
   entry step ran.
4. **A `deck_only` pile that the opening deal eats - still possible.** PF16 deliberately accepts `loc` hand or deck for a
   `deck_only` card (`:1142-1145`), and nothing checks that the declared pile still holds what the cell declared after the
   deal. The nearby `deck.count` warning (`:10859`) is about a different claim: that a count is not a fixed number.
5. **An expect on a coin that was never seeded - still possible.** `rng_seed` is optional (`:3505`) and nothing fires when a
   cell asserts a random outcome without it. Enforce: refuse an expect on a roll's outcome unless `rng_seed` is declared.
6. **`reseed_custom_rand` overwriting the seed it was given - impossible in this file.** There is no `reseed` anywhere in
   `79f96d15`, and `state(eng)["custom_rng"]` is assigned in exactly one place, inside the `rng_seed` branch (`:3510`). The
   shape belonged to a different file; this row is a statement about this one.
7. **`deck.has` that cannot fail - still possible.** Three field-entry appends remain in the two deck branches, and the
   "NO FIELD ENTRIES IN THE DECK" fix exists only in the merge branch's `dbe07d4d`.
8. **Green and red twins with byte-identical declarations - still possible, and the harness is the right place to stop it.**
   Nothing compares one cell's declaration with another's; PF27 and PF28 govern a cell with no claim and a `record_only`
   marker, not a duplicate. 657 of 3103 cells are repeats (measured above). Enforce: a static pass that hashes every
   declaration minus `name` and `note` and refuses two identical ones in the same batch, or reports them as one test.
9. **A `c=1` S/T entry face down on p0 and face up on p1 - still possible on 448's harness (`aa9cec4f`), apparently fixed on
   `80e9eb7f`** (35 face down on p0, 6 on p1, 0 face up), and unmeasured on `79f96d15`. Nothing in the file refuses the shape,
   so on any harness without the fix the fixture rule above is the only defence.

**The exemption keys, which are the same hazard in a friendlier shape.** `allow_open_prompt` turns "the resolution stopped
waiting for an answer" from a guard into an exemption (`:2097`, `:2118`), so a cell can leave a resolution stalled and stay
green by declaring it. `expect_guards` converts guards into an allowance (`:1310`, `:2175`) and only the part past the
allowance is charged. Both appear in the trailer as `open_prompt_exempt` and `guards_absorbed`, which is the difference between
a declared exemption and a silent one, but neither refuses anything. `record_only` is the one exemption the harness enforces
properly: PF27 refuses a cell with no claim and no marker, and PF28 refuses a marker on a cell that does declare one
(`:967-973`).

## Not reviewed

`tests/duel_harness/phantom_slot_taps.sh` (named at `53ad4a7c`, `65212eec`) is not on any head I can
fetch: a path-limited `git log --all` over every fetched ref returns nothing for it, while its
siblings `--list_wheel`, `--touch_tap` and `LIST ART` are named in the lane's commits. `0a6a6de`, the
`_list_row_card` fix, is likewise not an object in this clone. Neither was ever pushed: they exist only in the
pile-pick lane's working copy. That is a gap in our process, not a limit of the review - the lane
needs to push the branch, and until it does these two are unmeasured rather than clean.

---

## What this document is not

It is not a list of mistakes by lanes. Every one of these was caught by the lane that made it, most
within minutes, and several before reaching the user. One number reached the user (section 6) and
was corrected nine minutes later. The document exists because the catching is expensive and the rule
is cheap.

It is also not a replacement for the harness's own guards. Where the harness already prints a guard
for a shape, the hand.count warning in section 4 and the unknown-key guard in section 2, that guard
is the thing that should have stopped the claim. A rule here that repeats a guard is a note that the
guard was not read.
