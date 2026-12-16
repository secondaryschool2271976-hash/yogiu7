# Cells that set a Trap and act in the same turn with no turn start

FINAL, 2026-12-16, tip `b2c5377`. Supersedes `trap-same-turn-cells-479b310f.md` (2026-12-15, tip `8702a58f`).
The verdicts below are the original document's, unchanged. What changed is the classification and one column.

HEADLINE, corrected: **31 FALSE-RED, 9 FALSE-GREEN, 3 MISCLASSIFIED, 2 RECORD-ONLY = 45 cells in 18 files.**
  - The 31 false-reds are cells whose card is offered through a window that checks the arm bit, so a turn start
    would change the verdict: fixture-side, not card-side.
  - The 9 false-greens split into 6 that assert nothing at all (name-only: no expect keys, so they cannot fail) and
    3 that assert something the arm bit cannot change (the god cells and the closed-window cell).
  - The 3 misclassified are the two 969 cells from the original false-green list plus one false-red; see below.
  - The 2 record-only are unchanged and counted in neither list.

THE FOUR OFFER WINDOWS, and this is the column that decides everything:
  (a) THE BESPOKE SUMMON WINDOW - `custom_effects_traps.gd:137-159`, `BASE_SUMMON_TRAP_IDS = [969]`, opened from
      `custom_card_effects.gd:867`. Population exactly ONE card. It never consults `duel_port_h.gd` `f551dc0`, so
      neither the face-up test nor the arm test runs for it. A cell through this window measures its card on the set
      turn, and adding a turn start would change nothing.
  (b) THE PLAYER'S S/T MENU - `duel_port_m.gd:1193-1204`. Checks the arm bit (`a+0x8f & 2`) and carries its own
      exception, `can_activate_set_turn`, the zone flag Legendary Knight Critias and Reactor Slime write.
  (c) THE PORT RESPONSE GATE - `duel_port_h.gd` `f551dc0`: face-up test at :885 (four hardcoded ids
      `[0x594,0x3f9,0x52c,0x5fc]` and the `CustomCardEffects.handles()` exemption), then the arm test at :890 with
      NEITHER exemption. Every cell in this document except the 969 ones is offered through this gate.
  (d) THE EFFECT-DAMAGE WINDOW - `custom_duel_ops.gd:635` `_effect_damage_answer_zone`, no arm check. No cell in this
      document uses it; the four cards whose gate reads `effect_damage_incoming` are 2650, 2796, 2858 and 3103, none
      of them in these 45.
  So "both offer gates skip an unarmed card" is true of (b) and (c) only. It was the old header's sentence and it is
  the reason two cells were classified wrongly.

THE ARMING STATE HAS NEVER BEEN OBSERVED BY ANY CELL. The bit is zone `+0x8f` bit 1, written only by the engine's
turn-start command `0x01` (`duel_cmds.gd:356`, `f54bab0`); placement does not write it (`duel_prims.gd:659-667`). No
cell in the corpus asserts that byte: the only place it is printed at all is the harness's ZONE STATE diagnostic
(`duel_harness.gd:13782`, `f8f=0x%02x`). So no cell can currently test the arming gate itself - every verdict here
is an inference from the card's behaviour, not from a read of the flag.

COUNTS CORPUS-WIDE ARE AN UPPER BOUND, NOT A DEFECT COUNT: 1,164 cells place a Trap, 262 place it on the side that is
not acting, 96 of those assert the trap's departure, 74 of those with no turn start. The fixtures carry no
discriminator between a Trap that left its zone by its own activation and one destroyed by an effect, so 74 must not
be quoted as a defect count.

