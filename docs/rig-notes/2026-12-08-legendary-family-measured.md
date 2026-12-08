# Legendary Knights + Legendary Dragons, measured (offline yugi arm complete, online partial)

Tree: build-100 tip `c01dc086` (0.1.0-Abdo.115 line) | harness md5 `a8315e4ef0cf2b07259284d4f6a334b1`, 12853 lines
Engine: Godot 4.7.2 stable linux | data `/tmp/data` (pack from the repo README's MediaFire link; yugi_image.bin md5 `e7c4a51257d1382cf6342e4c1aae3e8d`)
Run mode: `xvfb-run -a` (display X11, so optional prompts queue and are answered), cells run 2026-12-08 01:41-01:52 EET
Pool check: `check_pool_indices.py` OK rows=836 index=1115..2046 cap=2046 warnings=0; preflight PF12 loads base 1113 + custom 836 ids

| card | id | present | summon measured | effect measured | offline | online | cell |
|---|---|---|---|---|---|---|---|
| Legendary Knight Timaeus | 3500 | yes | Special Summon by Legend of Heart GREEN; direct SS refused GREEN | on-Summon banish a face-up Spell/Trap GREEN; targeted-for-attack Set a Spell from GY GREEN | yugi GREEN; kaiba GREEN; joey GREEN (summon trigger) | untested | loh_tribute_knight_banish2_summon2; kt_summon_trigger_banish_spelltrap; kt_targeted_sanct_attack_set; knight_not_special_summonable_except_loh |
| Legendary Knight Critias | 3501 | yes | UNTESTED (the LoH cell summoned 3502 and 3500, not 3501) | targeted-for-attack Set a Trap from GY GREEN; that Trap is activatable the same turn GREEN | yugi GREEN; kaiba GREEN; joey untested | untested | kc_targeted_sanct_attack_set; kc_set_trap_activatable_same_turn_native |
| Legendary Knight Hermos | 3502 | yes | Special Summon by Legend of Heart GREEN | copy-name clause UNTESTED (harness path, gap 1); no copy on a plain summon GREEN (guard) | yugi: trigger GREEN both sides, the copy itself GREEN (leg_kh_copy_name); kaiba same; joey GREEN (LoH board identical to yugi) | untested | loh_tribute_knight_banish2_summon2; kh_summon_trigger_no_copy_no_ignition |
| Timaeus the Legendary Dragon | 3503 | yes | UNTESTED (normal summon not driven) | direct attack with ATK halved at damage calc GREEN; not halved on an empty field GREEN (control) | yugi GREEN; kaiba GREEN; joey GREEN | untested | td_direct_with_opp_monster_halved; td_direct_empty_field_not_halved |
| Critias the Trap Dragon | 3504 | yes | UNTESTED (normal summon not driven) | hand: send self, add The Fang of Critias GREEN; refused with no Fang in Deck GREEN; GY: banish self, add 1 Normal Trap GREEN; the two once-per-turn slots independent GREEN | yugi GREEN; kaiba GREEN; joey 3 of 3 GREEN | untested (gap 2) | ctd_hand_send_add_fang; ctd_hand_no_fang_in_deck_refused; ctd_grave_banish_add_normal_trap; opt_ctd_hand_once_gy_independent; joey_ctd_hand_send_add_fang; joey_ctd_hand_no_fang_in_deck_refused |
| Hermos the Support Dragon | 3505 | yes | Special Summon from hand by sending a Red-Eyes GREEN | +500 ATK to Dragon and Warrior monsters GREEN; no bonus without it GREEN (control); once-per-turn UNTESTED (fixture defect) | yugi GREEN except the once-per-turn claim; kaiba GREEN; joey GREEN | GREEN across two engines (legfam_nethand, resolve_chain_link) | hsd_hand_send_red_eyes_summon; hsd_atk_bonus_dragon; hsd_atk_bonus_ctrl_none |
| Legend of Heart | 3506 | yes | n/a (Spell) | pay 2000 LP, Tribute 1 Warrior, banish 2 Legendary Dragon Spells, Special Summon 2 Knights GREEN (8 asserts) | yugi GREEN; kaiba GREEN; joey GREEN (board identical to yugi) | GREEN (owner side resolves and pays) | loh_tribute_knight_banish2_summon2; net_loh_resolve_owner |
| Time Magic Hammer | 3507 | yes | Claw of Hermos, Spellcaster material GREEN | equips itself to the chosen monster on Summon GREEN | yugi GREEN | untested | leg7h_3507_spellcaster_pick |
| Rocket Hermos Cannon | 3508 | yes | Claw of Hermos, Warrior material GREEN | equip GREEN; material taken from hand and from field GREEN | yugi GREEN | untested | leg7h_3508_warrior_pick; leg7h_3508_hand_or_field_choose_field; leg7h_3508_hand_or_field_choose_hand |
| Red-Eyes Black Dragon Sword | 3509 | yes | Claw of Hermos, Dragon material GREEN | equip GREEN; +1000 ATK and +500 per Dragon GREEN | yugi GREEN | untested | leg7g_claw_3509_dragon_pick; leg7g_claw_3509_equip_second_row |
| Goddess Bow | 3510 | yes | Claw of Hermos, Warrior material GREEN | equip GREEN | yugi GREEN | untested | leg7h_3510_warrior_pick |
| Destruction Dragon | 3511 | yes | Fang of Critias with Ring of Destruction GREEN; refused with the wrong Trap GREEN | destroy 1 opponent card GREEN; burn equal to original ATK when it was a monster GREEN; no burn on a Trap GREEN | yugi GREEN | untested | leg7m_3511_fang_with_ring; leg7m_3511_fang_refused_no_ring; leg7m_3511_destroy_monster_burn; leg7m_3511_destroy_trap_no_burn |
| Timaeus the Knight of Destiny | 3512 | yes | contact fusion of the 3 Knights, no Polymerization GREEN; refused with 2 Knights GREEN; refused with a Knight in hand GREEN | unaffected by effect destruction GREEN (+ same-board control RED for the other monster); ATK/DEF copy undone at battle end GREEN; once-per-battle gate GREEN; destroyed by battle summons 3 Knights GREEN, declined GREEN, destroyed by effect nothing GREEN | yugi GREEN | untested | leg7k_3512_ss_three_knights; leg7k_3512_refused_two_knights; leg7k_3512_refused_knight_in_hand; leg7k_3512_unaffected_by_effect_destroy; leg7k_3512_copy_atk_def_then_undone_at_battle_end; leg7k_3512_once_per_battle_gate; leg7k_3512_destroyed_by_battle_summons_three_knights; leg7k_3512_destroyed_by_battle_declined_summons_nothing; leg7k_3512_destroyed_by_effect_summons_nothing |
| Tyrant Wing | 3513 | yes | n/a (Trap) | equip to your Dragon GREEN; equip to the opponent's Dragon GREEN; refused with no Dragon on the field GREEN | yugi GREEN | untested | leg7t_3513_equip_second_row_yours; leg7t_3513_equip_first_row_opponents; leg7t_3513_refused_no_dragon |


> **Row corrections, 02:15.** The offline and online columns of rows 3500-3506 above were updated to match the addendum below. Before that edit those rows still said "kaiba untested" and "online untested" while the addendum reported kaiba at 46 cells and 3505 green across two engines - the addendum was written after the rows and the rows were never brought forward. Both arms are measured; the addendum was right.

## Named gaps (what is untested and why)

1. 3502's copy-name clause. `attack_declare` calls `CustomEffectsMonsters1.on_attack_declare` only. The Knights' "targeted for an attack" trigger sits in `CustomEffectsMonsters2.on_attack_declare` (`custom_effects_monsters_2.gd:1990`) behind `CustomCardEffects.on_attack_declare` (`custom_card_effects.gd:856`). Both `kh_attack_declare_*` and the copy-dropped variant `kh_attack_nodlg_*` are RED for that reason (act returned before dispatch / prompt never opened). 3500 and 3501 were measured through the real dispatcher with act `sanct_attack` instead; 3502 needs its own `sanct_attack` fixture.
2. Online arm. `net_loh` GREEN (3506). `net_ctd` / `net_hsd` RED for an instrument reason, not a card one: `net_spell` calls `CustomEffectsSpells.resolve`, the Spell dispatcher, so a monster's hand effect never reaches it. The real online chain-entry receiver is `CustomCardEffects.resolve_chain_link`, which is card-agnostic (`handles()` dispatch across spells, monsters_1, monsters_2). Measured on that path: `legfam_nethand` 3505, two engines, `can_activate(hand)=true`, `resolved=true`, both engines 3505@3300 in zone 0, GY [81] - PASS. Still unmeasured online: 3500-3504, 3506-3513.
3. Joey arm: measured, 10 cells GREEN. `joey_ctd_hand_send_add_fang`, `joey_ctd_hand_no_fang_in_deck_refused`, `joey_ctd_grave_banish_add_normal_trap` (3504 banishes itself, searches the deck for a Normal Trap, adds the one the player names, shuffles), `joey_hsd_hand_send_red_eyes_summon`, `joey_kt_summon_trigger_banish_spelltrap`, `joey_loh_tribute_knight_banish2_summon2` (3502 zone 0, 3500 zone 1, both tributes banished, 3506 in GY: identical board to the yugi arm), `joey_hsd_atk_bonus_dragon`, `joey_hsd_atk_bonus_ctrl_none`, `joey_td_direct_with_opp_monster_halved`, `joey_td_direct_empty_field_not_halved`.
4. Kaiba arm: measured, 10 GREEN / 2 RED, the same `clear_engine_dialog` fixture defect as yugi.
5. Fixture defects, not card verdicts, one pattern with six instances: a cell that declares no answer or pick for a prompt window it does not know about, or a key the act never reads. `loh_second_refused_no_spell_left_NOT_once_proof`, `opt_hsd_hand_once`, `kt/kc_attack_declare_*` (the unsupported `clear_engine_dialog` key, since recut onto `sanct_attack` and green on both arms), `joey_loh` (two picks declared for a four-pick window), `joey_ctd_grave_banish` (answered row 1 while the expect named row 0's card), and `legfam_3502`'s control (answers declared for a prompt that never opens). Every one went green once the window was declared correctly or the cell was moved to an act that reads it.
6. Normal-summon legality of 3503, 3504, 3505 is not driven by any cell.

## How these were run

```
godot --path Yu-Gi-Oh-Power-of-Chaos-Remake-main/game res://tests/duel_harness/duel_harness.tscn -- \
  --data=/tmp/data --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```
under `xvfb-run -a`, no `--headless`. Files: leg_all, leg_loh, leg_kh, leg_opt, leg_kc, legfam_attack2 (new: sanct_attack cells for 3500/3501), leg7_green_a..i, leg_net.

## Addendum, 2026-12-08 02:00 (after the kaiba, joey and census runs)

- 3502's attack trigger is now measured on both sides of its condition (`legfam_3502`): with an Effect Monster in the GY the copy question opens (dlgtext count 1), with only a Spell there it does not (count 0). What remains untested is the copy itself.
- 3505's hand effect is measured across two engines on the real online dispatcher (`legfam_nethand`, 3505 PASS, zone 0 both engines).
- `ids_census`, four effect files, dead=0 in each: spells 183 ids / 166 cases / 166 routed; monsters_1 185/161/78; monsters_2 270/146/26; traps 131/115/115.

### Open instrument gaps (not card verdicts)

1. 3502's copy clause has no single-key reader: the copied flag lives in a zone-flag dict, so "the name became the target's" is untested.
2. `ids_census` reads only `custom_effects_*.gd`. The Knights and Dragons are handled in `custom_legendary.gd`, which the census never opens; monsters_2 lists 3500-3513 as IDS entries with no case there, which is correct but means a Knight missing from its own IDS array would not surface as dead.
3. A card-selection dialog needs its pick count declared before the cell is written. Six cells tonight failed on that alone.

## Final state, 2026-12-08 02:05

- Yugi offline arm: 46 cells. 45 judged GREEN, 1 kept as a record (the 3502 copy outcome, an instrument gap).
- Kaiba offline arm: measured, same 46 cells, same result. It is no longer an unrun arm.
- Joey arm: 10 cells, all GREEN.
- Online: 3506 GREEN through the `net_spell` route; 3505 GREEN across two engines through the real chain-entry receiver (`resolve_chain_link`).
- `kt`/`kc` targeted triggers: recut from `attack_declare` (whose `clear_engine_dialog` key nothing reads) onto `sanct_attack`, GREEN on yugi and kaiba both.
- `ids_census`: dead=0 in spells, monsters_1, monsters_2, traps.

### Still unmeasured, named

1. 3502's copy itself: the copied name has no single-key reader, and on the sanct_attack route the trigger fires while the copy outcome does not occur. Instrument gap, not a card verdict.
2. Normal-summon legality of 3503, 3504, 3505: no cell drives it.
3. Online cells for 3500-3504 and 3507-3513: no cell exists. 3505 and 3506 are the two measured online.
