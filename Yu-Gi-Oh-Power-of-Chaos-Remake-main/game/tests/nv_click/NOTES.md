# nv_click: does a real player click change the field art? (Necrovalley 2846)

One question, one instrument, and the answer it produced on 13 Dec 2026.

## What it measures

The card is activated by a click that comes from outside the process, and the two values the
field-art widget itself reads are printed every frame:

- the terrain nibble at `0xa133ec` (`duel.m.u16(0xa133ec) & 15`)
- `DuelFieldVisual.current_terrain`, `.target_terrain`, `.previous_terrain`
- `CustomDuelOps.custom_art_code(duel)` and the field sprite's own texture file name
- the hand as the screen draws it (`table.hand[0]`), so the click can be aimed and checked

The rig clicks nothing and writes none of those values. It also saves a PNG every N frames and on
every change of that state, so the frame before and the frame after a change both exist.

## Run it

    xvfb-run -a -s "-screen 0 1280x900x24" <godot 4.7.2> --path game \
        res://tests/nv_click/nv_click_probe.tscn \
        -- --data=<data dir> --storage=<storage dir> --shots=<png dir> [--every=N]

Then drive the click from the same X server, never from inside the process:

    W=$(DISPLAY=<dpy> xdotool search --onlyvisible --name "Yu-Gi" | head -1)
    DISPLAY=<dpy> xdotool mousemove --window $W 519 833   # hand slot 0 with a 6-card hand
    DISPLAY=<dpy> xdotool click 1

**Calibrate the pointer before pressing.** The window and the canvas are not the same rectangle:
on the 13 Dec run the window was 1200x900 with the 800x600 canvas letterboxed 40 px in, so
`canvas = (window_px - (40,0)) / 1.5`. Read `_pointer_pos` back out of the NVX lines and confirm
it is where you meant to point. Then confirm `_hover_card` reads the slot you meant to press
(`p/loc/index`, loc 11 = hand) before the click. A click aimed from arithmetic alone is a guess;
one aimed after the process reports the hover is a click.

## Result on 07da18caa57d7075279edf79250b4d076ffe9aba (Godot 4.7.2, pack card_id.bin md5 00129527721aa4f71e1d8e5e519029f9)

| frame | what |
| --- | --- |
| 650-665 | idle, waiting for the player: nibble 0, current_terrain 0, art 0, zone 10 empty, hand [2846, 1, 21, 47, 81, 1005] |
| 665 -> 670 | the XTEST click lands (pointer read back at canvas 319.33,555.33 over hand slot 0) |
| 670 | 2846 has left the hand |
| 676 | nibble 6, art code 1, target_terrain 22, zone 10 = 2846 |
| 679 | field sprite texture = fie_custom_2846.jpg |
| 706 | current_terrain 0 -> 22, the widget applies it (81-frame wipe) |
| 730 | busy false, wipe finished |

Pixels, not just the byte: mean absolute difference over the board region (canvas
230,60-790,500) is 46.17 per channel between the frame before the press and the settled frame
after it. The playfield goes from the normal green marble board to the Necrovalley canyon art.

So on this tree a player click does change the field, and the ops-placed measurement of 10 Dec
(terrain 0 -> 22, art 0 -> 1) was not hiding a broken activation route.

## Where the refresh actually comes from (checked against this tree, not recalled)

`refresh_field_terrain` is called in exactly two places outside tests:

- `duel/core/custom_card_effects.gd:1048`, inside `on_continuous_enforce`
- `duel/core/custom_effects_spells.gd:1273`, the Seal of Orichalcos arm only

The definition is `duel/core/custom_duel_ops.gd:3082`. There is **no 2846-specific activation
call**: the click puts the card in zone 10 and the enforce loop refreshes the terrain on the next
engine step. So "which call site does the click miss" is not a question this card can answer,
because there is only one route and the click takes it.

## What this rig does NOT cover - carry this with any claim made from it

1. **The duel is put in position, not played to.** The board comes from the product's own dev
   hook (`Game.card_test_scenario` -> `DuelScenario.from_dict`: five-card hand led by 2846, p0 to
   move), and the scene is `normal_duel.gd` mounted by a test rig rather than walked to through
   boot -> title -> duel. The click path, the engine, the widget and the input are the product's;
   the board setup and the readout are the rig's.
2. **The phone path is not exercised at all.** A touch press reaches the duel through
   `mobile_pointer`, not through `_input`'s `0x200` press bit, and nothing here says anything
   about it. Any phone-path claim needs this rig extended or a real device.
3. **One box.** Linux under Xvfb, 800x600 canvas in a 1200x900 window. A pixel claim from here is
   a claim about this renderer.
4. **One card.** 2846 is the first row of `CUSTOM_ART_IDS` (art code 1). Art codes 2-16 and the
   terrain-only entries of `CUSTOM_FIELD_TERRAIN` were not measured here.
5. Reversion (the field spell leaving and the art going back) was not measured. That is the
   second gap the coverage census names and it is still open.
