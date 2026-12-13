# 2683 Winged Kuriboh LV6: the printed Tribute-destroy-burn clause, implemented and measured

Lane: card 2683 second clause. Date: 2026-12-13.
Tree: github secondaryschool2271976-hash/yogiu7, main, base commit 830f3d43 (clone of 13 Dec), worktree `~/repo`.
Instrument: `tests/duel_harness/duel_harness.gd` md5 `aa0cd1e4350f45914f4afbf41d1110c6`, 20,765 lines.
Engine: Godot 4.7.2 stable linux, `--headless`, data pack extracted from `YU_GI_OH_DATA.pck`
(`common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`, `common/duel/yugi_image.bin` md5 `e7c4a512...`,
`kaiba_image.bin` md5 `16d254231f52472e1a1f747810873a42`).
STATUS: NOT COMMITTED, NOT PUSHED. The code change, the cells and this file are in the working tree.

## 1. What the card prints

`game/translations/arabic-cards.json` row 2683 (Winged Kuriboh LV6, password 48486809):
"عندما يعلن وحش للخصم عن هجوم، أو عندما يُفعل خصمك تأثير وحش في الملعب (تأثير سريع): يمكنك التضحية بهذه البطاقة؛
دمر ذلك الوحش، وإذا فعلت، فألحق ضررا بخصمك مساوٍ لنقاط هجومه الأصلية."
[When an opponent's monster declares an attack, OR when your opponent activates a monster effect on the field
(Quick Effect): You can Tribute this card; destroy that monster, and if you do, inflict damage to your opponent
equal to its original ATK.]

Two trigger events, one cost, one destroy, one burn of the PRINTED ATK.

## 2. What was missing

Only the Special Summon arm existed: gate `custom_effects_monsters_1.gd:301-302`, resolve `:669-...` (before this
change). `can_activate` had no 2683 case at all, so the card answered false for every ctx and the printed clause
did nothing. The sibling 2682 Winged Kuriboh LV10 has the analogous clause (gate `:938`, resolve `:1624`), which is
the pattern followed here rather than an invented shape.

## 3. The change (one file, +69 lines, `game/duel/core/custom_effects_monsters_1.gd`)

- `_wk6_chain_monster(duel, p, ctx)` (new helper, before `can_activate`): reads the chain entry named by
  `ctx.target_entry` and answers `[player, zone]` of the monster the link belongs to, or `[-1, -1]`. Core decodes
  `u16(entry+2)` as `player | zone<<4` (the same decode `negate_chain_entry` uses to destroy "that card"); Joey
  decodes its packed ref. A link whose card is not an opponent's face-up monster in zones 0-4 answers `[-1, -1]`,
  which is how "ON THE FIELD" is enforced.
- `can_activate` 2683: face-up on the field, then two branches. `attack_declare` requires `atk_p == opp` and a
  face-up monster in `atk_z`; `chain_negate` requires `is_monster` and a chain monster from the helper.
- `resolve` 2683: reads the target BEFORE paying the cost, then `tribute_zone(duel, p, z)` (the cost), and only if
  that returns true `destroy_zone` and `damage(duel, opp, base_atk(...))`. `base_atk` is the printed ATK from the
  card's prop bits, so a monster boosted on the board burns its printed number. "and if you do" is the
  `tribute_zone` return and the `destroy_zone` return: a Tribute that cannot be paid, or a target that survives
  the destruction, burns nothing.
- No optional "you can" prompt, matching 2682's implementation of the same clause shape.

## 4. The cells

File: `game/tests/duel_harness/lane_wk6_2683_tribute_destroy.json`, 8 cells, 2 claims + 6 must-fail twins.

Board for every cell: P0 has 2683 face-up in zone 0. P1 has 2635 Silent Magician face-up in zone 0: printed ATK
1000, and its own continuous effect adds 500 per card in its controller's hand, so the board prints
`2635@3500`. The burn asserted is therefore 1000 (LP 8000 -> 7000) and NOT the 3500 on the board.

| cell | arm | what it asserts | verdict on the patched tree |
|---|---|---|---|
| claim A | attack declaration | `expect_can` true; 2683 in P0 GY; P1 zone 0 empty; P1 LP 7000 | GREEN, asserted+4 |
| twin A1 | attack declaration | same expect, `atk_p` 0 (our own monster attacks) -> gate refuses | CONTROL, RED as designed, 3 failure events |
| twin A2 | attack declaration | same act, `cannot_tribute` zflag on LV6's zone -> cost unpaid | CONTROL, RED as designed, 3 failure events |
| twin A3 | attack declaration | same act, LP 4500 (the burn of the ATK ON THE BOARD) | CONTROL, RED as designed, 1 failure event |
| claim B | opponent's monster effect | `expect_can` true; chain_entry p1 z0; 2683 in GY; P1 zone 0 empty; P1 LP 7000 | GREEN, asserted+4 |
| twin B1 | opponent's monster effect | same entry, `is_monster` false (a Spell link) -> gate refuses | CONTROL, RED as designed, 3 failure events |
| twin B2 | opponent's monster effect | same link, `cannot_tribute` on LV6's zone | CONTROL, RED as designed, 3 failure events |
| twin B3 | opponent's monster effect | same link, LP 4500 (the board ATK) | CONTROL, RED as designed, 1 failure event |

`== 8 scenarios, 0 failed`, `== EXIT code=0 (every cell that ran was measured and passed)`.

## 5. Baseline: the claims are RED without the change

