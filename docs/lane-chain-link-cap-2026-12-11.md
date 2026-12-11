# Chain link lists: hard caps at 16 (active) and 32 (pending), 2026-12-11

Lane: chain-link cap. Tree: `release/next` at `18e30f90`. Instrument: Godot
`4.7.2.stable.official.ed1daf0bf`; data pack `YU_GI_OH_DATA.pck` from the root README's MediaFire link
(307,552,788 bytes, 8336 files), `common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`,
`common/duel/yugi_image.bin` md5 `e7c4a51257d1382cf6342e4c1aae3e8d`. Stock harness md5
`a878c9c8a57c871dae286e9eb498caab`, 16,151 lines; the harness used for the numbers below carries two
diagnostic act kinds (`chain_writer_probe`, `chain_cap_probe`), md5 `02fa413bf0967c73fb8249f5c0bd3a8e`,
16,223 lines. Those harness edits are not in this patch.

## What was measured, and what the measurement is worth

The defect is real and it was measured by calling the engine's own writer. The probe calls `f53bac0`
(`duel_port_f.gd:1038` -> `f53b960(1, ...)`) 17 times with the code shape the activation handler passes,
`(player << 31) | (zone << 16) | index`, zone 5. The cell pokes no chain memory: every store in the trace
is the engine's own store.

**The 17 links come from the writer, not from play.** The player-reachable route was tried first and did
not produce a chain of 17: two real activations through the menu handler `f53a400` (3102 face-up at z5 then
z6) each printed `pending_list=1 chain_list=0`, and the deepest chain-writing cell anywhere in the corpus
declares four activations. So this cell measures the engine at its write site. It does not show that a game
state can reach 17 links, and the census below says none can.

Before the fix, 17 calls on the active list: call 16 leaves counter 16 with slots 0-15 intact and
`f403010` numbering 16 links; call 17 computes entry `0xa15fc0` and the counter goes 16 -> **2**. Bytes at
`0xa15fc0` after call 17: `02 00 50 00 00 00 00 00 00 00 00 00 00 00 03 00 00 00 00 00`. The writer's low
word (the card index, 1) lands on the counter, its own increment reads that value and stores 2, so the
chain reports 2 links instead of 17; the packed u16 at +2 lands on the pending counter at `0xa15fc2` and
sets it to `0x0050` = 80, so the pending list claims 80 live entries in a 32-slot buffer; `f403010` then
numbers 2 links and 14 of them disappear from the resolution silently.

## Correction to the original finding: the writer does not write 0xa15fce

The finding said the 17th link writes over the counter and over the state flags at `0xa15fce`. The counter
is right; the flags are not. `f53b960` stores at +0, +2, +4, +6 and +8 only, so the state flags and the
cursor at `0xa15fce` / `0xa15fcf` are untouched: seeded `0x0003` before the calls, still `0x0003` after the
17th (the `03 00` at offset 0xe in the dump above).

What is true is the reverse, and it is still a real overlap: slot 16 occupies `0xa15fc0-0xa15fd3`, which
**contains** the flags at `0xa15fce` and the cursor at `0xa15fcf`. The 17th entry is stored on top of the
state bytes, so any read of entry 16 reads the chain state word as its tail. The two corruptions the writer
does cause are the chain counter and the pending counter.

## The fix

- `duel_port_b.gd`: `const CHAIN_LINK_CAP := 16`, `const CHAIN_PENDING_CAP := 32`, and
  `chain_link_refused(list)` which `push_warning`s and prints `CHAIN LINK REFUSED: ...`. The check sits in
  `f53b960` after the net-dispatch branch and before the address is computed, so the whole write is skipped.
- `duel_port_f.gd`: `f53bae0`, the net path that copies an effect into the chosen list (same list, same
  counter, called from `:2039`), gets the same check.

**Order matters where the two guards meet.** `0ec11c55` already had a guard in that same spot in `f53b960`:
"already a link in this chain", packed word decoded, `f551d40` for z <= 10, returning 0. The cap goes
**after** it, not before. A card already in the chain should be refused for that reason before the list-full
reason is considered, because the first is a rules answer and the second is a capacity answer, and a player
who gets "no" deserves the true one. The rebase kept both, that order, with the packed word computed once
and reused in the write.

After the fix, the same 17-call cell prints the refusal line, the counter stays 16, the pending counter
stays 0, the flags stay `0x0003`, and `f403010` still numbers 16 links plus one last-link command: the first
16 links resolve exactly as before.

**Visibility is log only, on purpose.** `push_warning` plus the print line reach the log and the editor; the
port has no player-facing warning channel, and a banner at a depth no board reaches would be a gameplay
change bought for nothing. Do not add an on-screen surface for this.

## The pending list has the same defect at 33

`0xa15c00` holds 32 entries (`0xa15c00-0xa15e7f`) with its counter at `0xa15fc2`. Its 33rd entry is written
at `0xa15e80`, which is **active chain link 1**: one list silently rewriting another rather than a list
overwriting its own state. Measured before the cap: counter 32 -> 33 and the write lands at `0xa15e80`.
After the cap: the refusal line, counter stays 32, and active link 1 is left alone. Caveat on the proof:
the seed and the overflowing writer used the same card index in this cell, so the 20-byte dump looks the
same in both arms; the counter (33 vs 32) and the named entry address are what separate them.

