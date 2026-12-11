# Horus LV6 (2592) vs Riryoku (1181): the two writes, and the two guards

Measured 2026-12-09 on build-135 `beefbb1f` with the tree's own harness and the README's data pack.
Cell file: `game/tests/duel_harness/zz_lv6_riryoku.json`.

## What Riryoku does in one resolution

Riryoku is a native (engine-side) Spell. It changes two monsters' ATK through two different mechanisms:

1. **Halving.** Opcode `0x9a` -> `f54b270` (duel_port_d.gd) sets **bit 0x10 of zone+0x8e**. `f546470`
   (duel_port_c.gd:847) reads that bit as one halving step (`f53fbd0`, half rounded up). `f54b270` is the only
   writer of that bit; `f53fbd0` and `f546470` are readers.
2. **Transfer.** Opcode `0x86` -> `f548b70` -> `f543e20` (duel_port_c.gd:51) adds a **kind-4 link** to the other
   monster's zone. Kind 4 is a raw ATK delta: `f546470` adds the link word itself to the ATK
   (`m.set_u32(out + 4, m.u32(out + 4) + link)`).

Neither sits behind the Spell-immunity checks: `native_spell_immune` has three call sites (bounce, destroy,
control) and a stat change is none of them.

## Why `native_src` cannot be the guard's signal

`state["native_src"]` is set in `duel_port_f.gd` around `invoke_original` and erased when it returns. Both writes
run **after** it has been erased: instrumented on the unpatched tree, at both sites `native_src` is null while the
chain entry is still on the list. The entry is the surviving record:

    F10 p=1 z=0 ns=<null> cur=1 cnt=1 [0 id=783 ty=0x16 p=0]
    G4  p=0 z=0 link=1150 ns=<null> cur=1 cnt=1 [0 id=783 ty=0x16 p=0]

`ty=0x16` is a Spell. The resolution cursor (`0xa15fcf`) has already advanced one past the end of the list when the
script's commands execute, so the read falls back one entry: `CustomDuelOps.native_resolving_entry`.

## The fix: two guards

- **Halving** — `f54b270` (the writer, not the readers). If the link being resolved is a Spell and the target
  monster is unaffected by Spell effects (`spell_immune_from_card` for 2592/2993, or the `spell_immune` /
  `spell_immune_opp` zone flags), the flag is never set, and the refusal is recorded for this resolution.
- **Transfer** — `f543e20`, kind 4, monster zones. Refused when the link would land on an immune monster itself, or
  when it carries **exactly the amount the refused halving would have taken** (`f53fbd0` of the immune monster's
  ATK, recorded at the refusal). Keying on the amount rather than on "any kind-4 in this resolution" is what keeps
  the guard from swallowing a fixed bonus a card grants to a different monster in the same resolution: that bonus
  is not the recorded number. The one case it would still be wrong for is a card that refuses a halving and then
  transfers a bonus of exactly that same value to another monster — indistinguishable from Riryoku's transfer by
  the data the write carries.

The refusal record is keyed to the chain entry being resolved and erased when a native link starts
(`duel_port_f.gd`), so it cannot outlive its resolution or be inherited by a later Spell that lands on the same
entry index.

## Measured

Every cell also asserts `p0.grave.has:1181`, so a run where the frame-timed picks miss and Riryoku never resolves
goes RED instead of reading green for nothing. Measured: the same cell with the picks removed goes RED on exactly
that assertion (`expected p0.grave.has:1181 == true, got false`), which is what makes the two picks a precondition
the cell checks rather than a convention the reader has to know.

| cell | unpatched | patched |
| --- | --- | --- |
| control, two non-immune Gaias | GREEN 1150 / 3450 | GREEN 1150 / 3450 |
| LV6 2592 halved | RED 1150 / 3450 | GREEN 2300 / 2300 |
| +1150 onto LV6 2592 | RED 2300 / 3450 | GREEN 1150 / 2300 |
| Dark Hole 335 / Change of Heart 1027 vs 2592 (`probe_horus_lv6_removal.json`) | GREEN | GREEN |

## Open / accepted

- The transfer guard refuses every kind-4 link in a resolution whose halving was refused. That is right for
  Riryoku (the amount is derived from the refused halving). A Spell that refused one target and separately grants a
  fixed ATK bonus to another monster in the same resolution would lose that bonus too; no such card is measured
  here.
- **Joey is a declared gap, not a defect.** Both guards read the resolving chain link through
  `CustomDuelOps.native_resolving_entry`, and that helper answers -1 on the Joey engine because its resolution
  cursor is not identified yet (`resolving_chain_entry`: "Joey: su cursor de resolucion no esta identificado
  todavia, asi que se informa -1 en vez de adivinar"). So on Joey the guards never fire and Riryoku behaves as it
  did before. The probe that shows it: any Joey run of `zz_lv6_riryoku.json` with `--game=joey` leaves the LV6 arm
  RED, and `native_resolving_entry` returns -1 there. Closing Joey needs its cursor found first, not a second
  guard; do not paper over it in this patch.
