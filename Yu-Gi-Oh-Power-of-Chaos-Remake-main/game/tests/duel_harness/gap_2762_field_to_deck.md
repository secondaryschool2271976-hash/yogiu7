# Instrument gap: 2762 Serpentine Princess has no cell, and why

2762's trigger is "returned from the field to the Deck" (`custom_effects_monsters_1.gd:2826-2829`): it fires only
when 2762 is no longer on the field AND `find_pile_index_by_id(DECK, 2762) >= 0`.

The harness cannot produce that state. The `bounce` act kind calls `CustomDuelOps.bounce_zone`, which returns the
monster to the HAND (`f54e420(p, z, 0)`; the Spring of Rebirth comment in the same function says "vuelve a la mano"),
so a bounced 2762 is never in the deck and the trigger cannot fire. Measured 2026-12-07 by reading both functions;
no run was spent on it.

The cell is ready to write the moment a field-to-deck route exists:

    field:      [[{"card": 2762, "zone": 0, "c": 0}], []]
    deck_top:   [[2555, 2614], []]        # 2555 Avian (Lv3, legal) beside 2614 Millennium-Eyes Restrict
    act:        the field-to-deck route on zone 0
    expect:     the legal Lv3 monster is on the field and 2614 is still in the deck

2614 Millennium-Eyes Restrict is the trap for the guard: it is a Fusion and its level is 1, so it passes a
level-only filter and only `not is_extra_deck_monster` keeps it out. 2555 is the legal card that must be the one
summoned. With the guard removed the cell must summon 2614 or nothing, which is what makes it a measurement.

This is an instrument gap, not a card finding. Do not substitute a different trigger card to get a green.
