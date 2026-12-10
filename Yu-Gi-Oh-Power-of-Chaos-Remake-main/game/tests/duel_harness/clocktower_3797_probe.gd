extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Clock Tower Prison (3797) is a Field Spell in the pack with NO CODE behind it. Its printed clauses all
## live on counters the card itself is supposed to place. Does anything happen when it is face up and destroyed?
##
## Printed text, from the pack at 59de7d65 (eng and ara; this card has no Spanish text):
##   eng "Once per turn, during your opponent's Standby Phase: Place 1 Clock Counter on this card. While there are 4
##        or more Clock Counters on this card, you do not take any battle damage. If this card with 4 or more Clock
##        Counters is destroyed and sent to the GY: Special Summon 1 'Destiny HERO - Dreadmaster' from your hand or
##        Deck."
##   ara same three parts: "مرة واحدة في الدور، خلال مرحلة الوقوف لدى خصمك: ضع عدّاد ساعة واحد" etc.
##
## WHY THIS CELL EXISTS: the id 3797 does not appear anywhere in the game's .gd files except one test fixture list.
## Its pack row also says `custom_effect: false`, `card_shape: "spell"` (not spell_field) and `pack: 0`.
##
## THE SETUP IS PART OF THE MEASUREMENT, and it is the instrument: the 4 Clock Counters that clause 3 needs are placed
## by this cell with CustomDuelOps.add_counter, because nothing in the engine places them. Arm 0 proves the instrument
## can write a counter, read it back, destroy the Field Spell and see it land in the GY - so that the red on arm 2 is
## the card's absence and not a blind rig. The counters are written under BOTH counter kind names the engine has in
## use ("clock" for this card's own name, "spell" for the generic kind every existing counter card uses), so the arm
## does not depend on which kind an implementation chooses.
##
## 3797 IS THE ONLY DOOR TO 3916 DESTINY HERO - DREADMASTER. Nothing else in the tree Special Summons 3916, and
## Dreadmaster's own first sentence ("If this card is Special Summoned by Clock Tower Prison: ...") is dead until this
## card's destruction clause exists. So this cell is the before for two cards, not one.
##
## ARMS
##   0  INSTRUMENT  4 counters written and read back, the card destroyed into the GY   bails the cell if any step fails
##   1  CONTROL     the card destroyed with NO counters -> no Destiny HERO arrives     must pass on every tree
##   2  CLAIM       the card destroyed with 4 counters -> a Destiny HERO arrives       RED on the tip
##   3  CLAUSE 1    the opponent's Standby tick, called on the hook the engine uses     a counter appears   RED on the tip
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
## WHERE THE HANDLER WOULD GO, named and not written (this lane does not implement 3797):
##   clause 1  CustomEffectsSpells.on_standby_tick, custom_effects_spells.gd:2674 - the opponent's half is the
##             `pl != tp` guard the Mirage of Nightmare branch uses at :2685.
##   clause 2  CustomCardEffects.battle_damage_blocked, custom_card_effects.gd:1680.
##   clause 3  the own-destruction block in CustomCardEffects at custom_card_effects.gd:1356, where Mound of the Bound
##             Creator (2619) lives: `if cid == 3797 and not by_battle` plus a resolve_chain_link.
##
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
func _board(data: String, counters: int) -> Variant:
    var extra: Array = [CLOCK_TOWER, DREADMASTER]
    var duel: Duel = Duel.create(data, "yugi")
    var decks: Array[Dictionary] = [
        {"main": _deck(extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
        {"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
    ]
    duel.start_normal(decks, 0, 1234)
    duel.run_until_idle(SETTLE)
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
