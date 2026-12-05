# Verification notes (test and release lessons)

Documentation only. No code in this commit.

## Traps
- `surrender_at` defaults to 300 in the harness. Set it explicitly or a cell can end by surrender.
- scene_rig: pick the rig that matches the scene under test. A wrong rig runs green without touching the code.
- Datapack art trap: ui_driver/kit cells need the FULL data folder at 800x600, not the trimmed one.
- Joey fixtures need harness injection (`--field_p=id:zone:c`, `--grave_p=id`). The scenario ignores field data for Joey.
- hand_ids correction: it applies to the Core path only.
- The fusion cell needs a pinned deck (no deck fusion), or the list differs between runs.
- Game ids are only yugi, kaiba, joey.

## Method rules
- A mutation only counts if `git diff` shows it applied. A negative control must turn the cell red. Revert afterwards.
  An earlier "mutations stayed green" result came from a sed on the wrong line.
- A patch that applies cleanly can land nothing. Check path shape, grep an introduced identifier, then run.
- Verify "already present" by blob hash or per-hunk reverse apply.
- Report measured vs code-read separately. Say "not run" plainly.

## Cells
- Exodia 2574 kit cell: red on the .80 source, green on t81, in Joey, Yugi, Kaiba.
- 3137 Return of the Dragon Lords, effect destruction (Dark Hole, Dragon on field): red/green in Joey and Yugi. Battle destruction and Kaiba not run.
- Tribute cases: root cause is commit 455f348.
- 3176 Red-Eyes Fusion: Joey only.
- Fusion list with 2 candidates (Joey): green on t81, red with a real pick-index mutation.

## Release facts
- Version: code = 96132170 + N in export_presets.cfg (version/code, version/name) and config/version in project.godot. PROTOCOL_VERSION stays 6.
- Whitelist re-cut and the 1048/1521 migration were done in this series.
- The 17:48 note "Yugi drop differs" is retracted.
- Gate covers Joey rooms, IP, LAN and matchmaking. Yugi and Kaiba stay open.
- Relay 2.3.0: ranked boards (competitive and sandbox) deployed from main a614634. Rollback target is deploy dep-dc9g6ah5efls738i7f80 (ba0ac57).