The same file, run on the same tree with the 69-line change reverted (`git checkout -- .../custom_effects_monsters_1.gd`):
both claims RED with 4 failure events each (`expected can_activate == true`, no card in the GY, the monster still in
P1 zone 0, P1 LP still 8000). The clause was missing, and these cells see it missing.
On that unpatched tree the six twins also print CONTROL, so the pair only discriminates on a tree where the clause
exists; that is the expected shape and not a measurement of the twins.

## 6. Which engines were run

- **Yugi** (Core, `yugi_image.bin`): 8/8 as tabled above. `== 8 scenarios, 0 failed`.
- **Kaiba** (Core, `kaiba_image.bin` md5 `16d2542...`, `== ENGINE MODE requested=kaiba got=kaiba`): all 8 cells,
  verdicts identical to Yugi - claim A GREEN, A1/A2/A3 CONTROL, claim B GREEN, B1/B2/B3 CONTROL,
  `== 8 scenarios, 0 failed`, `== EXIT code=0`.
- **Joey** (`--game=joey`): NOT MEASURED. The Joey scenario loader does not translate a Core-shaped `field`
  (`before: P0 ... field={  } P1 ... field={  }`), so the board never loaded and the run measured an empty field -
  claim A RED with a guard, and one control even printed CONTROL BROKEN. A Joey cell needs `jplace`/`jfield`
  placement and a Joey chain-entry writer (`act.chain_entry` writes the Core address 0xa15e80), so this is a port,
  not a rerun. Nothing here says the clause is wrong on the Joey engine: the resolve path is shared
  (`CustomCardEffects` -> `CustomEffectsMonsters1.resolve`), and the Joey decode is written and unmeasured.
- **Online**: NOT MEASURED. The relay rig (`tests/duel_harness/run_online_pair.sh`, `relay-server/server.js`) drives
  native cards through the real packet path; it has no op that activates a custom monster effect from the field
  with an attack/chain ctx, and this clause's two trigger events are exactly the response-window decisions that rig
  exists to measure. A two-client cell is the next instrument, not a rerun of these.
- **Test screen**: NOT MEASURED (needs the real UI).

## 6b. Is the player actually asked? Yes - and the yes is the engine's own, not mine

The cells call `can_activate` and then resolve the link, so they do not show an offer. The offer is a read of the
call sites, and it is exact:

1. The engine's central effect validator `f551a40` (`game/duel/core/duel_port_h.gd:800`) builds the ctx from the
   REAL effect entry - `CustomCardEffects.build_core_ctx(self, e, other, hand)` at `:824` - and then asks
   `CustomCardEffects.can_activate(...)` at `:825`. Returning 1 there is what makes the effect offerable at all;
   returning 0 removes it from the offer. So this card's two branches are consulted by the engine, not only by the
   harness.
2. The trigger-offer routine `f566170` (`game/duel/core/duel_port_k.gd:1654`) is where a trigger becomes a question.
   At `:1679` it calls `f551a40(e, other, 0)` and, when that answers 0, returns without offering anything. When it
   answers 1 it opens the engine's OWN Yes/No box - `f5417e0(0x73)` at `:1681` - and waits for the player's answer
   read from `0xa16178` (`:1684-1687`); only after that yes do states 2/5 advance to target selection and
   resolution. So the player's yes is consumed by the engine's dialog, before any line of this card runs.
3. Joey has the same shape: `joey_port_y.gd:294` builds `build_joey_ctx` from the live effect and returns
   `1 if can_activate(...) else 0`, and `joey_port_zb.gd:46` does the same for the response path.

Consequence for the printed "you can Tribute this card": the activation decision IS the "you can". Declining the
Yes/No box means `resolve` never runs, so no Tribute is paid and nothing is destroyed or burned - the rules shape
for an optional activated effect, and the same path 2682 has always taken. What this is NOT: a cell. No cell in the
corpus drives that Yes/No box for a custom monster trigger, so "a player declined and nothing happened" is read
from the call site, not measured. That cell belongs to whoever builds a monster-trigger offer rig.

## 6c. No clean regression on the Special Summon arm

`tests/duel_harness/wk6_ss.json` (the four 2683 Special Summon cells) is a prompt cell and is REFUSED R-GA in a
headless run (`this scenario needs a prompt, but the display server is headless`), so this lane has no clean
regression on the SS arm. What can be said instead, from the code: the change adds a `can_activate` arm gated on
`loc == CustomDuelOps.LOC_FIELD_MONSTER` (the SS arm's gate is `can_special_summon`, untouched) and a new `resolve`
case that does nothing unless the ctx names an opponent's attack or a chain monster (an SS activation never reaches
`resolve` with either). Nothing added here is reachable from the hand or the GY.

## 7. Rig limits, stated as limits

1. The gate is measured, the response window is not. The harness calls `can_activate` with the ctx and then resolves
   the link; it never enters the engine's own offer/response window. A card whose window never opens in a live duel
   would still read GREEN here.
2. The ctx is hand-built for the attack arm (`atk_p`/`atk_z`), and the chain arm writes a real chain entry but not
   a real opponent activation.
3. The burn is measured against a monster whose ATK on the board (3500) differs from its printed ATK (1000), and the
   wrong-read twin asserts the 3500 number and must fail: that is what makes the 7000 a claim about the READ.
4. The optional "you can Tribute" answer is not modelled: the effect pays the cost when it resolves, as 2682 does.

## 8. Not covered by any cell here

- The card being offered inside a real Battle Step or a real chain response window.
- A monster effect activated from the hand or the GY while 2683 is on the field (the gate refuses it by the entry's
  zone; that refusal has no cell yet).
- A target that survives the destruction (indestructible), where the "if you do" burn must not happen.
