# The zone negation bit: where it is written, and why a census said it was not

Measured at tip `96531d0` on 2026-12-11, after a repeat-guard lane reported that the negation marker on a
zone is read in ten places and written nowhere. That report was wrong, and this note exists so the next
person does not spend a night re-deriving it.

## The claim, and the answer

The claim: the zone word at `+0x8f` carries bit 2 (`0x400` as bit 10 of the u16 at `+0x8e`), it is read by
the executor's suppression test and by the destroy gates, and nothing sets it, so every "this activation was
negated" test reads false.

The answer: the bit IS written, in the tree, at `duel_port_a.gd:774-790` (handler `f406540`, FUN_00406540),
and it is reachable in play. The census missed it because it searched for `+0x8f` while the writer spells the
same bit `+0x8e` with mask `0x400`. `DuelMem.set_u16` goes through `bytes.encode_u16`, so bit 10 of the u16 at
`+0x8e` is bit 2 of the byte at `+0x8f`, value 4: the same bit the readers test, not a neighbour.

## The chain, end to end

1. **The table.** `EFFECT_TABLE := 0x5aaa38` (`duel_prims.gd:34`), `EFFECT_ROWS := 0x1ae`, rows of 24 bytes,
   the handler word at `+4` (`effect_column(row, 4)`, `duel_prims.gd:37-42`). In `yugi_image.bin` and
   `kaiba_image.bin` the table starts at image offset `0xBAE8` and these rows carry the negation routine:

   | effect id | handler | handler word at image offset | RAM |
   |---|---|---|---|
   | 0x3fb | 0x55aa80 | 0x11a74 | 0x5b09c0 |
   | 0x3fd | 0x55aa80 | 0x11a8c | 0x5b09d8 |
   | 0x3fe | 0x55aa80 | 0x11aa4 | 0x5b09f0 |
   | 0x405 | 0x55aa80 | 0x11b4c | 0x5b0a98 |
   | 0x406 | 0x55aa80 | 0x11b64 | 0x5b0ab0 |
   | 0x426 | 0x55aa80 | 0x11dbc | 0x5b0d08 |
   | 0x5fa | 0x55aa80 | 0x1304c | 0x5b1f98 |
   | 0x5fb | 0x55aa80 | 0x13064 | 0x5b1fb0 |
   | 0x404 | 0x55b150 | 0x11b34 | 0x5b0a80 |
   | 0x407 | 0x55b290 | 0x11b7c | 0x5b0ac8 |

   The row's own first word is the effect id, so the row index is not the id: row 1019 holds id 0x3fb, row
   1028 holds 0x405. Confirm the bytes against the pack image rather than trusting this table, since a pack
   rebuild re-lays the file.

2. **The dispatch is data-driven, which is why no caller is greppable.** `f56e540` (`duel_port_l.gd:808-829`)
   binary-searches that table by effect id and returns the row. The resolver writes the row's handler word
   into `0xa15fd8`, and `invoke_original` (`duel_base.gd:593-608`) builds `"f%06x"` from that address and
   `callv`s it. A routine reached this way never appears as a literal call, so "no caller in the tree" is not
   evidence that a routine is dead. Note also that `f56e540` returns `-1` for any card
   `CustomCardEffects.overrides()` claims, so a custom card never reaches the native handler at all.