## Corpus census: how far the caps are from real play

Static census over all 1185 fixture files and 4755 cells in `game/tests/duel_harness`: the most
chain-writing steps in any single cell is **4** (`field_2577_limit.json`, 2577's thrice-per-turn limit), and
the most activations any cell drives, which is also the deepest the pending list gets, is **4 of 32**. 23
cells name or write a chain entry at all and every one of them declares a single link. Nothing is within an
order of magnitude of 16, and nothing is near 32.

On the engine side the ceiling is not structural either: `f552090` offers responses from 5 S/T zones, 5
monster zones and hand quick-plays per player, so 17 links would need 17 distinct legal responses at rising
chain speed, which no board in the corpus builds.

## Open question this lane did not close: where a real chain link 1 and 2 come from

A real activation does build chain link 1, but not through `f53bac0`. Measured with prints on
`f53baa0` / `f53c2a0` / `f53bac0`: a hand activation appends to the **pending** list (`f53baa0`, code
`0x50470`), and the pending-to-active transfer in `duel_port_f.gd:982-997` moves it, so `active=1` by the
time `f53c2a0` runs. `chain_list=0` at the moment the handler returns is therefore engine ordering, not a
harness gap. An earlier reading of this lane ("the harness's real-activation path never appends to the
resolving list") is **withdrawn**.

The append line for a *response* link is `f53bac0` at `duel_port_f.gd:2235` (state 11, human responder) and
`:2293` (state 201, CPU responder). It did not run in three attempts: a face-up 3102, a set 3102 (Trap
Jammer negates Traps, so it correctly does not answer a Spell), and a set 2944 Anti-Spell against a Normal
Spell. In all three the machine reached the response state (`flags=0x0117` = state 11) and closed with the
active count still 1, so `f552090`/`f551dc0` returned 0 for the responder. Whether that verdict is correct
for 2944 is unresolved. The next measurement is a per-zone `f551dc0` print inside state 11 with a responder
that can legally answer, and until it lands, no cell in this harness has measured a real two-link chain.

## The corpus's first real two-link chain, measured (depth 2)

The open question above is answered, and the answer was a board problem in every attempt, never the
instrument. Cell `cap_depth2.json`, two arms, `st_native` `hand_activate`, DIAGCHAIN prints on
`f551dc0`'s four returns, on `f551a40`'s returns and on `f53bac0` / `f53baa0` / `f53c2a0`.

Arm 1, 336 Raigeki (a real Normal Spell) from p0's hand against 2944 Anti-Spell set at p1 z5 with two Spell
Counters seeded on p1 z0:

    f551dc0 p=1 z=5 -> f551a40=1 (the response gate reached the card)
    f53bac0 APPEND-to-active-list code=0x80250617 count_before=1

`count_before=1` is the point: the engine's own writer appended **link 2** from a real activation. This is
the first time this corpus has measured anything at depth 2, and it means every "when a chain resolves"
clause in the pool is now measurable rather than untestable - not because the engine changed, but because a
cell finally put a responder on the board that could legally answer and pay. Board
after: Raigeki in p0's GY, 2944 in p1's GY (the Counter Trap resolved), p1's monster alive because the Spell
was negated.

Arm 2, the same board with no counters: `f551dc0 p=1 z=5 -> f551a40=0`, no `f53bac0` line, 2944 still on the
field, and the monster destroyed by Raigeki. The only difference between the arms is whether the responder
could pay, so a link 2 in arm 1 is attributable to that and not to the board.

## The lesson: three failures, three reasons, and only the third was informative

The first three attempts at a second link all ended in the same `chain_list=1`, and each failed for a
different reason:

1. 3102 face-up: Trap Jammer negates **Traps**, so it is right not to answer a Spell.
2. 3102 set: still a Trap, same refusal.
3. 2944 Anti-Spell against 2521: the responder could pay nothing because **2521 is a Trap**, not the Spell
   the cell believed it activated. `build_core_ctx` said so (`is_spell: false, is_trap: true`) and the harness
   had reported `mask=0x10 set=true` on the activation. Anti-Spell declining a Trap is correct.
4. 2944 against 336 Raigeki with counters: offered, accepted, link 2 written.

A responder that is offered and declines is a different observation from a responder that is never offered,
and from one that cannot pay. The only way to tell them apart was printing the return per zone inside the
gate rather than the verdict once per run.

**The general rule, not the chain rule: a 0 is not a finding until the line that returned it is named.**
That is the same discipline as running one cell after every fixture edit, and between them they would have
caught the whole family this lane stumbled into. Five fixtures, five authors, one sentence: the fixture said
something the author did not mean and the rig agreed with it. `deck_top` filled with ids that are not in the
deck; `"c": 0` read as a defence position when it is an attack position; card 306, a Spell sitting in a
monster zone with an `atk` of 2560 in the table so an author reading `atk` never notices; `clear_hand: 0`
read as a boolean when it is a player index; and here, 2521 believed to be a Normal Spell when it is a Trap
and the harness had printed `mask=0x10 set=true` on the activation. None of those is a card defect and none
is an engine defect; each one is a claim about the board that the instrument accepted without being able to
check it.
