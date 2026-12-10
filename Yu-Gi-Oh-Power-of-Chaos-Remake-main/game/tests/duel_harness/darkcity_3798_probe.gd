extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Dark City at Midnight (3798) is a Field Spell in the pack with NO CODE behind it. Do its printed
## clauses do anything when the card is face up in the Field Zone?
##
## Printed text, from the pack at 59de7d65 (eng and ara; this card has no Spanish text):
##   eng "Each time you Special Summon a Level 8 or higher 'Destiny HERO' monster(s): Warrior monsters you control
##        gain 300 ATK. You can only use each of the following effects of 'Dark City at Midnight' once per turn.
##        During your Main Phase, if this card was activated this turn: You can add 1 'Destiny HERO' monster or 1 card
##        that mentions a 'Destiny HERO' monster by name from your Deck to your hand. If this card is destroyed: You
##        can Special Summon 1 'Destiny HERO' monster from your Deck (this is treated as a Special Summon with
##        'Clock Tower Prison')."
##   ara same three parts, "كل مرة تستدعي فيها وحشًا أو وحوش ... المستوى 8 أو أعلى ... 300 نقطة هجوم" etc.
##
## WHY THIS CELL EXISTS: the id 3798 does not appear anywhere in the game's .gd files except one test fixture list.
## Its pack row also says `custom_effect: false`, `card_shape: "spell"` (not spell_field) and `pack: 0`.
##
## ARMS
##   0  CONTROL   no Dark City, SS Plasma (a Level 8 Destiny HERO)   Warrior 1700/1600   every tree
##   1  CLAIM     Dark City up, SS Plasma                           Warrior 2000/1600   RED on the tip
##   2  GUARD     Dark City up, SS Celestial (Level 4 Destiny HERO)  Warrior 1700        a fix that ignores the Level fails here
##   3  GUARD     Dark City up, SS Plasma, read a Fiend              Fiend 1800/1700     a fix that boosts every monster fails here
##   4  CLAUSE 3  Dark City up, the card destroyed                   a Destiny HERO from the Deck arrives. MAY-BAIL: see below.
##
## ARM 4 IS A MAY-BAIL ARM. The clause is "you can", and an optional question does not queue in a headless run, so a
## red on arm 4 can mean either that the card has no code (what this cell expects on the tip) or that the effect is
## there and asks a question the headless rig cannot answer. If arm 4 is still red after a fix lands, check the ask
## path before calling the fix wrong. Arms 1 to 3 do not have that ambiguity.
##
## NOT MEASURED HERE: clause 2 (the Main Phase search, which also needs "activated this turn" and a Deck search
## window). Named, not passed.
##
## MODE: NV_3798EXPECT=bug|fixed (default fixed). bug expects the claim arms to fail.
##
## RUN:
##   NV_3798EXPECT=bug godot --headless --path game \
##     res://tests/duel_harness/darkcity_3798_probe.tscn -- --data=<pack>

const DARK_CITY := 3798
const PLASMA := 3683        # Destiny HERO - Plasma, Level 8, 1900/600
const CELESTIAL := 3641     # Destiny HERO - Celestial, Level 4, 1600/1400
const DREADMASTER := 3916   # Destiny HERO - Dreadmaster, Level 8, 0/0, the card arm 4 seeds in the Deck
const WARRIOR := 2764       # Warrior Dai Grepher, a Warrior, 1700/1600
const FIEND := 2708         # Opticlops, a Fiend and not a Warrior, 1800/1700
const FIELD_ZONE := 10
const SETTLE := 2500
## clause1: arms 0-3 only (the +300 rule) with clause 3 printed as SKIPPED instead of counted. That is the cell for
## the clause 1 patch; `fixed` still counts every arm, so nothing is hidden by default.
const MODES := ["bug", "fixed", "clause1"]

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


func _place(duel, p: int, cid: int) -> int:
    if not _to_hand(duel, p, cid):
        return -1
    var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
    if hi < 0:
        return -1
    var z: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1)
    if z < 0 or z > 4:
        return -1
    if CustomDuelOps.zone_id(duel, p & 1, z) != cid or not CustomDuelOps.is_face_up(duel, p & 1, z):
        return -1
    return z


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


