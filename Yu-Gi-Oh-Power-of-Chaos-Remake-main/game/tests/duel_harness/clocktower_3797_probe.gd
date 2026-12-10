extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: does Clock Tower Prison (3797) do what it prints? All three clauses have code as of this commit, so this
## cell is the witness for the one that had none - the destruction clause that brings out 3916 - and for the counter
## clause read on the hook the engine actually calls.
##
## Printed text, from the pack at 59de7d65 (eng and ara; this card has no Spanish text):
##   eng "Once per turn, during your opponent's Standby Phase: Place 1 Clock Counter on this card. While there are 4
##        or more Clock Counters on this card, you do not take any battle damage. If this card with 4 or more Clock
##        Counters is destroyed and sent to the GY: Special Summon 1 'Destiny HERO - Dreadmaster' from your hand or
##        Deck."
##   ara same three parts: "مرة واحدة في الدور، خلال مرحلة الوقوف لدى خصمك: ضع عدّاد ساعة واحد" etc.
##
## WHY THIS CELL EXISTS: on 2026-12-09 the id 3797 appeared nowhere in the game's .gd files except one test fixture
## list, and its pack row says `custom_effect: false`, `card_shape: "spell"` (not spell_field), `pack: 0`. Clauses 1 and
## 2 have since landed; clause 3 is the one this commit writes, and this cell is its before and after.
##
## THE SETUP IS PART OF THE MEASUREMENT, and it is the instrument: the 4 Clock Counters that clause 3 needs are placed
## by this cell with CustomDuelOps.add_counter, because nothing in the engine places them. Arm 0 proves the instrument
## can write a counter, read it back, destroy the Field Spell and see it land in the GY - so that the red on arm 2 is
## the card's absence and not a blind rig. The counters are written under BOTH counter kind names the engine has in
## use ("clock" for this card's own name, "spell" for the generic kind every existing counter card uses), so the arm
## does not depend on which kind an implementation chooses.
##
## 3797 IS THE CARD THAT NAMES 3916, and its clause 3 is the only implemented route to Dreadmaster in the tree.
## 3798 Dark City at Midnight can also bring a Destiny HERO out "treated as a Special Summon with Clock Tower
## Prison", but 3798 has no code either, so nothing in the tree summons 3916 today and this clause is the door.
##
## ARMS
##   0  INSTRUMENT  4 counters written and read back, the card destroyed into the GY   bails the cell if any step fails
##   1  CONTROL     the card destroyed with NO counters -> no Destiny HERO arrives     must pass on every tree
##   2  CLAIM       the card destroyed with 4 counters -> a Destiny HERO arrives       GREEN with clause 3
##   3  CLAUSE 1    the opponent's Standby tick, called on the hook the engine uses     a counter appears   GREEN:
##                  clause 1 landed at custom_effects_spells.gd:2674, so this arm is a regression guard now and not a
##                  claim. It read RED when this header was first written, which is why the line was corrected in the
##                  same commit rather than left to report a red about a clause that works.
##   4  CLAUSE 3    the same board with Dreadmaster in the HAND and none in the Deck   it arrives and the hand
##                  copy is gone   the hand half of "from your hand or Deck"   GREEN with clause 3
##
## WHAT ARM 2 DOES AND DOES NOT MEASURE, said plainly because the difference is the whole report: the 4 counters are
## written by the instrument. Arm 2 measures the DESTRUCTION clause, not the counter clause, and it says nothing about
## whether counters ever appear by themselves. Arm 3 is the counter clause, and it measures it through
## CustomEffectsSpells.on_standby_tick(duel, 1) - the hook the engine itself calls for a Standby Phase, with the
## opponent as the turn player. What arm 3 does NOT prove is that the engine fires that hook during a real opponent's
## Standby Phase, because this rig has no call that advances the turn. That last link stays unmeasured and is named,
## not passed.
##
## NOT MEASURED HERE: clause 2 (no battle damage while 4 or more counters are on the card), which needs a battle and
## therefore its own board.
##
## WHERE EACH CLAUSE LIVES, read off the tree and not off this header's first draft (two of the three lines below
## were wrong in that draft, and a stale header that predicts a RED is worse than a stale comment because the red is
## believed):
##   clause 1  CustomEffectsSpells.on_standby_tick, custom_effects_spells.gd:2702, the `pl != tp` half.
##   clause 2  CustomDuelOps.clock_tower_no_battle_damage, custom_duel_ops.gd:3552, called from
##             battle_damage_final at :3614 and :3616 - the only battle-damage path with callers. There is no
##             `battle_damage_blocked` in the tree; custom_card_effects.gd:1680 is attack TARGETING.
##   clause 3  CustomEffectsSpells.on_field_spell_destroyed, custom_effects_spells.gd:4146 - the Field Spell
##             destruction dispatcher, called from the top of CustomCardEffects.on_destroyed at
##             custom_card_effects.gd:1317 when the destroyed zone is LOC_FIELD_SPELL. It is NOT in the 2619 Mound
##             block and not in the monster dispatch at the top of that function, which a Field Spell never reaches.
##             The counters are read there because that call lands before destroy_zone's clear_zone_state
##             (custom_duel_ops.gd:3346); the handler is CustomEffectsSpells._clock_tower_dreadmaster
##             (custom_effects_spells.gd:1029) via resolve()'s 3797 branch (:1743).
##
## Arms 5 and 6 are release regressions: ordinary resolution never summons, and the Core Set offer
## permits flipping the card without offering a face-up ignition. This scene uses Yugi; Joey is not measured.
## MODE: NV_3797EXPECT=bug|fixed (default fixed). bug expects arm 2 to fail.
##
## RUN:
##   NV_3797EXPECT=bug godot --headless --path game \
##     res://tests/duel_harness/clocktower_3797_probe.tscn -- --data=<pack>