## FALSE-RED (31) - claims the trap fires, offered through a window that checks the arm bit
A turn start makes each of these readable: the arm bit is what the offer gate is missing, and every card here
is offered through (c). Fixture-side, not card-side.
- `lane_t1_batch1.json` - LANE1 680 House of Adhesive Tape: opponent summons 483 Ameba (DEF 350 <= 500) -> destroyed - traps: 680; expect: p0.field.0, p0.grave.has:483 -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 681 Eatgaboon: opponent summons 483 Ameba (ATK 300 <= 500) -> destroyed - traps: 681; expect: p0.field.0, p0.grave.has:483 -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1425 Torrential Tribute: summon 77 -> every monster on the field destroyed - traps: 1425; expect: p0.field.0, p1.field.0, p0.grave.has:77 -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1028 Solemn Judgment: opponent summons 77 -> summon negated, half LP paid by the trap's owner - traps: 1028; expect: p0.field.0, p0.grave.has:77, p1.lp -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1031 Horn of Heaven: opponent tributes 81 to negate the summon of 77 - traps: 1031; expect: p0.field.0, p0.grave.has:77, p1.field.0 -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1214 Magic Cylinder: CPU 81 attacks -> attack negated, 2400 damage to p1, 3136 survives - traps: 1214; name only -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1098 Enchanted Javelin: CPU 81 attacks -> +2400 LP then 1600 battle damage (8800), 3136 destroyed - traps: 1098; name only -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1055 Waboku: CPU 81 attacks 3136 -> all damage 0, both monsters survive - traps: 1055; name only -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 1099 Mirror Wall: CPU 81 attacks -> attacker halved to 1200, 400 damage (7600) - traps: 1099; name only -> **(c) port response gate - arm test applies**
- `lane_t1_batch1.json` - LANE1 685 Widespread Ruin: CPU 81 attacks -> the attack-position attacker is destroyed, no LP change - traps: 685; name only -> **(c) port response gate - arm test applies**
- `lane_t1_attack2.json` - LANE1 1028 Solemn Judgment set on p0's side, CPU hand holds 77: does the engine offer the negate window on the CPU's summon - traps: 1028; expect: p0.lp, p1.grave.has:77 -> **(c) port response gate - arm test applies**
- `lane_t1_attack2.json` - LANE1 1031 Horn of Heaven set on p0's side with 81 to tribute, CPU hand holds 77: negate by tribute - traps: 1031; expect: p0.field.0, p0.grave.has:81, p1.grave.has:77 -> **(c) port response gate - arm test applies**
- `lane_t1_win.json` - LANE1 1415 Mask of Weakness (all windows 1): CPU 81 (2400) attacks 3136 (800) -> ATK -700, damage 900 (p0 7100) - traps: 1415; name only -> **(c) port response gate - arm test applies**
- `lane_t1_win.json` - LANE1 950 Time Machine (all windows 1): CPU 81 kills 3136 -> 3136 returns to p0's field, damage 1600 (p0 6400) - traps: 950; name only -> **(c) port response gate - arm test applies**
- `bth_set_attack_1.json` - 3073 set + opponent's Tribute Summoned attacker: Activate is offered from the set card and the resolution fires - traps: 3073; expect: p1.field.0, p1.lp -> **(c) port response gate - arm test applies**
- `bth_set_attack_1.json` - control: native Trap Hole 1002 on the identical board is offered too, so the route is not the variable - traps: 1002; name only -> **(c) port response gate - arm test applies**
- `bth_set_attack_1.json` - control: 3073 with an attacker that was not Tribute Summoned is not offered - traps: 3073; name only -> **(c) port response gate - arm test applies**
- `ctl_0024_ok.json` - CONTROL 0024 GREEN: its own check fails as intended, no guard fires - traps: 328; expect: p0.field.5 -> **(c) port response gate - arm test applies**
- `god_nonegate_ctl.json` - live control: a non-god monster (Axe Raider 77, ATK 1700) Normal Summoned vs Trap Hole: the trap DOES fire and destroys it (proves the window opens in this cell shape) - traps: 1002; expect: p0.field.0, p1.field.5, p0.grave.count -> **(c) port response gate - arm test applies**
- `lane_hi_mirrorforce_1056.json` - LANE1 validate 1056 Mirror Force: CPU 81 attacks 3136 -> attack negated, 81 destroyed, LP untouched - traps: 1056; name only -> **(c) port response gate - arm test applies**
- `lane_t1_validate.json` - LANE1 validate 1002 Trap Hole: opponent normal-summons 77 (1800 ATK) -> destroyed - traps: 1002; expect: p0.field.0, p0.grave.has:77 -> **(c) port response gate - arm test applies**
- `lane_t1_validate.json` - LANE1 validate 1056 Mirror Force: CPU 81 attacks 3136 -> attack negated, 81 destroyed, LP untouched - traps: 1056; name only -> **(c) port response gate - arm test applies**
- `lane_t1_validate.json` - LANE1 validate 1032 Just Desserts: opponent has 2 monsters -> 1000 damage (p1.lp 7000) - traps: 1032; name only -> **(c) port response gate - arm test applies**
- `setact_armed_control.json` - ARM-B WITNESS: 1306 set THIS turn, action 3 written directly - the handler flips it although the menu offers mask 0x0 (RED by design) - traps: 1306; expect: p0.up.5 -> **(c) port response gate - arm test applies**
- `st_attack_650.json` - PROBE 650 Kunai with Chain: P0 sets trap, CPU (81, 2400) attacks 3136 (800); response window - traps: 650; name only -> **(c) port response gate - arm test applies**
- `st_attack_950.json` - PROBE 950 Time Machine: set z5, CPU attacks and destroys 3136 by battle; accept every response-window kind (probe) and pick z5. If 950 triggers, 3136 returns to the field - traps: 950; name only -> **(c) port response gate - arm test applies**
- `st_attack_traps.json` - PROBE Enchanted Javelin 1098 (no target): LP 8800 = +2400 (the attacker's ATK) then 1600 battle damage, 3136 destroyed - traps: 1098; name only -> **(c) port response gate - arm test applies**
- `st_attack_traps.json` - PROBE Magic Cylinder 1214 (no target): attack negated, 2400 to P1, 3136 survives - traps: 1214; name only -> **(c) port response gate - arm test applies**
- `st_attack_traps.json` - PROBE Mask of Weakness 1415 (targets the attacker): 81 drops 2400 -> 1700 (-700), 900 damage - traps: 1415; name only -> **(c) port response gate - arm test applies**
- `st_verify_yugi.json` - ALREADY-WORKING Mirror Force 1056 at attack declaration: attack negated, 81 destroyed, no LP change - traps: 1056; expect: p0.lp, p1.lp, p0.field.0 -> **(c) port response gate - arm test applies**
- `st_verify_yugi.json` - CHARACTERIZATION Kunai with Chain 650 at attack declaration: 81 should end in Defense Position (atkpos 0) - traps: 650; expect: p1.atkpos.0 -> **(c) port response gate - arm test applies**

## FALSE-GREEN (9) - correctly on the list: none of these ever tested its card
6 assert nothing at all (name only, no expect keys) and 3 assert a claim the arm bit cannot change.
- `lane_t1_batch1.json` - LANE1 960 Negate Attack: CPU 81 attacks 3136 -> attack negated, nothing destroyed, no LP change - traps: 960; name only -> **(c) port response gate - arm test applies**
- `god_nonegate_a.json` - god Obelisk Normal Summon vs Trap Hole: the Summon cannot be negated, god stays, trap stays face-down - traps: 1002; expect: p0.field.0, p0.up.0, p0.grave.count -> **(c) port response gate - arm test applies**
- `god_nonegate_a.json` - god Ra Normal Summon vs Trap Hole: the Summon cannot be negated, god stays, trap stays face-down (CAVEAT: the engine answers Ra's own 'Activate the effect of The Winged Dragon of Ra?' prompt, so this scenario measures the summon - god face-up, tributes paid, trap unused - and NOT the player's choice of Ra's effect; the harness has no declared-answer route for that open window) - traps: 1002; expect: p0.field.0, p0.up.0, p0.grave.count -> **(c) port response gate - arm test applies**
- `god_nonegate_a.json` - god Slifer Normal Summon vs Trap Hole: the Summon cannot be negated, god stays, trap stays face-down - traps: 1002; expect: p0.field.0, p0.up.0, p0.grave.count -> **(c) port response gate - arm test applies**
- `st_native.json` - st_native 1306 CONTROL false-expect: discard while still face-down must NOT cost 300, but expects 7700 - traps: 1306; name only -> **(c) port response gate - arm test applies**
- `st_native.json` - st_native 1306 negative known-good: never activated, discard leaves LP 8000 - traps: 1306; name only -> **(c) port response gate - arm test applies**
- `god_window.json` - GOD 2500 three-Tribute summon vs set 1031: response window CLOSED - traps: 1031; expect: p0.dlghas.250, p0.dlgmsg.0, p1.field.0 -> **(c) port response gate - arm test applies**
- `st_characterization.json` - st_native forced same-turn activation of set 1306 via handler f53a400 (observed: NOT refused, flips face-up; the UI never offers it, mask 0) - traps: 1306; name only -> **(c) port response gate - arm test applies**
- `st_verify_yugi.json` - FALSE CONTROL: same Mirror Force run with a wrong LP expectation (must fail) - traps: 1056; expect: p0.lp, p1.field.0 -> **(c) port response gate - arm test applies**

## MISCLASSIFIED (3) - cells the old list filed under the wrong heading

- `lane_t1_batch1.json` - LANE1 969 Chain Destruction (was FALSE-GREEN) -> **window (a) bespoke summon window, NO arm check**.
  THE CARD WAS MEASURED AND IT FIRED. Run: `--only=969`, FILE END rc=0, GREEN, log line "969: 1 same-name copy of 77
  destroyed from the summoner's hand/Deck". Not a false-green at all.
- `lane_t1_fix.json` - LANE1 CONTROL for 969 (was FALSE-GREEN) -> **window (a), NO arm check**. A LEGITIMATE CONTROL:
  its pass is the card's own condition (no same-name copy left in hand or Deck) doing its job, not the printed rule.
- `lane_t1_fix.json` - LANE1 FIX 969 Chain Destruction (was FALSE-RED) -> **window (a), NO arm check**. A turn start
  would not have changed its verdict, so whatever it is red for, it is red about the card or the board, not about the
  arming rule. This is the one cell of the 32 that the column moves.

## RECORD-ONLY BY NAME (2) - counted in neither list
- `st_native.json` - RECORD st_native same-turn CONTROL false-expect 1306: records whether activation is offered on the set turn - traps: 1306; name only -> **(c) port response gate - arm test applies**
- `st_native.json` - RECORD st_native same-turn CONTROL false-expect 1026: records whether activation is offered on the set turn - traps: 1026; name only -> **(c) port response gate - arm test applies**

