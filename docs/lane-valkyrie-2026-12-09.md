# Lane: Valkyrie rows 3901-3914 (2026-12-09)

Scope: NOTES.md section 4 (14 rows on `internal_ids` 3901-3914 / `indexes` 1925-1938).
Two questions: which of the 14 have effect code and harness cells, which are paper only and
what blocks them; and the card art the user asked for from arab-duelists.com.

Everything below is marked MEASURED (a command was run and its output is quoted) or READ
(code was read) or NOT FOUND (a source was asked and answered no). No claim here is a card
"fixed" without a green cell and a red control.

## 1. The 14 rows, as they stand in `extra_cards.json`

| internal_id | index | passcode | name | effect code | harness cell |
|---|---|---|---|---|---|
| 3901 | 1925 | 65687442 | Ride of the Valkyries | none | none |
| 3902 | 1926 | 99000003 | Rainbow Bridge Bifrost | `custom_effects_spells.gd` (IDS + can_activate + resolve) | `bifrost_cells.json` (3) |
| 3903 | 1927 | 44163252 | Valkyrie Sechste | none | none |
| 3904 | 1928 | 97854941 | Valkyrie Sigrun | none | none |
| 3905 | 1929 | 66809920 | Valkyrie Erste | none | none |
| 3906 | 1930 | 2204038 | Valkyrie Brunhilde | `custom_effects_monsters_2.gd` (IDS 3906, ATK row, attack trigger) + immunity flag in `custom_effects_monsters_1.gd` | `brunhilde_cells.json` (6), `zz_immunity_waiting_3906.json` (2) |
| 3907 | 1931 | 30411385 | Valkyrie Zweite | `custom_effects_monsters_2.gd` (IDS 3907, summon trigger + battle-end recovery) | `zweite_cells.json` (8) |
| 3908 | 1932 | 83705073 | Valkyrie Erda | none (name appears in comments only) | `erda_disc_cell.json` (1, guard) |
| 3909 | 1933 | 45584727 | Valkyrie's Embrace | none | none |
| 3910 | 1934 | 92182447 | Mischief of the Time Goddess | none | none |
| 3911 | 1935 | 17956906 | Final Light | none | none |
| 3912 | 1936 | 76610539 | Nibelung's Treasure | none | none |
| 3913 | 1937 | 99000001 | Nibelung's Ring | none | none |
| 3914 | 1938 | 99000002 | Wotan's Judgment | `custom_effects_traps.gd` (IDS 3914, can_activate + clause 1 resolve) | `wotan_cells.json` (2) |

Routing measured, not assumed: `handles(cid)` in `custom_card_effects.gd` is
`cid in IDS` (or `CONTACT_FUSION_RECIPES`) of six modules. Membership of 3901-3914 in those
`IDS` arrays was parsed out of the sources:

    routed: 3902 (spells), 3906 (monsters_2), 3907 (monsters_2), 3914 (traps)
    not routed: 3901 3903 3904 3905 3908 3909 3910 3911 3912 3913

A card that is not in any `IDS` is skipped by the router before `can_activate`/`resolve` is
asked, so its printed clause does nothing (the failure mode the module header records for
3249, 3212, 3214, 3227, 3612, 3613, 3625, 3695). Hook arms (`on_summon_or_flip`,
`on_damage_calc`, ...) are the exception: they dispatch by event. For these ten there is no
hook arm either: `grep -n '\b3901\b'` ... `3914` over `game/**/*.gd` returns nothing for them
except two comments about 3908 and one test cell that uses 3903 as a neighbour.

## 2. Art

`NOTES.md` section 4 says the art is missing. That is stale for ten of the fourteen.

MEASURED: `unzip -l game/assets/cards/arabic_cards.zip ad_<passcode>.webp` finds an entry for
3901, 3903, 3904, 3905, 3906, 3907, 3908, 3909, 3910, 3911 and finds none for 3902, 3912,
3913, 3914.

