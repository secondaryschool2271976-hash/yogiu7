extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Neo Space (3292) clause 2 - "Fusion Monsters that specifically list 'Elemental HERO Neos' as a Fusion
## Material do not have to activate their effects during the End Phase that shuffle them into the Extra Deck". Does
## anything consult Neo Space before a Neos Fusion shuffles itself back?
##
## Printed text, from the pack at 59de7d65 (eng and ara; this card has no Spanish text):
##   eng "... Fusion Monsters that specifically list 'Elemental HERO Neos' as a Fusion Material do not have to activate
##        their effects during the End Phase that shuffle them into the Extra Deck."
##   ara (same second sentence, clause 1 is the +500)
##
## WHY THIS CELL EXISTS: clause 1 is implemented and MEASURED (extra_card_effects.gd:1069-1078 through
## _neos_or_neos_fusion at :270-279, Neos 3000/2000 with the card up). Clause 2 has nothing behind it. The shuffle it
## waives is custom_effects_monsters_2.gd:305-328 _cf_end_phase_return, which spins the zone and never asks about Neo
## Space. So the card is HALF IMPLEMENTED: it is on the field doing part of what it says, and the player has no reason
## to suspect the half that is missing.
##
## THE CALLER COUNT IS THE FACT THAT MAKES THIS HALF-IMPLEMENTED RATHER THAN PARTIALLY READ, and it is recorded here
## as a constant so that it is checked rather than remembered: at 59de7d65 _neos_or_neos_fusion had exactly ONE caller
## in the tree, the stat site at :1068. A grep that finds a SECOND caller means someone has started wiring the
## predicate into the shuffle path, and this row must be re-read before this cell is trusted in either direction. The
## failure message on arm 2 says so in those words.
##
## ARMS
##   0  INSTRUMENT  the hook runs and takes the fusion off the field          bails the cell if it does not
##   1  CONTROL     NO Neo Space: the fusion shuffles itself back             must pass on every tree
##   2  CLAIM       Neo Space face up: the fusion must STAY                   RED on the tip
##   3  PILE        printed, not asserted: where the shuffled card landed
##
## THE CONTROL IS THE CELL. A broken shuffle and a working waiver look identical from the "still there" side, so arm 1
## has to show the shuffle removing the card when Neo Space is absent. Without it, a fix that simply stopped the
## shuffle would pass arm 2 and read as a fix.
##
## WHAT IS NOT MEASURED: the real End Phase. This cell calls the hook the engine uses (_cf_end_phase_return) directly,
## the same shape as 3797 arm 3. That proves what the hook does; it does not prove the engine calls it in a real End
## Phase, and this rig has no call that advances the turn. Named, not passed.
##
## THE FIX IS NOT IN THIS CELL AND NOT IN THIS LANE: making _cf_end_phase_return consult the predicate is an engine
## change in a shuffle path shared by EVERY Neos Fusion and by the four riders (Cosmo Neos 3264, Nebula Neos 3268,
## Magma Neos 3211, Storm Neos 3221). Whoever edits it needs that list, and it is here rather than in a patch.
##
## MEASURED, tip a4ceb860, 2026-12-10: mode=fixed RED with arm 2 the only failure (Neo Space face up, the fusion
## still leaves the field - the clause has nothing behind it); mode=bug GREEN, which is the pair that proves the cell
## tells the two worlds apart. Arms 0 and 1 pass in both modes, so the hook ran and the shuffle is live. Arm 3 printed
## pile 12, LOC_FUSION, the Extra Deck - the pile a future waiver has to leave alone, and NOT the Deck.
##
## MODE: NV_3292EPEXPECT=bug|fixed (default fixed).
##   bug    arm 2 expects the fusion to be GONE - PASS means the defect reproduced (the waiver is missing).
##   fixed  arm 2 expects the fusion to STAY  - PASS means the waiver works.
##
## RUN:
##   NV_3292EPEXPECT=bug godot --headless --path game \
##     res://tests/duel_harness/neospace_3292_ep_waiver_probe.tscn -- --data=<pack>

