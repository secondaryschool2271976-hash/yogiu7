extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: does Neo Space (3292) first printed clause - "Elemental HERO Neos" and every Fusion Monster that lists it
## as material gain 500 ATK - actually do anything when the card is face up in the Field Zone?
## ANSWER, MEASURED ON 59de7d65: yes. Arm 1 reads 3000/2000 with the card up and 2500/2000 without. This cell began
## life as the red that was supposed to prove the card had no code; that reading was wrong and the run is what
## corrected it.
##
## Printed text, from the pack at 59de7d65 (eng and ara; this card has no Spanish text):
##   eng "Elemental HERO Neos" and all Fusion Monsters that specifically list "Elemental HERO Neos" as a Fusion
##       Material gain 500 ATK. Fusion Monsters that specifically list "Elemental HERO Neos" as a Fusion Material do
##       not have to activate their effects during the End Phase that shuffle them into the Extra Deck.
##   ara "نيوس، بطل العناصر" وكل وحوش الدمج التي تتضمن تحديدا ... 500 نقطة هجوم ... (same two clauses)
##
## WHY THIS CELL EXISTS: the id 3292 does NOT appear at its own aura site, and that is why the census called this card
## no-code. The aura is applied by a predicate that names the card's MEMBERS, not the card: the site is
## extra_card_effects.gd:1069-1078, which asks _neos_or_neos_fusion (defined at :270-279) about the monster being
## statted. So a grep for 3292 finds only the field-terrain map (custom_duel_ops.gd:2415-2417), the stays-on-field list
## (custom_effects_spells.gd:746) and its own pack row's `custom_effect: false`. All three readings are misleading, and
## a reader who greps 3292 today will meet them again: THE GREP WAS WRONG, and this cell is the run that proved it.
## Arm 1 reads 3000/2000 with the card face up and 2500/2000 without it.
##
## ARMS
##   0  CONTROL   Neos on the field, no Neo Space           2500/2000   must pass on every tree
##   1  CLAIM     Neo Space face up, Neos on the field      3000/2000   GREEN on 59de7d65; RED in NV_3292EXPECT=bug
##   2  GUARD     Neo Space face up, a Warrior that is not Neos  1700/1600  (a fix that boosts everything fails here)
##   3  RECORD    Neo Space face up, Neos ALIUS 2562        2400/1300   (NOT a guard and NOT a green: this pins the
##                                                                     Gemini simplification - see the note below)
##
## ARM 3 IS A RECORD, NOT A GUARD. It asserts 2400, which is 1900 under full rules plus the 500 it collects because
## extra_card_effects.gd:272 counts Alius 2562 as "Elemental HERO Neos" unconditionally. That shortcut exists because
## GEMINI IS NOT IMPLEMENTED in this tree: a whole-tree grep for gemini / double_summon / second_normal /
## second_summon / treated_as_effect returns no Gemini support at all, so Alius can never be Normal Summoned a second
## time and become its Effect Monster form, and without the shortcut the card would do nothing. The same assumption
## sits at custom_effects_monsters_2.gd:204-208 ([2561, 2562] as the Neos material) and monsters_1:1741. The arm is
## written as a record so the shortcut is PINNED: if someone narrows the membership or implements Gemini, this arm
## goes red and that person has to decide on purpose. 1900 under full rules; 2400 here because Gemini is not
## implemented and Alius would otherwise do nothing.
##
## THE GENERAL LESSON, since this file is the first one anyone opens: a RECORD arm pins a deliberate shortcut; a GUARD
## arm asserts a fact you have evidence for. Writing the second when you mean the first is how a cell reports a
## question as a finding. This arm was written as a guard asserting 1900 - that a Gemini placed by fixture reads its
## printed ATK - which nothing in the tree supported, and the run turned that assumption into the finding.
##
## The ATK and DEF are read through CustomDuelOps.eff_atk / eff_def, the same functions board() reads, so the numbers
## here are the numbers the board would show. The field zone itself is read through CustomDuelOps.zone_id(d, 0, 10),
## because board() does not return zone 10; the cell says so rather than pretending the field zone is a board read.
##
## NOT MEASURED HERE: the second printed clause (the End Phase shuffle), which needs the End Phase window and a Fusion
## Monster that lists Neos as material. Also not measured: any Fusion Monster's +500, because putting a Fusion on the
## field from the harness is its own setup and its own cell. Those are named, not passed.
##
## MODE: NV_3292EXPECT=bug|fixed (default fixed).
##   bug    arm 1 expects 2500 and arm 3 expects 1900 - PASS means the aura is absent, which is the control that
##          proves this cell can go red at all.
##   fixed  arm 1 expects 3000 and arm 3 expects 2400 - PASS means the aura is applied.
##
## HASHES AND HISTORY: the census run that corrected the no-code reading was md5 82f570b19238058cf699a53b8ac954e3,
## with arm 3 still written as a GUARD asserting 1900, so it came back RED on Alius. The header above was then
## corrected and arm 3 rewritten as the RECORD, and the cell was re-measured after both changes - 4/4 GREEN in
## mode=fixed, arm 1 and arm 3 FAIL in mode=bug, which is the control. This file cannot name its own md5; the commit
## that carries it names the bytes that ran and the md5 of the file as committed.
##
## RUN:
##   NV_3292EXPECT=bug godot --headless --path game \
##     res://tests/duel_harness/neospace_3292_aura_probe.tscn -- --data=<pack>