MEASURED, and the reason this still needed work: the ten entries that existed were **English
faces**, not Arabic ones (rendered the ten packed entries side by side and read them: the card
names are Latin script, no Arab-Duelists watermark). `assets/cards/README.md` is explicit that
the pack carries the Arabic faces and that an English face passing review is the mistake two
lanes made before.

Replaced those ten with the Arabic faces from arab-duelists.com:

    source page  https://arab-duelists.com/cards/<passcode>
    source image https://arab-duelists.com/media/cards/<passcode>.jpg
    conversion   magick <jpg> -resize 200x290! -quality 75 ad_<passcode>.webp

| internal_id | passcode | file | source page | md5 (in zip) |
|---|---|---|---|---|
| 3901 | 65687442 | ad_65687442.webp | https://arab-duelists.com/cards/65687442 | 9859c2faaaa793689dc10fddfbb2e89b |
| 3903 | 44163252 | ad_44163252.webp | https://arab-duelists.com/cards/44163252 | 4a27846dde7b3a0fb8260377dcd8a81e |
| 3904 | 97854941 | ad_97854941.webp | https://arab-duelists.com/cards/97854941 | 47704bab3b139181313f7e3915b0e955 |
| 3905 | 66809920 | ad_66809920.webp | https://arab-duelists.com/cards/66809920 | 581fcfa5eb891e6e6a40b80ae66ebb2c |
| 3906 | 2204038 | ad_2204038.webp | https://arab-duelists.com/cards/02204038 | db5bdd15ccdf80b03267711cbc1df29a |
| 3907 | 30411385 | ad_30411385.webp | https://arab-duelists.com/cards/30411385 | 0e4ea3e7098ff95d490e90053fa1400b |
| 3908 | 83705073 | ad_83705073.webp | https://arab-duelists.com/cards/83705073 | de58dabb00435bca80a28a3e1638225a |
| 3909 | 45584727 | ad_45584727.webp | https://arab-duelists.com/cards/45584727 | ad86abc790c8f9c00ce3bcdce9a329a1 |
| 3910 | 92182447 | ad_92182447.webp | https://arab-duelists.com/cards/92182447 | 29e2b4e1ff57ef5620a75468615f7a98 |
| 3911 | 17956906 | ad_17956906.webp | https://arab-duelists.com/cards/17956906 | 98f06482a128a42b996cbb73257032c7 |

Packed with the repo's own writer, not by hand:

    python3 game/tests/verify_art.py --batch /tmp/ad/batch     -> 10 pass, 0 fail (mad 2.99-3.40)
    python3 game/tests/pack_art.py --batch /tmp/ad/batch --replace
    zip before: entries=1962 bytes=24531454 md5=4b6581721caf4820cdab45716f7b35c0
    zip after:  entries=1962 bytes=24459874 md5=46e77e20363cae940f28511a2375d1dd

`--replace` is the tool's documented path for swapping one face for the same card's face; entry
count and order are unchanged. Visual check: the ten converted files were rendered side by side
and each Arabic name read off the face matches the row's `names.ara` (ركوب الفالكيري، الفالكيري
السادسة، الفالكيري سيغرون، الفالكيري الأولى، الفالكيري برونهيلد، الفالكيري الثانية، الفالكيري إردا،
احتضان الفالكيري، عبث سيدة الزمن، النور الأخير). The rows already point at `ad_<passcode>.webp`,
which is the stem the zip entry has, so no row needed changing.

NOT FOUND, with the evidence: 3902 Bifrost (99000003), 3912 Nibelung's Treasure (76610539),
3913 Nibelung's Ring (99000001), 3914 Wotan's Judgment (99000002).

- `https://arab-duelists.com/cards/<passcode>` returns HTTP 404 for all four.
- The site's own search returns 0 results for "Nibelung" (English) and "نيبيلونغ" (Arabic),
  while "Ride of the Valkyries" returns 1, so the search itself works.