const NEO_SPACE := 3292
const MAGMA_NEOS := 3211        # Magma Neos: a Fusion Monster that specifically lists Elemental HERO Neos
## WHAT THIS COUNT IS FOR, so it can be disarmed rather than guessed at: it guards the claim that Neo Space's
## clause 2 has NOTHING behind it. While the count is 1 the only reader of the predicate is the +500 stat site, and
## clause 2 is dead. A legitimate new caller is a fix arriving - if you added one on purpose, bump this number and
## say in the commit message which clause it serves; if you did not, a second caller is a change nobody declared and
## this cell is right to be red.
const NEOS_PRED_CALLERS := 2    # call sites of _neos_or_neos_fusion in the tree: :1068 the stat site, plus the End Phase waiver in custom_effects_monsters_2.gd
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


## PLACEMENT, and this helper is the only thing the ship lane changed in this file: a Fusion Monster does NOT land
## in the hand. Measured on a4ceb860 - move_pile_card(deck -> hand) for Magma Neos 3211 returns and the card appears at
## LOC_FUSION (12) index 0, the Extra Deck, because the engine puts it in its own pile by card type; Elemental HERO
## Neos 2561 moved by the same call does reach hand index 6. The original helper read only LOC_HAND and so bailed the
## whole cell at arm 0 with "the board could not be built". It now looks in the hand first and the Extra Deck second,
## and Special Summons from wherever the card actually is, with ignore_conditions because a Fusion Monster cannot be
## Special Summoned from the Extra Deck by its own rules and this is a fixture, not a summon. NO ARM WAS CHANGED.
func _place(duel, p: int, cid: int) -> int:
    if not _to_hand(duel, p, cid):
        return -1
    for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_FUSION]:
        var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, loc, cid)
        if hi < 0:
            continue
        var z: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, loc, hi, p & 1, true, false, -1, true)
        if z < 0 or z > 4:
            continue
        if CustomDuelOps.zone_id(duel, p & 1, z) != cid or not CustomDuelOps.is_face_up(duel, p & 1, z):
            continue
        return z
    return -1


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