3. **The writer.** `f55aa80` (FUN_0055aa80, "negates the preceding card or effect according to the source
   trap") issues `0xb1` on the negated card's zone at `duel_port_i.gd:972`, `:993` and `:1001`; `f55b150`
   does the same at `:1009`, and `f55b290` at `:686`. `0xb1` is wired at `duel_cmds.gd:151` to `f406540`,
   which is not in the `PRESENTATION` list (`duel_cmds.gd:216-221`), so `dispatch()` really calls it. The
   handler sets bit 10 of the u16 at `+0x8e` when the zone is occupied and `z < 0xb`.

   The same command is also issued by the suppression-sync routine `f56a9e0` (`duel_port_l.gd:764-800`),
   which recomputes each face-up Spell/Trap's suppression, compares it with `(m.u8(a + 0x8f) & 4) != 0`, and
   on a difference issues `0xb1` with the new value. That is a set AND a clear, and it runs from
   `f53b8b0` (`duel_port_f.gd:1014`), the continuous-effects pass the chain resolver itself calls.

## Two flags one byte apart, do not merge them

`duel_port_c.gd:936-938` reads the u16 at `+0x8e`, and when its bit 2 is set clears it (`fl & 0xfffb`) and
sets bit 3. That is **byte `+0x8e` bit 2**, not the byte `+0x8f` bit 2 the readers test. Its own writer is
command `0x99`, `f54b2b0` (`duel_port_d.gd:884-890`, table at `duel_cmds.gd:129`). So `:938` pairs with
`:886`, and a note that treats `:938` as proof about the `+0x8f` bit is pairing the wrong two sites.

## Joey is a different engine and does not share this flag

The joey image contains none of the addresses above; that engine re-bases its own. Joey encodes negation as
its own status bit 5 ("anulada"), read at `joey_port_q.gd:317` and `:353` (FUN_00598c40) and used at
`joey_port_q.gd:451`, `joey_port_r.gd:159` and `:330`. **The `+0x8f` bit is not Joey's flag.** Anything built
on the `+0x8f` bit is a yugi/kaiba change and will do nothing on Joey; anything that must hold on all three
has to be measured on Joey separately, which is what the cells below do.

## Measured

Instrument: `tests/duel_harness/duel_harness.tscn`, harness md5 `e668bc48b3319761b3497c223320272e`,
19129 lines, Godot 4.7.2, data from the `data/harness-data-pack` branch.

```
godot --path game res://tests/duel_harness/duel_harness.tscn -- \
  --data=/tmp/pckdata --scenarios=res://tests/duel_harness/depth2_judged.json --game=yugi
```

- **yugi** `depth2_judged.json` 2/2 GREEN. Claim arm: 336 Raigeki against a set 2944 Anti-Spell holding 2
  Spell Counters, the Spell's effect does not apply, P1's 2000 monster survives and 2944 goes to its owner's
  GY. Control arm, identical board with no counters: 2944 cannot pay, no second link is built, Raigeki
  destroys the monster.
- **kaiba** same file 2/2 GREEN, same two arms.
- **joey** `depth2_judged.json` is NOT MEASURABLE on that engine, refused by name ("ST_NATIVE has no native
  S/T entry on Joey", `not_measurable=2`). Joey arm instead: `joey_1028_opponent_only.json` 3/3 GREEN, the
  opponent's Normal Summon is negated and the trap's owner pays half LP, with a control where the summon
  stands and a control where the trap must not fire.
- **online** not run.

## Open, not closed

1. **The native route is proven structurally, not observed.** The greens above run through 2944, which the
   pack marks `custom_effect: true`, so they prove the custom path suppresses a resolution. Nobody has
   watched a native `0x55aa80` counter trap flip the bit live. Doing that needs an act kind that drives the
   engine's own response window with a native handler and logs invoked addresses (`invoke_log`,
   `duel_base.gd:589`); the harness has no such kind today.
2. **1028 Solemn Judgment reads RED on yugi and green on Joey.** Already RED on 2026-12-09 and written up in
   `docs/lane-traps-1-2026-12-09.md:147` and `:196` as a route/instrument caveat: the summon resolves, no LP
   is paid, the trap stays face-down and the log shows no window. It is not evidence about the `+0x8f` bit
   and should not be quoted as any.
3. **Replay and network modes do not generate the command.** `issue()` returns early when
   `commands_from_outside()` is true (`duel_base.gd:463-470`), so in those modes `0xb1` arrives from the wire
   and executes on both machines. That is a code read, not a measurement.
