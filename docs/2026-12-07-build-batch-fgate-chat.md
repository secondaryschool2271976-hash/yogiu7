# Build batch 2026-12-07: Fusion Gate Activate, chat quick cell, xvfb online pair

Landed on `build-100`, which is now past the `.112` cut at `4de09a38`. This is a new batch, not a rebuild of `.112`.

| commit | what | reaches the APK |
| --- | --- | --- |
| `816145f2` | Fusion Gate, Core: the Gate itself offers Activate when a fusion is available | yes |
| `c297f30a` | tests: quick-chat cell | no (`game/tests/` is outside the release allowlist) |
| `a944a315` | tests: `run_online_pair.sh` uses `xvfb-run` instead of `--headless` | no (test tooling) |

`816145f2` touches one production file, `game/duel/core/duel_port_m.gd`, +12/-1, inside `f5710d0`'s `loc == 10` branch. It ORs `8` into the mask when the card is `0x60b` (Fusion Gate, 1547), the phase is main1 or main2, and the same recipe test the Fusion pile runs (`f401ad0(0x60b)` + `f552e00`) says a fusion exists. No `0x119` line and no other hunk came with it.

The full lane patch (production plus the three cells) is `bb65e4e1` on `fgate-b94-measured`. It applied cleanly on `ec8a97fa`; the retracted Mystical Sheep patch (`0002`) is not needed for it and is still absent from both branches.

## Measured on the build-100 tip

Harness `md5 29cbf85adef1d52da4d2b91f4649fa50`, `display=X11`, `headless_prompt_cells=0`, game id yugi only.

| fixture | cells | asserted | failed |
| --- | --- | --- | --- |
| `fusion_gate_mask.json` | 4 | 7 | 0 |
| `fgate_gate_activate.json` | 3 | 8 | 0 |
| `fgate_player_route.json` | 6 | 17 | 0 |

13 cells, 32 assertions, 0 failed. The control cell `fg_CONTROL_expects_1111` failed its false expectation as intended.

Unproven: Kaiba, Joey, Online and the Test screen are unmeasured for this change. Nothing in this batch should be described as working there.

## Known red, measured on both tips

`core_regression.json` cells `AD5 effect` and `AD7 effect` are RED with a PUMP GAP on the custom prompt "Choose a card". They are RED identically on the pristine `.112` tip `4de09a38`, so this batch did not cause them.

## The click reds were the cells, and the corrected cells are green here

The first run of these cells in this rig failed: `chat_quick` 13 checks 6 failed, `hover_press` 6 checks 5 failed. The fault was
in the cells, not in the product: they placed clicks at canvas coordinates and fired them with `Input.parse_input_event`, while
`project.godot` stretches an 800x600 canvas into a 1200x900 window, so on any box not forced to 800x600 the click lands outside
the button. `7462d036` followed by `b6709576` on build-100 convert the click through
`get_viewport().get_final_transform()` and `push_input`.

Measured on `b6709576`, same rig, no size flags: `hover_press` 6/6, `chat_quick` 13/13, `chat_refusal` 15/15, `chat_flush`
12/12, `chat_retry` 11/11. The same rig had produced `hover_press` 5/6 and `chat_quick` 6/13 before the fix.

`0dad3d4a` applies the same conversion inside the synthetic-click helpers (`ui_driver.gd`, `ui_walk.gd`, `ui_kitab.gd`,
`ui_ritual.gd`, `autoshot.gd`) and prints `CLICK canvas=(x,y) window=(x,y)`. No cell has proven it yet: the lanes that own those
cells have not re-run them, and if any of those re-runs comes back red the patch is reverted, not patched around.