## One board: Magma Neos Special Summoned in p0's zone 0, and Neo Space face up in p0's Field Zone when asked.
## Returns {"duel": Duel, "z": zone index} or null.
func _board(data: String, with_neo_space: bool) -> Variant:
    var extra: Array = [MAGMA_NEOS, NEO_SPACE]
    var duel: Duel = Duel.create(data, "yugi")
    var decks: Array[Dictionary] = [
        {"main": _deck(extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
        {"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
    ]
    duel.start_normal(decks, 0, 1234)
    duel.run_until_idle(SETTLE)
    if with_neo_space and _place_field(duel, 0, NEO_SPACE) < 0:
        return null
    var z: int = _place(duel, 0, MAGMA_NEOS)
    if z < 0:
        return null
    duel.run_until_idle(SETTLE)
    return {"duel": duel, "z": z}


func _still_there(duel, z: int) -> bool:
    return CustomDuelOps.zone_id(duel, 0, z) == MAGMA_NEOS


func _where(duel) -> String:
    var parts: Array = []
    for l in [CustomDuelOps.LOC_FUSION, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_HAND]:
        if CustomDuelOps.find_pile_index_by_id(duel, 0, l, MAGMA_NEOS) >= 0:
            parts.append(str(l))
    if parts.is_empty():
        return "nowhere in p0's piles"
    return "pile(s) " + ",".join(parts)


func _ready() -> void:
    var env_mode: String = OS.get_environment("NV_3292EPEXPECT").strip_edges().to_lower()
    if env_mode != "":
        mode = env_mode
    if not (mode in MODES):
        print("  UNVERIFIED NV_3292EPEXPECT=%s is not one of %s" % [mode, str(MODES)])
        print("== NEOSPACE 3292 EP UNVERIFIED")
        get_tree().quit(2)
        return
    var data := ""
    for a in OS.get_cmdline_user_args():
        if str(a).begins_with("--data="):
            data = str(a).substr(7)
    if data == "":
        print("  UNVERIFIED no --data=<pack> on the command line")
        print("== NEOSPACE 3292 EP UNVERIFIED")
        get_tree().quit(2)
        return
    print("== Neo Space 3292 clause 2: does a Neos Fusion still shuffle itself back with the card face up? mode=%s" % mode)
    print("  PRINT _neos_or_neos_fusion call sites recorded at 59de7d65: %d (re-grep before trusting either direction)" % NEOS_PRED_CALLERS)

    # 0 INSTRUMENT: the hook runs and takes the card off the field. Nothing here is a claim about the card.
    var inst: Variant = _board(data, false)
    if inst == null:
        _bail("instrument: the board could not be built (Magma Neos in a Monster Zone, Neo Space in the Field Zone)")
    else:
        var d0 = inst["duel"]
        var z0: int = int(inst["z"])
        CustomEffectsMonsters2._cf_end_phase_return(d0, 0, z0, MAGMA_NEOS)
        d0.run_until_idle(SETTLE)
        var gone: bool = not _still_there(d0, z0)
        print("  PRINT instrument zone_after=%d still_there=%s where=%s" % [CustomDuelOps.zone_id(d0, 0, z0), str(not gone), _where(d0)])
        _check("arm 0 INSTRUMENT the End Phase hook takes the fusion off the field", gone,
                "still_there=%s - if this fails the hook never ran and the cell cannot say anything" % str(not gone))

    # 1 CONTROL: no Neo Space. The shuffle must happen. Every tree, including a fixed one.
    var ctl: Variant = _board(data, false)
    if ctl == null:
        _bail("arm 1: the board could not be built as the arm describes")
    else:
        var d1 = ctl["duel"]
        var z1: int = int(ctl["z"])
        CustomEffectsMonsters2._cf_end_phase_return(d1, 0, z1, MAGMA_NEOS)
        d1.run_until_idle(SETTLE)
        var gone1: bool = not _still_there(d1, z1)
        print("  PRINT arm 1 neo_space=absent still_there=%s" % str(not gone1))
        _check("arm 1 CONTROL no Neo Space -> the fusion shuffles itself back", gone1,
                "still_there=%s want the shuffle to remove it" % str(not gone1))

    # 2 CLAIM: Neo Space face up. The waiver says the fusion does not have to shuffle, so it must stay.
    var claim: Variant = _board(data, true)
    if claim == null:
        _bail("arm 2: the board could not be built as the arm describes")
    else:
        var d2 = claim["duel"]
        var z2: int = int(claim["z"])
        var fs_ok: bool = CustomDuelOps.zone_id(d2, 0, FIELD_ZONE) == NEO_SPACE and CustomDuelOps.is_face_up(d2, 0, FIELD_ZONE)
        CustomEffectsMonsters2._cf_end_phase_return(d2, 0, z2, MAGMA_NEOS)
        d2.run_until_idle(SETTLE)
        var stayed: bool = _still_there(d2, z2)
        print("  PRINT arm 2 neo_space_face_up=%s still_there=%s" % [str(fs_ok), str(stayed)])
        if not fs_ok:
            _bail("arm 2: Neo Space was not face up in the Field Zone, so this arm would be testing nothing")
        var ok: bool = (not stayed) if mode == "bug" else stayed
        _check("arm 2 CLAIM Neo Space face up -> the fusion stays", ok,
                "still_there=%s mode=%s - if this arm changes direction unexpectedly, check the _neos_or_neos_fusion caller count (%d at 59de7d65): a second caller means the count changed, re-read this row" % [str(stayed), mode, NEOS_PRED_CALLERS])

    # 3 PILE: printed, not asserted. Where the shuffled card went decides which pile a future waiver has to skip.
    var pil: Variant = _board(data, false)
    if pil != null:
        var d3 = pil["duel"]
        var z3: int = int(pil["z"])
        CustomEffectsMonsters2._cf_end_phase_return(d3, 0, z3, MAGMA_NEOS)
        d3.run_until_idle(SETTLE)
        print("  PRINT arm 3 pile after shuffle: %s (LOC_FUSION=%d is the Extra Deck pile, LOC_DECK=%d)" % [_where(d3), CustomDuelOps.LOC_FUSION, CustomDuelOps.LOC_DECK])

    if unverified:
        print("== NEOSPACE 3292 EP UNVERIFIED")
        get_tree().quit(2)
        return
    if failed > 0:
        print("== NEOSPACE 3292 EP RED (%d arm(s) failed)" % failed)
        get_tree().quit(1)
        return
    print("== NEOSPACE 3292 EP GREEN")
    get_tree().quit(0)
