# Headless duel harness (dev tool)

Runs card effect code against a real duel state without a phone or UI. Lives in `tests/`, which
`export_presets.cfg` already excludes from the APK. It needs the original game data on disk; that data
is never committed.

## Run

```
godot --headless --path game res://tests/duel_harness/duel_harness.tscn -- \
    --data=/path/to/data \
    --scenarios=res://tests/duel_harness/redeyes.json \
    [--only=<text in scenario name>] [--game=yugi|joey]
```

`--data` is the folder that holds `common/bin/card_id.bin`, `card_intid.bin`, `card_prop.bin`,
`card_pack.bin` and `common/duel/yugi_image.bin` (in the bundled pack these live under `res://data/`).
Exit code is 1 if any `expect` check fails.

## Scenario JSON

`hand`, `grave`, `deck_top`, `banish`, `fusion`: `[[player0 cards], [player1 cards]]`.
`field`: `[[{"card":..,"zone":0,"c":0}], []]` (zone 0-4 monsters, 5-9 spells/traps, 10 field; `c` as in DuelScenario).
Cards are numeric internal ids or the English name of an extra card (ids 2500+). Original cards need ids.
`act`: `{"p":0,"card":..,"loc":"hand|field|st|grave|deck|banish","z":..,"kind":"activate|special_summon","ctx":{}}`.
`expect_can`: expected result of `can_activate` (or `can_special_summon`).
`expect`: queries such as `p1.lp`, `p0.field.0` (card id in zone), `p0.grave.has:81`, `p0.hand.count`.
Duels start in Main Phase 1, turn 1; override with `"phase"`.

## What it covers

- `CustomCardEffects.can_activate`, `resolve_chain_link`, `can_special_summon`, `special_summon` on the Core engine,
  with real card tables, hands, field, GY, banish, LP, once-per-turn flags.
- The state after resolution (piles, zones, LP).

## What it does not cover

- The engine's own activation flow: chain building, chain responses, timing windows, triggers firing from real
  summons or battles, UI prompts and animations. Optional prompts are auto-answered by the Core engine.
- The activated card itself is not moved to the GY by the harness (the engine does that in a real duel).
- Joey native engine: `--game=joey` starts a duel and `can_activate` runs, but its scenario loader only applies hand
  and LP, and `summon_post`/`gy_post` did not move cards there either, so field-dependent tests do not work on Joey yet.
- `summon_post` / `gy_post` (`[[p0],[p1]]`): cards put on the field / in the GY after the deal through the effect ops.

## Special Summon audit scenarios (ss_*.json)

`menu_sweep` (both engines) moves each id from the deck to the hand and prints the hand-menu mask (Normal 0x1, Set 0x10,
Special 0xc00); `ss_menu_sweep_*` lists the custom/base Special-Summon-only cards. Joey uses `--game=joey` (engine player
is 1 - scenario player). `core_menu` / `core_hand_action` drive the Core hand mask and card-action handler,
`zone_probe` prints protection flags, `native_destroy` runs the native destroy primitive (Core). Needs `--data` as above.

## Scene cells (online, real taps, 800x600)

A scene cell drives the real duel scene through the rig (net_client.tscn, --rig=scene) with two clients on the
local relay, answers prompts with real mouse taps, and asserts on the engine with one CELL line.

2585 Gigarays Gandora (fixture `gig`, probe gig):
- Yugi online: `--game=yugi --ss=2585 --ss_loc=11 --hand_ids=2585,2510,2511,2528,2544 --resolve_at=300 --cell_at=650 --expect_field=2585`, taps `1,1`.
- Joey online: `--game=joey --ss=2585 --ss_loc=11 --ss_engine=1 --hand_ids=2585,2510,2511,2528,2544 --expect_field=2585 --expect_gy=2511,2510 --cell_at=650`, tap `1`. Hand-only: the Joey loader ignores the scenario field.
- Kaiba online: the Yugi command with `--game=kaiba`.

2649 Soul Crossing (fixture `sc4`, probe sc4: 2649 set in zone 5, four monsters on the field, Obelisk in hand):
- The set spell is activated by the rig's real clicks, then one real tap per tribute prompt.
- `--probe=sc4 --hand_ids=2500,2686,2690,2692,2649 --expect_field=2500 --expect_field_count=2 --expect_gy_count=4 --cell_at=420`, taps `1,1,1`, 450 frames.
- Expect from the printed text: three tributes, then tribute-summon one Divine-Beast from the hand, so Obelisk is on the field, field count is 4-3+1=2, and the grave holds the three tributes plus the spell = 4.
- Negative control: the same command with one tap (`1`) leaves the second prompt open and the same expectations FAIL.
- Proven online: Yugi and Kaiba. Joey needs the scenario field placed on the native engine (JOEY_FIELD).

Timing notes: a scenario field lands after the frame-40 hand forcing, so fire an effect with `--resolve_at` past it
(FIXTURE_FIELD_PENDING warns when it has not landed). The CELL assertion reads the native engine, never the adapter.