const CLOCK_TOWER := 3797
const DREADMASTER := 3916   # Destiny HERO - Dreadmaster, the card clause 3 summons out of the hand or Deck
const COUNTER_KINDS := ["clock", "spell"]
const FIELD_ZONE := 10
const SETTLE := 2500
const MODES := ["bug", "fixed"]

var failed := 0
var unverified := false
var mode := "fixed"


func _check(label: String, ok: bool, detail: String) -> void:
    if ok:
        print("  OK   %s (%s)" % [label, detail])
    else:
        failed += 1
        print("  FAIL %s (%s)" % [label, detail])


func _bail(why: String) -> void:
    unverified = true
    print("  UNVERIFIED %s" % why)


func _deck(extra: Array) -> PackedInt32Array:
    var mainc: PackedInt32Array = _filler()
    for c in extra:
        mainc.append(int(c))
    return mainc


func _to_hand(duel, p: int, cid: int) -> bool:
    for l in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
        var i: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, l, cid)
        if i < 0:
            continue
        return CustomDuelOps.move_pile_card(duel, p & 1, l, i, p & 1, CustomDuelOps.LOC_HAND) > 0
    return CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid) >= 0


func _place_field(duel, p: int, cid: int) -> int:
    if not _to_hand(duel, p, cid):
        return -1
    var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
    if hi < 0:
        return -1
    var z: int = CustomDuelOps.set_st_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1, true)
    if z < 0:
        return -1
    if z != FIELD_ZONE or CustomDuelOps.zone_id(duel, p & 1, FIELD_ZONE) != cid or not CustomDuelOps.is_face_up(duel, p & 1, FIELD_ZONE):
        return -1
    return z


