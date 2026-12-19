# ui_driver rig

Drive the real duel UI from a step list:
`godot --path game res://tests/ui_driver/ui_driver.tscn -- --data=<data folder> --ui=<steps.json> --shots=<dir>`

Steps and helpers live in `ui_driver.gd`. Probes print one line each and exit non-zero on a FAIL.

## Card ids: two spaces, and they are not interchangeable

- `index` is the card's position in the pool (cards.json row order). Nothing in the runtime looks a card up by it.
- `internal_id` is the card's identity: `CardDB.by_id()`, the hand/field pin lists (`hand_p`, `field_p`), the Arabic translation keys, and the id carried by a hover hit are all `internal_id`.
- So `CardDB.by_id(620)` is not "the card at index 620". Toon Summoned Skull is `internal_id` 728 / `index` 620; asking for 620 returns a different card with a much shorter description, which reads like a truncation bug and is not one.
- `hand_p` takes `internal_id` values. The board does not always honour a pin - read the id the hover actually hit instead of assuming the pin landed.
- `detail_probe(s)` prints the preview id, its `internal_id`, the description length through `by_id` and through the pool row, and the label length, so both spaces are visible in one line.

## LIMITATION: the board does not hold still for you (measured 2026-12-19)

A probe that needs the board to be waiting for the player (`_waiting_for_player()` true) cannot assume
it will still be waiting a moment later. Measured with the driver sending NO mouse input at all - no
move, no click, the same deck as every other run:

- first waiting frame: `running=false waiting=true phase=2`
- thirty frames later, pointer never moved: `running=true waiting=false phase=3`

So the duel advances by itself inside about half a second, and it is the board, not this driver feeding
it a default action. Consequence for this rig: any probe that measures a press "while the board waits"
is measuring a window that closes on its own, and a press placed a few frames late lands in phase 3
where the engine offers the card no actions. Read the state at the moment of the press, not at the
moment you asked for it. This is a limitation of the rig, not a finding about the game.