const NEO_SPACE := 3292
const NEOS := 2561          # Elemental HERO Neos, Level 7, 2500/2000
const NEOS_ALIUS := 2562    # Elemental HERO Neos Alius, Level 4, 1900/1300
const WARRIOR := 2764       # Warrior Dai Grepher, Level 4, 1700/1600, a Warrior that is not a Neos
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
    # The whole cell is about the card in the Field Zone, so say where it landed rather than assuming zone 10.
    if z != FIELD_ZONE or CustomDuelOps.zone_id(duel, p & 1, FIELD_ZONE) != cid or not CustomDuelOps.is_face_up(duel, p & 1, FIELD_ZONE):
        return -1
    return z


## One arm: one monster on p0's field, and Neo Space face up in p0's Field Zone when asked. Returns [atk, def] of the
## monster, or null when the board could not be built exactly as the arm describes.
func _arm(data: String, with_space: bool, monster: int) -> Variant:
    var extra: Array = [monster]
    if with_space:
        extra.append(NEO_SPACE)
    var duel: Duel = Duel.create(data, "yugi")
    var decks: Array[Dictionary] = [
        {"main": _deck(extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
        {"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
    ]
    duel.start_normal(decks, 0, 1234)
    duel.run_until_idle(SETTLE)
    var z: int = _place(duel, 0, monster)
    if z < 0:
        return null
    if with_space:
        if _place_field(duel, 0, NEO_SPACE) < 0:
            return null
    else:
        if CustomDuelOps.zone_id(duel, 0, FIELD_ZONE) != 0:
            return null
    # Nothing else on the board may be moving stats, or the arm would measure that instead of the Field Spell.
    for other in [2846, 2619, 2576, 2577, 2645, 2646, 2760, 3915, 3400, 3004]:
        if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
            return null
    if CustomDuelOps.is_skill_drain_active(duel):
        return null
    duel.run_until_idle(SETTLE)
    return [CustomDuelOps.eff_atk(duel, 0, z), CustomDuelOps.eff_def(duel, 0, z)]


func _run_arm(data: String, name: String, with_space: bool, monster: int, want: Array) -> void:
    var got: Variant = _arm(data, with_space, monster)
    if got == null:
        _bail("%s: the board could not be built as the arm describes" % name)
        return
    print("  PRINT %s atk=%d def=%d" % [name, int(got[0]), int(got[1])])
    _check(name, int(got[0]) == int(want[0]) and int(got[1]) == int(want[1]),
            "%d/%d want %d/%d" % [int(got[0]), int(got[1]), int(want[0]), int(want[1])])


func _ready() -> void:
    var env_mode: String = OS.get_environment("NV_3292EXPECT").strip_edges().to_lower()
    if env_mode != "":
        mode = env_mode
    if not (mode in MODES):
        print("  UNVERIFIED NV_3292EXPECT=%s is not one of %s" % [mode, str(MODES)])
        print("== NEOSPACE 3292 AURA UNVERIFIED")
        get_tree().quit(2)
        return
    var data := ""
    for a in OS.get_cmdline_user_args():
        if str(a).begins_with("--data="):
            data = str(a).substr(7)
    if data == "":
        print("  UNVERIFIED no --data=<pack> on the command line")
        print("== NEOSPACE 3292 AURA UNVERIFIED")
        get_tree().quit(2)
        return
    print("== Neo Space 3292: is the +500 to Elemental HERO Neos there? mode=%s" % mode)

    # 0 CONTROL: the card is not on the field, so nothing can boost Neos. This has to pass on every tree.
    _run_arm(data, "arm 0 CONTROL no Neo Space, Neos", false, NEOS, [2500, 2000])
    # 1 CLAIM
    var want_neos: int = 2500 if mode == "bug" else 3000
    _run_arm(data, "arm 1 CLAIM Neo Space up, Neos", true, NEOS, [want_neos, 2000])
    # 2 GUARD: a Warrior that is not a Neos must not gain.
    _run_arm(data, "arm 2 GUARD Neo Space up, Warrior Dai Grepher 2764", true, WARRIOR, [1700, 1600])
    # 3 RECORD: Alius 2562 collects the +500 because extra_card_effects.gd:272 counts it as Neos. This is the Gemini
    # simplification pinned as a record, not a claim that the aura is right for this card.
    var want_alius: int = 1900 if mode == "bug" else 2400
    print(("  NOTE arm 3 is a RECORD of the Gemini simplification: 1900 under full rules; %d here because Gemini is "
        + "not implemented and Alius would otherwise do nothing (extra_card_effects.gd:272)") % want_alius)
    _run_arm(data, "arm 3 RECORD Neo Space up, Neos Alius 2562 (Gemini simplification)", true, NEOS_ALIUS, [want_alius, 1300])

    if unverified:
        print("== NEOSPACE 3292 AURA UNVERIFIED")
        get_tree().quit(2)
        return
    # The file-level line names what each arm is, so a red here cannot read as "Neo Space does not work":
    #   arm 1 is the +500 aura claim; arm 2 is the not-a-Neos guard; arm 3 is the Gemini simplification record.
    if failed > 0:
        print("== NEOSPACE 3292 AURA RED (%d arm(s) failed; arm 1 = the aura claim, arm 2 = the not-Neos guard, arm 3 = the Gemini record)" % failed)
        get_tree().quit(1)
        return
    print("== NEOSPACE 3292 AURA GREEN (arm 1 aura claim, arm 2 not-Neos guard, arm 3 Gemini record at %d)" % want_alius)
    get_tree().quit(0)