## One board: Clock Tower Prison face up in p0's Field Zone, Dreadmaster seeded in p0's Deck, and `counters` Clock
## Counters written by the instrument. Returns the duel, or null.
func _board(data: String, counters: int, dm_in_hand := false) -> Variant:
    var extra: Array = [CLOCK_TOWER, DREADMASTER]
    var duel: Duel = Duel.create(data, "yugi")
    var decks: Array[Dictionary] = [
        {"main": _deck(extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
        {"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
    ]
    duel.start_normal(decks, 0, 1234)
    duel.run_until_idle(SETTLE)
    if dm_in_hand and not _to_hand(duel, 0, DREADMASTER):
        return null
    if _place_field(duel, 0, CLOCK_TOWER) < 0:
        return null
    if counters > 0:
        for kind in COUNTER_KINDS:
            CustomDuelOps.add_counter(duel, 0, FIELD_ZONE, kind, counters)
    duel.run_until_idle(SETTLE)
    return duel


func _counters(duel) -> Array:
    var out: Array = []
    for kind in COUNTER_KINDS:
        out.append(CustomDuelOps.get_counter(duel, 0, FIELD_ZONE, kind))
    return out


func _dreadmaster_zone(duel) -> int:
    for z in range(0, 5):
        if CustomDuelOps.zone_id(duel, 0, z) == DREADMASTER:
            return z
    return -1


func _ready() -> void:
    var env_mode: String = OS.get_environment("NV_3797EXPECT").strip_edges().to_lower()
    if env_mode != "":
        mode = env_mode
    if not (mode in MODES):
        print("  UNVERIFIED NV_3797EXPECT=%s is not one of %s" % [mode, str(MODES)])
        print("== CLOCKTOWER 3797 UNVERIFIED")
        get_tree().quit(2)
        return
    var data := ""
    for a in OS.get_cmdline_user_args():
        if str(a).begins_with("--data="):
            data = str(a).substr(7)
    if data == "":
        print("  UNVERIFIED no --data=<pack> on the command line")
        print("== CLOCKTOWER 3797 UNVERIFIED")
        get_tree().quit(2)
        return
    print("== Clock Tower Prison 3797: does a destroyed card with 4 counters bring out a Destiny HERO? mode=%s" % mode)

    # 0 INSTRUMENT: the counter write/read, the destruction and the GY placement all work. Nothing here is a claim
    # about the card; if it fails the cell cannot say anything about the card at all.
    var inst: Variant = _board(data, 4)
    if inst == null:
        _bail("instrument: the Field Spell could not be placed in the Field Zone")
    else:
        var read_back: Array = _counters(inst)
        print("  PRINT instrument counters read back=%s" % str(read_back))
        if int(read_back[0]) != 4 or int(read_back[1]) != 4:
            _bail("instrument: wrote 4 Clock Counters under both kinds and read %s, so the counter read cannot witness this clause" % str(read_back))
        else:
            var destroyed: bool = CustomDuelOps.destroy_zone(inst, 0, FIELD_ZONE)
            inst.run_until_idle(SETTLE)
            var in_gy: bool = CustomDuelOps.find_pile_index_by_id(inst, 0, CustomDuelOps.LOC_GRAVE, CLOCK_TOWER) >= 0
            print("  PRINT instrument destroyed=%s city_in_gy=%s" % [str(destroyed), str(in_gy)])
            _check("arm 0 INSTRUMENT counter write/read, destroy, GY", destroyed and in_gy,
                    "destroyed=%s in_gy=%s" % [str(destroyed), str(in_gy)])

    # 1 CONTROL: no counters, so clause 3's condition is not met and no Destiny HERO may appear. Every tree.
    var ctl: Variant = _board(data, 0)
    if ctl == null:
        _bail("arm 1: the board could not be built as the arm describes")
    else:
        var before: Array = _counters(ctl)
        CustomDuelOps.destroy_zone(ctl, 0, FIELD_ZONE)
        ctl.run_until_idle(SETTLE)
        var zc: int = _dreadmaster_zone(ctl)
        print("  PRINT arm 1 counters=%s dreadmaster_zone=%d" % [str(before), zc])
        _check("arm 1 CONTROL no counters -> no Destiny HERO", int(before[0]) == 0 and int(before[1]) == 0 and zc < 0,
                "counters=%s zone=%d want no counters and no monster" % [str(before), zc])

    # 2 CLAIM: 4 counters (written by the instrument) and the card destroyed.
    var claim: Variant = _board(data, 4)
    if claim == null:
        _bail("arm 2: the board could not be built as the arm describes")
    else:
        var n: Array = _counters(claim)
        CustomDuelOps.destroy_zone(claim, 0, FIELD_ZONE)
        claim.run_until_idle(SETTLE)
        var z2: int = _dreadmaster_zone(claim)
        print("  PRINT arm 2 counters=%s dreadmaster_zone=%d" % [str(n), z2])
        var ok: bool = (z2 < 0) if mode == "bug" else (z2 >= 0)
        _check("arm 2 CLAIM 4 counters + destroyed -> a Destiny HERO", ok,
                "counters=%s zone=%d mode=%s" % [str(n), z2, mode])

    # 3 CLAUSE 1: the standby tick, called on the hook the engine uses, with the opponent as the turn player.
    var tick: Variant = _board(data, 0)
    if tick == null:
        _bail("arm 3: the board could not be built as the arm describes")
    else:
        var before_tick: Array = _counters(tick)
        CustomEffectsSpells.on_standby_tick(tick, 1)
        tick.run_until_idle(SETTLE)
        var after_tick: Array = _counters(tick)
        print("  PRINT arm 3 counters before=%s after=%s" % [str(before_tick), str(after_tick)])
        var placed: bool = int(after_tick[0]) > int(before_tick[0]) or int(after_tick[1]) > int(before_tick[1])
        var ok3: bool = (not placed) if mode == "bug" else placed
        _check("arm 3 CLAUSE 1 opponent standby tick -> a counter on the card", ok3,
                "before=%s after=%s mode=%s" % [str(before_tick), str(after_tick), mode])

    # 4 CLAUSE 3, the HAND half: the printed text is "from your hand or Deck" and arm 2 only ever puts Dreadmaster
    # in the Deck. Same board, same route, the one copy in hand and none in the Deck, so arriving proves the hand
    # half; a Deck-only handler leaves this arm red while arm 2 stays green, which is what tells the two apart.
    var handb: Variant = _board(data, 4, true)
    if handb == null:
        _bail("arm 4: the board could not be built as the arm describes (Dreadmaster could not be put in the hand)")
    else:
        var in_hand_before: bool = CustomDuelOps.find_pile_index_by_id(handb, 0, CustomDuelOps.LOC_HAND, DREADMASTER) >= 0
        var n4: Array = _counters(handb)
        CustomDuelOps.destroy_zone(handb, 0, FIELD_ZONE)
        handb.run_until_idle(SETTLE)
        var z4: int = _dreadmaster_zone(handb)
        var in_hand_after: bool = CustomDuelOps.find_pile_index_by_id(handb, 0, CustomDuelOps.LOC_HAND, DREADMASTER) >= 0
        var deck_has: bool = CustomDuelOps.find_pile_index_by_id(handb, 0, CustomDuelOps.LOC_DECK, DREADMASTER) >= 0
        print("  PRINT arm 4 counters=%s in_hand_before=%s dreadmaster_zone=%d in_hand_after=%s deck_has=%s" % [str(n4), str(in_hand_before), z4, str(in_hand_after), str(deck_has)])
        var ok4: bool = (z4 < 0) if mode == "bug" else (in_hand_before and z4 >= 0 and not in_hand_after)
        _check("arm 4 CLAUSE 3 Dreadmaster in the HAND -> it arrives and the hand copy is gone", ok4,
                "in_hand_before=%s zone=%d in_hand_after=%s deck_has=%s mode=%s" % [str(in_hand_before), z4, str(in_hand_after), str(deck_has), mode])

    # 5 ORDINARY ACTIVATION: run the real custom chain resolver with the context of an ordinary Field Spell
    # activation rather than the destruction-only flag. The board deliberately has a legal Dreadmaster in Deck.
    # With the 3797 resolve guard removed, this identical arm summons it, so a static board cannot pass by accident.
    var normal: Variant = _board(data, 0)
    if normal == null:
        _bail("arm 5: ordinary activation board could not be built")
    else:
        var ready: bool = CustomDuelOps.find_pile_index_by_id(normal, 0, CustomDuelOps.LOC_DECK, DREADMASTER) >= 0
        var handled: bool = CustomCardEffects.resolve_chain_link(normal, 0, CLOCK_TOWER, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE, {})
        normal.run_until_idle(SETTLE)
        var stays: bool = CustomDuelOps.find_pile_index_by_id(normal, 0, CustomDuelOps.LOC_DECK, DREADMASTER) >= 0
        var za: int = _dreadmaster_zone(normal)
        _check("arm 5 ORDINARY RESOLUTION Field Spell activation does not summon Dreadmaster", ready and handled and stays and za < 0,
                "in_deck_before=%s handled=%s in_deck_after=%s dreadmaster_zone=%d" % [str(ready), str(handled), str(stays), za])

    # 6 SET MENU: test the engine's face-down Field Zone descriptor, then test the same card face-up so the
    # new registry row cannot make it offer a second, nonprinted ignition.
    var setb: Variant = _board(data, 0)
    if setb == null:
        _bail("arm 6: face-down Field Spell board could not be built")
    else:
        var e: Variant = setb
        var z_addr: int = DuelMem.zone(0, FIELD_ZONE)
        var f: int = e.m.u16(z_addr + 6)
        e.m.set_u16(z_addr + 6, f & ~2)
        var down: int = e.f551cb0(0, FIELD_ZONE, 0)
        e.m.set_u16(z_addr + 6, f)
        var up: int = e.f551cb0(0, FIELD_ZONE, 0)
        _check("arm 6 SET FIELD SPELL can activate while face-down, no face-up ignition", down == 1 and up == 0,
                "face_down_offer=%d face_up_offer=%d" % [down, up])

    if unverified:
        print("== CLOCKTOWER 3797 UNVERIFIED")
        get_tree().quit(2)
        return
    if failed > 0:
        print("== CLOCKTOWER 3797 RED (%d arm(s) failed)" % failed)
        get_tree().quit(1)
        return
    print("== CLOCKTOWER 3797 GREEN")
    get_tree().quit(0)