## Builds the arm board: Warrior in zone 0, Fiend in zone 1, Dark City in the Field Zone when asked, then the trigger
## monster is Special Summoned last so the summon is the event the clause is about. Returns a Dictionary with the
## three zone indices, or null.
func _board(data: String, with_city: bool, trigger: int) -> Variant:
    var extra: Array = [WARRIOR, FIEND, trigger, DREADMASTER]
    if with_city:
        extra.append(DARK_CITY)
    var duel: Duel = Duel.create(data, "yugi")
    var decks: Array[Dictionary] = [
        {"main": _deck(extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
        {"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
    ]
    duel.start_normal(decks, 0, 1234)
    duel.run_until_idle(SETTLE)
    var zw: int = _place(duel, 0, WARRIOR)
    var zf: int = _place(duel, 0, FIEND)
    if zw < 0 or zf < 0:
        return null
    if with_city:
        if _place_field(duel, 0, DARK_CITY) < 0:
            return null
    else:
        if CustomDuelOps.zone_id(duel, 0, FIELD_ZONE) != 0:
            return null
    var zt: int = _place(duel, 0, trigger)
    if zt < 0:
        return null
    duel.run_until_idle(SETTLE)
    return {"duel": duel, "warrior": zw, "fiend": zf, "trigger": zt}


func _atk_of(data: String, name: String, with_city: bool, trigger: int, read: String, want: Array) -> void:
    var b: Variant = _board(data, with_city, trigger)
    if b == null:
        _bail("%s: the board could not be built as the arm describes" % name)
        return
    var z: int = int(b[read])
    var atk: int = CustomDuelOps.eff_atk(b["duel"], 0, z)
    var dfn: int = CustomDuelOps.eff_def(b["duel"], 0, z)
    print("  PRINT %s atk=%d def=%d" % [name, atk, dfn])
    _check(name, atk == int(want[0]) and dfn == int(want[1]),
            "%d/%d want %d/%d" % [atk, dfn, int(want[0]), int(want[1])])


func _ready() -> void:
    var env_mode: String = OS.get_environment("NV_3798EXPECT").strip_edges().to_lower()
    if env_mode != "":
        mode = env_mode
    if not (mode in MODES):
        print("  UNVERIFIED NV_3798EXPECT=%s is not one of %s" % [mode, str(MODES)])
        print("== DARKCITY 3798 UNVERIFIED")
        get_tree().quit(2)
        return
    var data := ""
    for a in OS.get_cmdline_user_args():
        if str(a).begins_with("--data="):
            data = str(a).substr(7)
    if data == "":
        print("  UNVERIFIED no --data=<pack> on the command line")
        print("== DARKCITY 3798 UNVERIFIED")
        get_tree().quit(2)
        return
    print("== Dark City at Midnight 3798: is the +300 to Warriors there? mode=%s" % mode)

    var claim: int = 1700 if mode == "bug" else 2000
    # 0 CONTROL: no Dark City on the field.
    _atk_of(data, "arm 0 CONTROL no Dark City, SS Plasma", false, PLASMA, "warrior", [1700, 1600])
    # 1 CLAIM: Dark City up, a Level 8 Destiny HERO is Special Summoned.
    _atk_of(data, "arm 1 CLAIM Dark City up, SS Plasma 3683", true, PLASMA, "warrior", [claim, 1600])
    # 2 GUARD: a Level 4 Destiny HERO must not trigger it.
    _atk_of(data, "arm 2 GUARD Dark City up, SS Celestial 3641 (Level 4)", true, CELESTIAL, "warrior", [1700, 1600])
    # 3 GUARD: the boost is for Warriors only.
    _atk_of(data, "arm 3 GUARD Dark City up, SS Plasma, read the Fiend", true, PLASMA, "fiend", [1800, 1700])

    if mode == "clause1":
        print("  PRINT arm 4 SKIPPED clause 3 has no code in this tree; run NV_3798EXPECT=fixed for the whole card")
    else:
        # 4 CLAUSE 3 (may-bail): the card is destroyed and a Destiny HERO must come out of the Deck.
        var b: Variant = _board(data, true, PLASMA)
        if b == null:
            _bail("arm 4: the board could not be built as the arm describes")
        else:
            var duel = b["duel"]
            var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, FIELD_ZONE)
            duel.run_until_idle(SETTLE)
            var arrived := -1
            for z in range(0, 5):
                if CustomDuelOps.zone_id(duel, 0, z) == DREADMASTER:
                    arrived = z
            var in_gy: bool = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_GRAVE, DARK_CITY) >= 0
            print("  PRINT arm 4 destroyed=%s city_in_gy=%s dreadmaster_zone=%d" % [str(destroyed), str(in_gy), arrived])
            if not destroyed or not in_gy:
                _bail("arm 4: the Field Spell was not destroyed into the GY, so the clause's condition was never met")
            else:
                _check("arm 4 CLAUSE 3 (may-bail) destroyed -> a Destiny HERO from the Deck", arrived >= 0,
                        "dreadmaster zone %d, want a monster zone" % arrived)

    if unverified:
        print("== DARKCITY 3798 UNVERIFIED")
        get_tree().quit(2)
        return
    if failed > 0:
        print("== DARKCITY 3798 RED (%d arm(s) failed)" % failed)
        get_tree().quit(1)
        return
    print("== DARKCITY 3798 GREEN")
    get_tree().quit(0)
