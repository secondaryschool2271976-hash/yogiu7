# False greens: the ways a test result lied, 2026-12-07

Each section is one variant: what happened, the evidence that it happened, why the result looked
trustworthy, and the rule that prevents it. The mechanism is the point. A summary of the rules at
the top would be exactly the failure this document describes.

**Where the line numbers are.** All paths are relative to
`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/`. Every `file:line` was read on build-100 at
`18075375`, the tree the harness and the corpus ship from. This note is on `reference`, which
carries an older `tests/duel_harness/duel_harness.gd` (4289 lines at `1db86d82`, against 12,337 on
build-100 at `18075375`), so a line number checked out on this branch will not match. Commits named
below are on build-100 unless a branch is given.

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

**Why it looked trustworthy.** The game accepts the second placement and the first card leaves the
field. Both facts are true of a correct replacement and of a bug that destroys the first card.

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

**Rule.** Before believing a green whose effect can ask a question, read `display=` in the trailer.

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

**Rule.** Flip-ness is a dispatch kind the engine raises, not a property the card carries. Ask what
the engine calls before asking what the row is called, and check a predicate's callers before
trusting its name.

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
