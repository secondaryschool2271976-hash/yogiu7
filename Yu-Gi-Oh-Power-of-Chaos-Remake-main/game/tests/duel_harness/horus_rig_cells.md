# Horus batch: real-scene rig cells

The harness cells in `horus_batch.json` call `can_activate` directly, so they cannot see whether the
click path that reaches that code is wired. These cells do: a real duel scene, a real X11 click.

Tool: `tests/duel_harness/scene_rig.gd` (Test-screen duel, real pointer through xdotool under xvfb,
screenshots are the rendered viewport). Verbs used here: `state`, `loc P LOC I` (click a pile slot),
`actions` (read the pile action menu), `shot`.

Read-out: the pile action mask at `0xa1340a`. Bit 3 is the Activate option: `mobile_pointer._extract_actions`
maps bit n to action n+1 and `_action_name(4)` is "Activate" / "تفعيل". A real click on your own Graveyard
sets it only when `duel_port_f.gd:_m_gy_act_pick(0)` finds an eligible card, which is gated by `GY_ACT_IDS`.

## RIG-GY: Graveyard activation menu (Yugi engine, offline, player 0)

Setup for every cell: game yugi, P0 hand `[81]`, King's Sarcophagus (3400) face-up at zone 5 unless the
field column says none, the listed card in P0's Graveyard, P1 nothing. Click at `DuelGeometry.location(0,14,0)`
= (760, 360), then `actions`.

| cell | GY card | field | mask | Activate offered | verdict |
|---|---|---|---|---|---|
| RIG-GY-1 | Imsety 3401 | KS 3400 | 0x8 | yes | green |
| RIG-GY-2 | Hapi 3402 | KS 3400 | 0x8 | yes | green |
| RIG-GY-3 | Duamutef 3403 | KS 3400 | 0x8 | yes | green |
| RIG-GY-4 | Qebehsenuef 3404 | KS 3400 | 0x8 | yes | green |
| RIG-GY-5 | Exxod 3405 | KS 3400 | 0x8 | yes | green |
| RIG-GY-6 | Hapi 3402 | none | 0x0 | no | green |
| RIG-GY-7 | Ra's Disciple 3406 (not in GY_ACT_IDS) | KS 3400 | 0x0 | no | green |

RIG-GY-6 and -7 are the controls that keep the cell from passing on "any GY card offers Activate".
Screenshots: `gy_positive.png` (Hapi, mask 0x8, the Activate tab is drawn at the Graveyard edge) and
`gy_negative_mut.png` (same setup with the mutation below, no tab).

### Mutation (red first)
Delete `3402` from `duel_port_f.gd:82` `GY_ACT_IDS`. RIG-GY-2 then reads mask 0x0 (was 0x8) and the
Activate tab is gone from the screenshot. Restored with `git checkout --`; the constant is back to
`[2507, 2625, 2650, 2653, 2658, 3138, 3139, 3181, 3401, 3402, 3403, 3404, 3405]`.

### Not covered yet
Joey's own list (`joey_port_w.gd`) and the online/hot-seat path: the same click cell has to be repeated
for the Joey engine before this wiring can be called covered in all three modes.
