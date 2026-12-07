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

## Not reproducible here

`chat_quick_cell` reports 13 checks, 6 failed, on the new tip and identically on the pristine `.112` tip with the same cell source. In the same rig `hover_press` fails 5 of 6, at any resolution and with the window focused or not. The chat cell's own screenshot after the click shows the panel with its chips, an empty conversation and no toast, so the synthetic clicks never reached the buttons. Read the cell's green as unconfirmed in this rig; the failures are in the click path, not in the chat code this batch touched.
