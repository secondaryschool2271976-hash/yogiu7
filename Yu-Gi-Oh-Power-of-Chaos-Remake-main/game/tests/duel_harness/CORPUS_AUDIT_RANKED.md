# Corpus audit: cells whose asserts cannot fail, ranked worst first

Tree: /tmp/recut, corpus-843 at 28564250. Harness md5 33ebfc16b9450625255bc5cd84bf14ed, 14,331 lines. **Branch note (2026-12-14):** `corpus-843` is not a head on origin either - origin carries `corpus-repair-1-2` and `corpus-repair-3`. It was a lane-local branch; `28564250` is what identifies the tree. Method: **comment, not code** (a static read of the fixture JSON; no run). Nothing in the tree changed.

## Known stale rows (2026-12-09)

This list describes the tree it was computed on (corpus-843 at 28564250, harness 33ebfc16 @ 14,331 lines) and some
rows no longer describe the current tree. They are listed here rather than edited in place: hand-editing one row of a
census output makes it a hand-count claim dressed as a census row, and the next census pass would overwrite the edit
anyway.

- `sm_lv4_counters_joey.json`, the "index flip" note on its cells: the file now runs rc=0, 4 declared, 4 executed,
  0 failed, 0 unmeasured, so the note no longer describes what it does.
- `choice_cases.json` and `kitab_cases.json` are excluded above as another runner's `cases` format. Since 2026-12-09 the
  harness refuses such a file by name at load (rc=2, "expected the top-level key \"scenarios\", found [\"cases\"]")
  instead of throwing and hanging, so a lane that runs one gets a reason rather than a rc=124 that looks like a timeout.

## Corpus and what it covers

- 774 scenario files, 3,487 cells. Two files (choice_cases.json, kitab_cases.json, 19 cells) use another runner's `cases` format and are excluded.
- Honestly labelled by the harness already, not false greens, not ranked: 843 `weak_claim` cells, 178 `record_only`, 175 with no claim at all (the harness reports UNASSERTED).
- **Flagged below: 554 cells in 322 files.** The other 1,737 are not flagged by these rules. That means 'not caught', not 'verified'.

## Ranked (counts are cells / files)

1 expect_fail absorbs the cell's failed checks, no failure stated in name or note: **22 cells** / 20 files
2 a guard or skipped resolution may pass without proving the claim: **15 cells** / 7 files
3 prompt left open allowed, no answer declared: **37 cells** / 24 files
4 every expect already true on the setup board, no control cell in the file: **61 cells** / 46 files
5 reading needed: expect_fail with a stated failure, or Joey act.p vs expect player: **315 cells** / 196 files
6 every expect already true on the setup board, file has a control cell: **104 cells** / 58 files

A cell can carry two reasons; it is ranked by its worst. Full list with the reason per cell: corpus-audit-ranked.tsv (rank, file, cell index, tags, name, reason).

## What each rule is, and how sure it is

- **T1 expect_fail (304 cells)**: the harness lets expect_fail absorb the cell's own failed checks, so the cell cannot go red for the reason it exists. Exact (key present with an expect). Whether the failure is stated is a regex over name and note ('must fail', 'must go red', 'RED-BEFORE', '(expect_fail)', 'false control', 'expected red'), so rank 1 is a lead, not a verdict: many are designed controls whose name says CONTROL without those words (dr_summon #3, sr3013 #1, ss_joey_destroy_gy #1 read as designed controls to me).
- **T2 (15)**: `expect_guards`>0 with an expect, or `skip_resolve` with an expect. Exact. Several are designed red arms (seal_of_orichalcos controls declare the guard they expect); read the cell before treating one as broken.
- **T3 (37 + 2 in T4)**: `allow_open_prompt` with an expect and no answer key (answers, prompt_pick, list_picks, ...). Exact. Many are 'never asks' controls on purpose (probe_ep_busy_dialog #2, joey_flute4 #1).
- **T4 (168)**: Core cells where every expect (hand.has, grave.has, field.N, lp) is already true on the declared setup board. Computed from the declared setup, so exact for those key forms. It does not prove the cell cannot fail: a survival or immunity claim fails if the act breaks it. It proves green means non-change only, and the claim is worth something only with a control that goes red when the protection is removed. Rank 4 = no control cell in the same file; rank 6 = file has one. I tried to confirm by running 8 of them without the act: all 8 came back RED because the harness takes a guard on an act-less cell, so that run says nothing. T4 is static only.
- **T5 (58)**: Joey cells where act.p is not among the players the expects read. Candidate for the p-flip trap (README: jst writes the engine side, the reader flips). Not checked against a board, so these are reading leads.

## Your four patterns

- 'No answers where a prompt is expected': **not ranked.** A text match on names/notes (choose, pick, may, prompt) gave 178 hits and the ones I read (choice_cases-style, sw2_equips) were false positives. The reliable signal is the run's PUMP GAP line, and the census logs hold none (0 PUMP GAP lines in out-final.tsv / out-x11.tsv: it covered 362 candidate cells only). Needs a corpus run on X11; I have not done one. Only T3 (declared allow_open_prompt, no answer) is listed.
- 'Expects that match the bug': **not ranked.** Name/note text ('bug', 'defect', 'currently') gave 31 hits, mostly cells that record a defect correctly or are fixed regressions. A real answer needs the card's printed text per cell. Not listed.
- 'act.p and expect.pN on different players': only listed for Joey (T5, 58). On Core, 411 cells have act.p on one player and every expect on the other, and the sample I read (attacks, damage to the opponent, steals) were correct claims. Not ranked on Core.
- 'A guard that swallows the assertion': T2 and T1 above.

## Nothing in this list was run

Every number above is a static read of the fixtures. None of it says a cell is wrong. It says which cells, by structure, cannot tell a working card from a broken one, so a reader knows where to look first.

## `allow_static_expect`: 173 cells in 96 files on this tree

Counted on release/1.4.1 at 14155955, not carried over from an older pass. 173 cells in 96 files carry `allow_static_expect`, the bare boolean that says an unchanged value IS the claim. By act kind: `activate` 23, `p16_steps` 21, `st_native` 19, `native_destroy` 17, `field_stats` 15, `hold` 12, `damage_calc` 11, `standby_tick` 10, `can_attack_probe` 8, `can_normal` 6, `prot` 5, `m2_phase` 5, `direct_check` 3, `sanct_attack` 2, `seq` 2, `native_flip_summon` 2, `ai_battle` 2, `field_banish` 2, and one each on `battle_damage`, `summon_hook`, `draw_standby`, `end_phase_tick`, `ctx_probe`, `summon_source_probe`, plus two cells whose act declares no kind. Heaviest files: `deadlane_probe_stats.json` 6, then `lane_bucket2_a.json`, `probe_627_witchs_apprentice.json`, `zz_battle_class_sources.json` and `zz_seal_of_orichalcos_48179391.json` at 5 each.

A plain `grep -c` over the same files says 245, because the string also appears inside `_note` text and reasons. 173 is the count of cells that DECLARE it - the next person will grep and get 245 and believe it.

**Older figure, kept and marked as older:** a census pass on corpus-843 at 28564250 reported 37 cells in 21 files, clustering in the protection rows with 16 of them in four files. That tree is not this one and the number does not transfer; it is recorded here so a reader who meets the old row knows which pass produced it.

Regenerate with:

```
cd game/tests/duel_harness && jq -r '[.scenarios[]? | select(.allow_static_expect or (.act.allow_static_expect // false))] | length' *.json | awk '{s+=$1} END {print s" cells"}'
```

Files with at least one, same expression with `awk '$1>0{f++} END {print f" files"}'`.