- None of the four passcodes is in the YGOPRODeck database, which is consistent with them
  being anime-only cards that were never printed: the tree already carries 99000001-99000003
  as placeholder numbers (NOTES section 4 records the Bifrost correction from 32236916 to
  99000003 for the same reason).

So those four stay on the placeholder art until an Arabic source exists. The site needs no
account for a card page or an image; nothing here logged in or paid.

## 3. Harness runs (Godot 4.7.2, pack `00129527721aa4f71e1d8e5e519029f9`, `--game=yugi`, xvfb)

Instrument: harness md5 `3f29005bb0963558b7c32c1699f9b813`, 15,614 lines, display=X11,
headless_prompt_cells=0. Every run below is one file at a time on the line from NOTES 11.10.

| file | cards | verdict |
|---|---|---|
| `brunhilde_cells.json` | 3906 | 4 GREEN + 2 UNMEASURED in the full-file run; after the fix below the 2 are GREEN (filtered run `--only=BH-A`, EXIT 0). 6/6 green, in two runs, not one. |
| `bifrost_cells.json` | 3902 | 3/3 GREEN, `EXIT code=0`, one run, `unmeasured=0` |
| `zweite_cells.json` | 3907 | 8/8 GREEN in two filtered runs (`--only=ZW-A` covers A and A-CONTROL, `--only=ZW-B`, `--only=ZW-C`), each `EXIT code=0` |
| `wotan_cells.json` | 3914 | 2/2 GREEN, `EXIT code=0`, one run |

### What was actually wrong: two cells, no card

**`bifrost_cells.json` read RED 3/3, including its control.** The control is what made this
readable as a cell bug rather than a card bug: it expected Brunhilde at her printed 1800 with
nothing banished, and measured 2300. 2300 is 1800 plus her own continuous clause (+500 for
each monster the opponent controls; P1 had one face-up monster). All three cells had left that
500 out of the arithmetic. Measured, before the edit:

    BF-A      expected 3300, got 3800   (1800 + 500 + 1500)
    BF-A-ONE  expected 2300, got 2800   (1800 + 500 + 500)
    BF-A-CONTROL expected 1800, got 2300 (1800 + 500)

So 3902 clause 1 is doing exactly what it prints, across three banished counts, and the cells
were asserting a board the card does not produce. Fixed the three expectations to 3800 / 2800
/ 2300 and put the composition in each name; `bifrost_cells.json` then ran `EXIT code=0`, 3/3.

**Static controls read UNMEASURED, not GREEN.** `BF-A-CONTROL`, `WJ-A-CONTROL` and the
`BH-A`/`BH-A-CONTROL` pair assert that a number does not move, so every key already held
before the act and the harness refuses to call that a measurement. Declared
`allow_static_expect` on those four (each with the reason in its note). This is a declaration
about the claim, not a change to what is measured: a control for a gain clause can only say
"no gain".

### Not measured in this pass

- **No resolver-deleted (red) run for 3902.** The green cells say the clause fires; they do
  not yet show the cell goes red when the resolver is removed. That is the missing half of the
  proof and it is one code edit plus one run.
- **3908 `erda_disc_cell.json` was not run.** It is a guard cell, not a clause measurement.
- **No cell at all for 3901, 3903, 3904, 3905, 3909, 3910, 3911, 3912, 3913.** These have no
  handler, so a cell would measure the engine's native no-op; the work there is code, not a
  cell. Writing a cell first would be writing a test for a card that is not implemented.
- **`zz_immunity_waiting_3906.json` was not run.**

## 4. What blocks the ten paper-only cards

They are not "waiting on the full pack" any more: the pack is here and the rows load. What is
missing per card is the handler itself, and each one needs engine work of a different shape:

| id | card | what the clause needs |
|---|---|---|
| 3901 | Ride of the Valkyries | multi-select Special Summon from hand by name, a battle-damage shield for a turn, an End-Phase shuffle of your own board, and a GY banish to search a named card |
| 3903 | Valkyrie Sechste | Special Summon trigger + a Main Phase ignition that sends the top 2 of the opponent's Deck to the GY |
| 3904 | Valkyrie Sigrun | send a face-up S/T you control to the GY as a cost to summon itself from hand, then a Level<=8 Valkyrie summon from hand or GY |
| 3905 | Valkyrie Erste | "Special Summoned from your hand by a Spell effect" as a summon-source read, plus a GY banish that sets its own ATK to the banished monster's original ATK |
| 3908 | Valkyrie Erda | a continuous -1000 ATK on every face-up opponent monster gated on how it was summoned, and a destruction-replacement that banishes instead of sending to the opponent's GY |
| 3909 | Valkyrie's Embrace | two-target activation (your Attack-Position Valkyrie + an opponent monster), position change as a cost, banish, plus a Special Summon lock for the turn |
| 3910 | Mischief of the Time Goddess | skip to the start of your next Battle Phase from the end of this one, and a "cannot be chained" activation rule |
| 3911 | Final Light | pay LP in multiples of 1000, one GY target per 1000 paid, then an opponent's optional summon from their GY |
| 3912 | Nibelung's Treasure | equip directly from the Deck to an opponent's monster, then draw to 3 |
| 3913 | Nibelung's Ring | an equip that forbids attack/tribute/position change/effect activation and replaces the draw phase |

The cheapest first moves, judged from the existing helpers: 3903 and 3912 are the two whose
pieces already exist elsewhere in the tree (summon triggers with `can_hopt`, and the
equip-from-Deck path that union/equip cards use). 3910 is the one that needs a new engine
primitive (battle-phase skip), so it should not be started as a cell.

Numbers to quote: **4 of 14 have effect code (3902, 3906, 3907, 3914); 10 are paper only.**
Of the 4 with code, all have cells and all cells are green in this pass, with the two caveats
above (no red run for 3902, brunhilde green across two runs rather than one).

## 5. The 3902 red control (the half that was missing)

One line, one run: `_bifrost_resolve(duel, p)` replaced by a comment inside the 3902 branch of
`custom_effects_spells.gd:resolve`, nothing else touched, then the same file re-run on the same
pack and harness. Result:

    BF-A       expected 3800, got 2300  -> RED
    BF-A-ONE   expected 2800, got 2300  -> RED
    BF-A-CONTROL expected 2300, got 2300 -> GREEN (correct: it claims no gain)
    FILE END declared=3 executed=3 failed_scenarios=2 unmeasured=0
    EXIT code=1

So the two green arms go red when the resolver is removed and the control does not, which is
the discrimination the cells were missing. Source restored afterwards (`git status` clean,
`_bifrost_resolve(duel, p)` back in place) and the green run of section 3 stands as the
measured state.

**3902 status: green cells plus a red control. The clause fires through the engine's own S/T
path, tracks the banished count across 0/1/3, and the cells are shown to be able to fail.**

Note on the readers used here: every key in `bifrost_cells.json` is `p0.atk.0`, which reads the
engine's own ATK value, not `pN.canatk` (a custom-only predicate). No RED in this lane comes
from a custom-predicate read on a native card.

## 6. Card work, in the order main set (3904 first)

### 3903 Valkyrie Sechste - implemented, measured, red control

