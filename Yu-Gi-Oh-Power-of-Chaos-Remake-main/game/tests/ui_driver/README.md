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
