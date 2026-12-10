# Rig notes: facts that cost a run to learn

Five things about driving this duel harness from a scene driver. Each one silently invalidated a
measurement before it was written down.

## 1. Run at native 800x600, or the click path is untestable

The motion path records `_pointer_pos` in VIEWPORT coordinates; the button path records it in CANVAS
coordinates. They only agree when `get_final_transform()` is identity.

`project.godot` sets an 800x600 viewport with `canvas_items` stretch, so any xvfb screen that is not
800x600 gives a non-identity transform (1.28 at 1024x768 was measured), and
`_pointer_pos == _ph_seen_pos` at `normal_duel.gd:586` can never hold. A real click then pairs and a
probe-driven press does not, which looks like an engine bug and is not one.

    xvfb-run -a -s "-screen 0 800x600x24" <godot> --path . --resolution 800x600 res://tests/duel_harness/<driver>.tscn -- --data=<dir> ...

**Check it in the run, not in the config:** print the phase plate in both spaces. Equal means identity:

    EPPLATE game=(216.0, 468.0) window=(216.0, 468.0)

## 2. The opts shape, including a card on the OPPONENT's field

The driver reads a scenario JSON:

    {"game":"yugi","first":0,"hand_p":[2503],"field_p":[],"field_o":[{"card":2503,"zone":0}]}

`hand_p` is your hand, `field_p` your field, `field_o` the opponent's. Applied through
`duel_scenario.gd:201` -> `duel.apply_scenario({hands, top, field, grave, lp})`. There is no ATK or
DEF field: stats come from the run (see 3).

Both `inventory.json` in the data dir and `<game>/file/starter_deck.json` + `rival_deck.json` must be
present, or the duel starts with lp=0 and empty hands.

## 3. set_stat_val's `until_ep` expires on the turn NUMBER, which is shared

    CustomDuelOps.set_stat_val(duel, p, z, atk, def, until_ep)   # custom_duel_ops.gd:1651

`until_ep=true` stamps the expiry with `turn_number(duel)`. The turn number is the same through both
players' turns, so a stat set during your turn with `until_ep=true` is already expired when the
opponent reaches their battle phase - the boost silently disappears and a cell reads as "the effect
did nothing". Use `until_ep=false` for anything that must survive into the other player's turn, and
print the readback before relying on it:

    GODATK set p1 z0 to 1500 readback eff_atk=1500 can_attack=false

## 4. A partial data dir makes the pictures wrong while the numbers stay right

The duel data is a user import on every device: no APK ships it (`README.es.md:81`, `paths.gd:48-90`).
A data dir with the decks and bins but without the art renders a board with missing cards, missing
life/detail/font assets and a missing field. The numbers read from memory are still valid; the
screenshot is not a faithful render of the product.

State it in every report: which files were present, how many the scene asked for and did not find
(the count appears in the run's warnings), and which assets in the shot are real. Do not quote such a
run as "the board renders".

## 5. A condition that is already true before the act cannot detect the act

Three cells died on this shape: "back on P0" was true at frame 0 on a board that starts on P0 (the
loop exited immediately), and a flag that only the opponent's turn writes read 0 during your own
turn. Before trusting a stop condition or an arm, ask what it reads when nothing has happened yet,
and prefer a positive arm in the same run (a plain card beside the special one) over a remembered
baseline.

## 6. A Fusion Monster moved out of the main deck lands in the EXTRA DECK, by card type (2026-12-10)

A cell that puts a Fusion Monster on the field by moving it deck -> hand and Special Summoning it
from there never gets the card: `move_pile_card(deck, LOC_HAND)` on a Fusion returns and the card
appears at LOC_FUSION (12), because the engine puts a card in its own pile by type. Measured on
1b02ea0c, one deck built with all of them:

| card | deck -> hand lands at |
| --- | --- |
| 3211 Magma Neos | LOC_FUSION 12 |
| 3221 Storm Neos | LOC_FUSION 12 |
| 3268 Nebula Neos | LOC_FUSION 12 |
| 2501 Obelisk the Tormentor | LOC_HAND 11 |
| 2561 Elemental HERO Neos | LOC_HAND 11 |

3264 Cosmo Neos is the positive control and it never moved at all: it was already at LOC_FUSION 12
when the deck was built, so the engine enforces the pile rather than the fixture redirecting it.

The fixture that matches play: look in LOC_HAND first and LOC_FUSION second, and Special Summon
from wherever the card actually is, with `ignore_conditions` - a Fusion cannot be Special Summoned
from the Extra Deck by its own rules and this is a placement, not a summon. Both probes that
needed it are `neospace_3292_ep_waiver_probe.gd` (arm 3 prints the pile) and the throwaway
diagnostic this note replaces.

Consequence for the data question: a Fusion Monster in a main deck is a fixture's doing, not a
pack-data defect, and no Fusion can sit in the main deck in play. What is measured here is the
engine's redirect on three Neos Fusions plus one that never left the Extra Deck - not all 891 pack
rows against a pile column.
