# Lane: Elemental HERO harness cells, uncelled-list ids 13-24 (2026-12-09)

**Tree:** branch `lane/hero-cells-13-24-2026-12-09`, cut from `notes/coin-call-hero-audit` (`cd955421`).
**Instrument:** harness `md5=3f29005bb0963558b7c32c1699f9b813` / 15,614 lines, Godot 4.7.2 stable
(`4.7.2.stable.official.ed1d0af0bf`), data pack from the README MediaFire link
(`common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`), `--game=yugi`, `xvfb-run -a`,
`--rendering-driver opengl3 --audio-driver Dummy`.
**Run line (each file, one at a time):**
```
xvfb-run -a <godot> --rendering-driver opengl3 --audio-driver Dummy --path game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

## The lane

`game/../docs/elemental-hero-audit-2026-12-09.md` lists 45 handled-but-uncelled ids in this order:
2556, 2559, 2560, 2562, 2563, 2564, 2565, 2569, 2570, 3145, 3146, 3147, 3148, ... Positions 13-24 are:

3148, 3149, 3150, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3175, 3260.

Twelve ids. Ten now have a cell file; two do not (3154, 3158) and one is RED (3159). Nothing here was
published: another lane owns the release/feed.

## Measured green (claim + a control in the same file)

| id | card | cell file | what the cell measures | evidence line in the log |
|---|---|---|---|---|
| 3148 | Phoenix Enforcer | `hero_audit_3148_phoenix.json` | `destroy_zone(p0,z0,by_battle=true)` is refused for it and the zone keeps it; zflag `indest_battle` true | `PROT destroy src='battle' battle=true ... -> destroyed=false` (claim) / `-> destroyed=true` (control, Avian 2555) |
| 3149 | Bladedge | `hero_audit_3149_bladedge.json` | attacking a face-up DEFENCE monster inflicts PIERCING damage | `p_attack result lp0=8000 lp1=6600` and `gy=[3088]` (claim) / `lp0=7800 lp1=8000` (control, Avian 2555) |
| 3150 | Wildedge | `hero_audit_3150_wildedge.json` | the zone carries `max_attacks=5`, the flag `max_attacks()` reads for the every-opponent-monster clause | `zflag.0.max_attacks == 5` (claim) / unset on Avian 2555 (control) |
| 3152 | Heat | `hero_audit_3152_heat.json` | +200 ATK per face-up Elemental HERO you control | `STATS id=3152 atk=2200` with two HEROes beside it / `atk=1800` with two non-HEROes |
| 3153 | Lady Heat | `hero_audit_3153_ladyheat.json` | End Phase burn, 200 per face-up Elemental HERO you control | `p1.lp 7600` with two HEROes / `7800` with one HERO and one non-HERO |
| 3157 | Knospe | `hero_audit_3157_knospe.json` | may attack directly while another Elemental HERO is face-up | `DIRECT can_direct_attack=true` (claim) / `false` with a non-HERO partner (control) |
| 3166 | Captain Gold | `hero_audit_3166_captaingold.json` | discards itself from the hand to add Skyscraper 2645 from the Deck | `p0.grave.has:3166` true and `p0.hand.has:2645` true |
| 3175 | Necroshade | `hero_audit_3175_necroshade.json` | a Level 7 Elemental HERO is Normal Summoned with NO Tribute while Necroshade is in the GY | `CORE_SUMMON p=0 id=3149 action=0 ret=0` then `field={0: "3149@2600"}` and `gy=[3175]` |
| 3260 | Absolute Zero | `hero_audit_3260_absolutezero.json` | +500 ATK per other WATER monster on the field | `STATS id=3260 atk=3000` with one other WATER / `atk=2500` alone |

Each of these files exits 0 with `EXIT code=0 (every cell that ran was measured and passed)`. Static-value cells
(3148 claim, 3150, 3152, 3157 direct, 3260) declare `allow_static_expect` and carry their counterfactual as the
control cell in the same file; the "no change" half is named in the cell note, not counted as a change.

## RED, not fixed: 3159 Stratos

`hero_audit_3159_stratos.json`: the claim cell is RED and its control is GREEN.

- Act `summon_hook` (`CustomCardEffects.on_summon_or_flip(..., how="normal")`), board p0 z0 = 3159, 2555 on top of
  the Deck. Log: `CHOICE dialog 0: literal=Activate the effect of Elemental HERO Stratos?` opens, and then
  `expected p0.hand.has:2555 == true, got false`. No list window is ever opened
  (`UNUSED DECLARATION ... 1 of 1 declared list_picks were never used (no list window opened for them)`), and the
  Deck count drops by one while 2555 does not arrive in the hand.
- Three answers were tried, all on this tree: `answers:[1]` (yes = destroy Spells/Traps), `answers:[0]` (no = add
  a HERO), and `answers:[0]` + `list_picks:[0]`. All three are red; none opens the deck pick.
- This is the shape NOTES section 11.2 suspected: a summon trigger that fires through the choke point and then
  does not reach its own choice. It is a RED cell, not a card verdict - the cell could still be missing the
  window the effect uses. Not fixed here, and not called fixed.

## Unmeasured, with the reason measured

- **3154 Woodsman** and **3158 Ocean** have no cell yet. Both are Standby-phase optional effects, and the act that
  runs the standby pass (`standby_tick` -> `CustomCardEffects.on_phase_tick(..., PHASE_SP)`) does not pump the
  card's own "Activate the effect of ...?" window. The result is `PUMP GAP ... dialog #2 opened with no declared
  answer` plus `WINDOW ANSWERED AT CELL END`, i.e. a guard, not a verdict. The alternative (`engine_standby`,
  which answers dialogs per frame) did not finish inside one 120-second command in this lane, so it is
  **unmeasured** - the fixture files were removed rather than pushed in a state that cannot run. What is needed:
  a pump inside `standby_tick`, or a longer window for `engine_standby`.
- **3166 Captain Gold, continuous clause** (destroyed when no Skyscraper is face-up): unmeasured. A fixture that
  declares 3166 with no Skyscraper is refused at setup (`FIELD ENTRY LOST AT SETUP ... board now holds 0`) because
  the setup pass itself destroys it, and declaring 3166 **with** 2645 in field zone 10 is refused the same way -
  the setup's pass runs before the field spell lands. Only the hand-activation clause has a cell.
- **3157 Knospe, battle-damage clause** (+100 ATK per battle damage): cells written (`battle_damage` act) but they
  were rejected by pre-flight PF16 (an act that names `card` must also name `loc`); they were removed from the
  file rather than left unrun. The direct-attack clause is the one measured.

## Method notes for the next lane

- An act that names a `card` and does not name `loc` defaults to `loc:"hand"` and is refused at pre-flight (PF16).
  `prot`, `field_stats`, `direct_check` and `summon_hook` all need `"loc":"field"`.
- `prot` only calls the destroy when the act declares `src`; without it the act is just a continuous-pass tick, and
  a protection cell built on it reads green for every card. The control cell is what caught this here.
- A cell whose every key already holds its value before the act is `UNMEASURED` (NO DELTA), not green: declare
  `allow_static_expect` and keep the counterfactual in a control cell.
- `field` must carry both sides (`[[...],[]]`), even when one is empty (PF30).