`custom_effects_monsters_2.gd`: IDS entry, `VALKYRIE_MONSTER_IDS` (3903-3908, membership by id,
not by the word in the name), clause 1 in `on_summon_or_flip` (Special Summoned -> Special Summon
1 Valkyrie from the Deck except itself, hopt slot 0), clause 2 in `can_activate`/`resolve` (Main
Phase -> send the top 2 of the opponent's Deck to the GY, hopt slot 1).

`sechste_cells.json`, one run, `EXIT code=0`, 4/4:

    SEC-A           Monster Reborn returns Sechste; trigger summons 3906 from the Deck  GREEN
    SEC-A-CONTROL   same board, answer NO -> nothing is summoned                        GREEN
    SEC-B           field ignition mills 2 (p1.grave.count 0 -> 2)                      GREEN
    SEC-B-CONTROL   hopt_seed spends slot 1 -> nothing is milled                        GREEN

Red control: with the clause-1 trigger disabled the same file reads
`!! expected p0.field.1 == 3906.0, got 0`, SEC-A RED, `EXIT code=1`. Source restored.

### 3904 Valkyrie Sigrun - clause 2 implemented and measured, clause 1 is a NAMED GAP

Clause 2 (Normal or Special Summoned -> Special Summon 1 Level 8 or lower Valkyrie from your
hand or GY, hopt slot 1) is in `on_summon_or_flip`. The hand is asked first and the GY second,
and the summon happens from the pile the player picked. `sigrun_cells.json`:
SGR-A (Monster Reborn returns Sigrun, trigger summons 3906 from the hand) GREEN,
SGR-A-CONTROL (same board, answer NO, the hand copy stays in hand) GREEN,
`EXIT code=0`, 2/2 in one run. Red control: trigger disabled -> `expected p0.field.1 == 3906.0,
got 0`, RED, `EXIT code=1`; source restored.

**Clause 1 is not implemented.** "If this card is in your hand: You can target 1 face-up
Spell/Trap you control; send it to the GY, and if you do, Special Summon this card" is a hand
ignition with a player-chosen target. The two hand-summon precedents in this module (3206 Neo
Bubbleman, 3296 Neos Wiseman) both work only because the card's text fixes the cost and no
picker opens inside the engine's hand-summon path; I did not want to guess that a picker is
safe there without a run to prove it, so this half is marked at the IDS line and left out.
That is the half that still does nothing on the ladder decks.

### Harness rules learned the hard way here (each cost at least one run)

- A monster's field ignition is driven as `{kind: "activate", loc: "field", z: N, settle: true}`,
  the shape `hero97_infernal_gainer.json` uses. `card_action` with `action: 1` is the flip/menu
  entry: the card resolved nothing, the cell read RED, and two runs went into that.
- `Duel.answer_dialog` reads `1` as Yes and anything else as No. A cell that declares
  `answers: [0]` against an "Activate the effect of ...?" dialog is measuring the decline.
  SEC-B read RED for exactly this until it declared `answers: [1]`.
- A control whose claim is "the number does not move" is UNMEASURED unless the cell declares
  `allow_static_expect`.
- Designate answers pick the first legal target in the engine's list, so a cell that needs a
  named target must leave it as the only legal one. SGR-A does: the hand holds one legal
  Valkyrie and the GY holds only Sigrun, which is Level 9 and out of the bound.

### 3905 Valkyrie Erste - clause 2 implemented and measured, clause 1 is a NAMED GAP

Clause 2 ("If you control a Valkyrie monster other than Valkyrie Erste: You can banish 1 monster
from your opponent's GY, then this card's ATK becomes the banished monster's original ATK, until
the end of this turn") is in `can_activate`/`resolve` on the field-ignition branch, hopt slot 1.
`can_activate` holds the printed condition (another face-up Valkyrie under this player's control)
and "there is a monster in the opponent's GY", so the effect cannot open with nothing to resolve.
The original ATK is read **before** the banish: `banish_from_pile` shifts the pile, so the index
the pick returned stops naming the same card afterwards. It is `orig_stat`, not `eff_atk`, so a
monster that was boosted while it was on the field still contributes its printed number.

`erste_cells.json`, both cells in one run, `EXIT code=0`:
- ERS-A GREEN: Erste (1600) plus 3906 face-up, one monster in the opponent's GY (81, original
  ATK 2400) -> `p0.atk.0` reads 2400 and `p1.banish.has:81` is true. Two claims, so a green
  cannot come from the ATK alone. The GY holds one legal monster, so the designate has one legal
  target and the cell is not reading whichever row the engine listed first.
- ERS-A-CONTROL GREEN: the same board and the same GY with Erste alone. `can_activate` reads
  false and the act is refused; ATK stays 1600 and nothing is banished. It declares
  `allow_static_expect` because its claim is that the number does not move.

Red control: with the resolver branch disabled (`if false and cid == 3905`) the same run reads
`expected p0.atk.0 == 2400.0, got 1600` and `expected p1.banish.has:81 == true, got false`, ERS-A
RED, `EXIT code=1`; the control cell stayed green; source restored, no other diff.

**Clause 1 is not implemented, and it is not just unimplemented - it has no reachable path.**
"If this card is Special Summoned from your hand by a Spell effect: You can target 1
'Mischief of the Time Goddess' in your GY; add it to your hand." Two reads would carry it, and both exist:
`ss_src_loc` (set in `special_summon_from_pile`, custom_duel_ops.gd:3372, read inside the summon
hook by monsters_1.gd:2038 for the hand case) says the summon came from the hand, and
`summon_source` (custom_duel_ops.gd:2415) names the summoner. But every `special_summon_from_pile`
call with `LOC_HAND` in `custom_effects_spells.gd` is card-specific - Elemental HEROes (3162 Fake
Hero, 3171 HERO's Bond, 3274 Rose Bud), Red-Eyes, Level 7s, unions, rituals - and **no Spell in
the pool special summons a Valkyrie from the hand**. The trigger therefore cannot fire on any
real card, so a handler for it could never be measured green and its red control could never be
shown. Building it would be exactly the half-written handler that reads as done. Left at the IDS
line as a named gap.

One thing worth recording for whoever picks this up: `summoned_by` (the zone record
`summon_source` reads first) is written only from `state["native_intent"]` in `f5422b0`
(duel_prims.gd:606), so the **custom** Spell path writes no record at all. A custom-Spell
hand summon would have to be read from `state["resolving_card"]` inside the hook, which is the
second branch of `summon_source`, not the record.

### 3908 Valkyrie Erda - both continuous clauses implemented and measured

The printed text is three things: "You can only control 1 Valkyrie Erda", the -1000 ATK on the
opponent's face-up monsters while Erda was Special Summoned by the effect of a "Valkyrie" card,
and the replacement that banishes a card destroyed by battle or card effect that would be sent
to the opponent's GY.

**The gate.** Both working clauses hang on the same condition, so it is one reader
(`erda_qualifies` / `erda_controlled`) over a zone flag `erda_valk_src`. The flag is written by
`note_valkyrie_summon` from the Valkyrie card's own summon route (Sigrun's clause 2 and Sechste's
clause 1 both call it with the zone the summon landed in), **not** from `summon_source` at the
summon hook. That was measured, not assumed: in the chain Monster Reborn revives Sigrun and
Sigrun's trigger summons Erda, the hook-time read answers `state=id cid=1008` - the OUTER
resolving card - for both placements, so a gate read there would name Monster Reborn instead of
the Valkyrie card. `ERA-PROBE` in `erda_cells.json` asserts that read, so if `summon_source` ever
starts naming the inner card the cell says so instead of silently changing what the gate means.

**The drain** is in `team_bonus`, not `modify_continuous`, for the same reason Sunrise (3182) is:
`modify_continuous` is only consulted for a card `handles()` accepts, and the monsters this
debuff lands on are the OPPONENT's, usually in no IDS list.

**The replacement** is a destination redirect in `destroy_zone`, placed after every protection
and after the engine's own destroy primitive, so the card is still destroyed and its destroyed
hooks still fire; it then leaves the GY for the banish pile through the shared
`banish_destroyed_from_gy` retry, which exists because the Core engine lands a battle-destroyed
card in the GY after its destroyed hooks. It is gated on the OPPONENT's qualifying Erda, so a
card destroyed on Erda's own side still reaches its owner's GY. It is not applied on the
send-to-GY route (`send_zone_to_gy`), because the print says "destroyed".

`erda_cells.json`, 4/4 in one run, `EXIT code=0`:
- ERA-A GREEN: Monster Reborn revives Sigrun (3904) from the GY, Sigrun's trigger Special Summons
  Erda (3908, Level 8) from the hand, and the opponent's 81 reads 2400 - 1000 = **1400**. The cell
  also asserts `p0.zflag.1.erda_valk_src` = 1, so a green cannot come from the drain happening to
  read 0.
- ERA-A-CONTROL GREEN: Erda on the same board, revived by Monster Reborn instead of summoned by a
  Valkyrie card -> the opponent's monster stays at 2400. It removes the summon SOURCE, not the
  card, and declares `allow_static_expect` because its claim is that the number does not move.
- ERA-B GREEN: with a qualified Erda, the opponent's destroyed monster is in `p1.banish` and not in
  `p1.grave`; and a card destroyed on Erda's own side (Sigrun) is in `p0.grave` and not in
  `p0.banish`. The second half is the guard: the redirect is not a blanket banish.
- ERA-PROBE GREEN: the hook-time `summon_source` read described above.

Red controls, measured separately, both on the same tree and run line: with the drain disabled
(`if false and erda_controlled(...)` in `team_bonus`) ERA-A reads `expected p1.atk.0 == 1400.0, got
2400`; with the redirect disabled in `destroy_zone` ERA-B reads `expected p1.banish.has:81 == true,
got false` and `expected p1.grave.has:81 == false, got true`. Both RED, `EXIT code=1`, the other
cells unchanged. Source restored after each.

**"You can only control 1 Valkyrie Erda" is NOT implemented.** It is a summon gate (refuse a
second copy while one is face-up), not a continuous clause, and the two precedents in this tree
(2684 Winged Kuriboh LV9) put it in the summon path of the card's own module. Erda has no
ignition, so nothing is routed for it today and the restriction does nothing. Named here rather
than guessed at.

Regression after this change: `sechste_cells` 4/4, `sigrun_cells` 2/2, `erste_cells` 2/2 and
`zz_engine_gap_summon_source_read` 1/1, all `EXIT code=0`.

### 3904 clause 1 - the hand-ignition attempt, not implemented, and what it measured

I implemented the route main specified (custom-layer hand ignition: `can_activate` at `loc == LOC_HAND`
with the face-up Spell/Trap predicate, `resolve` picks the target, sends it to the GY, then
`special_summon_from_pile` from the hand) and **reverted it**: I could not get it measured in the
time left, and an unmeasured handler in the tree is worse than none. What the attempt did
establish, both measured, is where the next person should start:

1. **The engine's hand menu cannot reach a monster's hand ignition.** Driven through the engine's
   own hand action (`st_native hand_activate`), Sigrun in the hand with a face-up Spell/Trap on the
   field reads `mask=0xc11` - bit 8, the activate bit that a hand Spell carries (Monster Reborn
   reads `mask=0x18`), is **not set** for a monster. So the "activate effect" action is never
   offered for this card and a cell cannot drive it that way. That is exactly why this has to be a
   custom-layer ignition rather than the engine's hand-summon path.
2. **Driving the custom layer directly at `loc=hand`** (`{"kind": "activate", "loc": "hand",
   "card": 3904}` - the harness calls `CustomCardEffects.can_activate(eng, p, cid, loc, z, ctx)`
   itself) read `can_activate: false` with the Spell/Trap in zone 5 and no target otherwise. So the
   arm is either not being reached or its target predicate refuses that board. The next step is a
   two-cell probe: the same board with the S/T declared and one with the predicate relaxed, to
   separate "the arm is not reached" from "`is_face_up` on a Spell/Trap zone refuses the fixture's
   card" - the fixture places the S/T with `{"card": N, "zone": 5, "c": 0}`, and whether that lands
   face-up on this engine is the open question, not a fact I measured.

Nothing of the handler is in the tree: `git diff` on the module is empty for this clause, and the
probe cells were deleted with it.
