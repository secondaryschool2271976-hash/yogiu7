# drawn_faces: what the BOARD draws, against what the model holds

The pile cell compares table cells. This one compares the picture: it drives the product's
replay_viewer, and every frame it collects the card textures the viewer has actually put on
screen, maps each back to a card id by identity against CardDB.card_texture, and asks two
questions the ruling needs:

- drawn_missing: a frame where the board draws a card face the model no longer holds anywhere
  (field zones, GY/banish/deck piles). The wrong card's face in a zone is the defect.
- leftover_after_effect: a card face still drawn once nothing is active or pending - the
  "sprite is never freed" candidate, which a texture comparison alone cannot see.
- zone_sprite_bad: frames where the number of card faces over the measured zone is not the
  number the model holds there. A blank zone while an animation owns it is cosmetic and counts
  here as 0 only after the card is placed.

## Run it - and it needs a renderer

    xvfb-run -a -s "-screen 0 1280x800x24" godot --path game res://tests/drawn_faces/drawn_faces.tscn

Under `--headless` the viewer creates its sprites but assigns no card textures: 20 sprites, one
textured (a gradient), no faces. A headless run of this cell reports zeros because it drew
nothing, which is why the renderer is part of the command and not a convenience.

## Measured on 87df8fe7, 60 frames per row

    gy_revive          drawn_missing 0   leftover_after_effect 0   zone_sprite_bad 9   drawn [2502, 2503]
    deck_by_id         drawn_missing 0   leftover_after_effect 0   zone_sprite_bad 9   drawn [2502, 2501]
    place_then_detach  drawn_missing 0   leftover_after_effect 0   zone_sprite_bad 0   drawn [2502, 2501]

The 9 is frames 0-8 of each row: the zone is empty while the summon is in flight, then exactly
one face appears and it is the card the model holds there (2503 in gy_revive, 2502 in deck_by_id).
In deck_by_id the destroyed card 2501 is still drawn, but the model holds it in the GY pile, so
it is not a ghost.

## place_then_detach: the row's own candidate, and it is half true

The candidate says the zone stays marked when the DESTROY's detach lands after the REPLACEMENT's
place for the same zone, and that a lingering key switches off the idle resync. Driven in that
order (special place for zone 0, then field_detach for zone 0) over 120 frames:

    FINAL zone_sprite_holds_model=true  detached_has_zone=true  resync_max_ticks=0

So both halves of the mechanism are real - the key stays set for all 120 frames and the resync's
mismatch counter never leaves 0, because it will not run while table.detached is non-empty - and the
visible defect is NOT: the zone still draws the model's card, because the place already put the
object there and the detach deliberately does not touch the table.

That makes it a dormant defect rather than the reported one: while that key is stuck, any later
mismatch in that zone goes unrepaired for good. Worth its own row; not this one.

## What it does not cover

- Whether a card is drawn in the RIGHT PLACE. It counts faces over the zone by distance to the
  presentation's own zone centre; a face drawn elsewhere is counted as "not over the zone" and
  never as a ghost.
- Whether the face is correct in colour, scale or orientation - only that the texture is the
  model's card's texture.
- Anything about the engine: no Duel.create, so no real duel and no command stream.
