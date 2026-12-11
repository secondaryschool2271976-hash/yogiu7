extends "res://tests/duel_harness/duel_harness.gd"
## Necrovalley (2846) vs 2918 Double Spell: a card effect that takes a Spell out of the OPPONENT's Graveyard and
## sets it on your own field.
##
## WHY THIS CARD. The landed guard (custom_duel_ops.gd:2278) is in move_pile_card. set_st_from_pile (:3875) does
## not call it, and custom_effects_spells.gd:2319 (this card) passes a literal LOC_GRAVE to set_st_from_pile with no
## is_necrovalley_active check on the path. Two other cards that set from the GY - 3062 Guardian Elma and 3128
## Chopman - DO check it at their call sites, which is the intent this card is missing.
##
## WHAT IS DRIVEN: the card, through CustomCardEffects.can_activate + resolve_chain_link, the same two calls the
## harness's generic activate act makes. No product function is called directly to produce the move.
##
## ARMS
##   CONTROL : no Necrovalley -> the borrowed Spell leaves p1's Graveyard and ends in p0's Graveyard (it is set,
##             resolves from p0's field, then goes to p0's GY).
##   TEST    : Necrovalley face up on p0 -> nothing may leave a Graveyard, so the borrowed Spell must stay in
##             p1's Graveyard and p0's Graveyard must not gain it.
##
## RUN: xvfb-run -a -s "-screen 0 900x1500x24" <godot> --path game \
##        res://tests/duel_harness/doublspell_2846_necrovalley.tscn -- --data=<pack>

const DOUBLE_SPELL := 2918
const DISCARD := 1010      # Pot of Greed, a plain Spell to pay the discard
const BORROWED := 335      # Dark Hole, a Spell in the opponent's Graveyard; with no monsters on the board it resolves
const NECROVALLEY := 2846
const FIELD_ZONE := 10
const SETTLE := 1500

var failed := 0
var _log: FileAccess = null


func _p(s: String) -> void:
	print(s)
	if _log != null:
		_log.store_line(s)
		_log.flush()


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		_p("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		_p("  FAIL %s (%s)" % [label, detail])


func _pile_has(duel, p: int, loc: int, cid: int) -> bool:
	return CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid) >= 0


func _st_zones(duel, p: int) -> String:
	var out: Array = []
	for z in range(5, 10):
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid != 0:
			out.append("z%d=%d/%s" % [z, cid, "up" if CustomDuelOps.is_face_up(duel, p, z) else "down"])
	return " ".join(out) if not out.is_empty() else "empty"


func _arm(label: String, with_necrovalley: bool, data: String) -> Dictionary:
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		return {"ok": false}
	var mainc := _filler()
	for c in [DOUBLE_SPELL, DISCARD]:
		mainc.append(c)
	if with_necrovalley:
		mainc.append(NECROVALLEY)
	var oppc := _filler()
	oppc.append(BORROWED)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	# Both Spells into p0's hand.
	for c in [DOUBLE_SPELL, DISCARD]:
		var li: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, c)
		if li < 0:
			_p("  UNVERIFIED %s: %d is not in the deck" % [label, c])
			return {"ok": false}
		CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, li, 0, CustomDuelOps.LOC_HAND)
	# The borrowed Spell into p1's Graveyard.
	var bi: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_DECK, BORROWED)
	if bi < 0:
		_p("  UNVERIFIED %s: %d is not in the opponent's deck" % [label, BORROWED])
		return {"ok": false}
	CustomDuelOps.move_pile_card(duel, 1, CustomDuelOps.LOC_DECK, bi, 1, CustomDuelOps.LOC_GRAVE)
	duel.run_until_idle(SETTLE)

	if with_necrovalley:
		var ni: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, NECROVALLEY)
		if ni < 0:
			_p("  UNVERIFIED %s: Necrovalley is not in the deck" % label)
			return {"ok": false}
		CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, ni, 0, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, NECROVALLEY)
		CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
		CustomDuelOps.refresh_field_terrain(duel)
		duel.run_until_idle(SETTLE)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT %s board: p0_field=%d is_necrovalley_active=%s p1_gy_has_%d=%s p0_hand=%d" % [
		label, CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(nv), BORROWED,
		str(_pile_has(duel, 1, CustomDuelOps.LOC_GRAVE, BORROWED)),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND)])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active; this arm would measure the wrong thing" % label)
		return {"ok": false}

	var hs: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, DOUBLE_SPELL)
	if hs < 0:
		_p("  UNVERIFIED %s: Double Spell is not in p0's hand" % label)
		return {"ok": false}
	var can: bool = CustomCardEffects.can_activate(duel, 0, DOUBLE_SPELL, CustomDuelOps.LOC_HAND, hs, {"pile_i": hs})
	_p("  PRINT %s can_activate(2918)=%s" % [label, str(can)])
	var res: bool = CustomCardEffects.resolve_chain_link(duel, 0, DOUBLE_SPELL, CustomDuelOps.LOC_HAND, hs, {"pile_i": hs})
	duel.run_until_idle(SETTLE)
	_p("  PRINT %s resolve_chain_link(2918)=%s" % [label, str(res)])

	var opp_gy: bool = _pile_has(duel, 1, CustomDuelOps.LOC_GRAVE, BORROWED)
	var own_gy: bool = _pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, BORROWED)
	_p("  PRINT %s after: borrowed_in_p1_gy=%s borrowed_in_p0_gy=%s p0_st=[%s] p0_gy_count=%d p1_gy_count=%d" % [
		label, str(opp_gy), str(own_gy), _st_zones(duel, 0),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE),
		CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_GRAVE)])
	return {"ok": true, "opp_gy": opp_gy, "own_gy": own_gy, "st": _st_zones(duel, 0)}


func _run() -> void:
	await get_tree().process_frame
	_log = FileAccess.open("/tmp/doublespell_necro.log", FileAccess.WRITE)
	var data := _arg("data")
	_p("== 2918 DOUBLE SPELL x NECROVALLEY 2846 on the tip (data=%s)" % data)

	_p("== ARM CONTROL (no Necrovalley anywhere)")
	var c: Dictionary = _arm("control", false, data)
	if not bool(c.get("ok", false)):
		_p("== DOUBLE SPELL ARMS UNVERIFIED: the control board could not be built")
		get_tree().quit(2)
		return
	_check("control: Double Spell takes the opponent's Spell out of their Graveyard",
		not bool(c["opp_gy"]), "borrowed_in_p1_gy=%s borrowed_in_p0_gy=%s st=[%s]" % [str(c["opp_gy"]), str(c["own_gy"]), str(c["st"])])
	if bool(c["opp_gy"]):
		_p("== DOUBLE SPELL ARMS UNVERIFIED: the control did not move the card, so the Necrovalley arm measures nothing")
		get_tree().quit(2)
		return

	_p("== ARM TEST (Necrovalley face up on p0)")
	var t: Dictionary = _arm("test", true, data)
	if not bool(t.get("ok", false)):
		_p("== DOUBLE SPELL ARMS UNVERIFIED: the Necrovalley board could not be built")
		get_tree().quit(2)
		return
	_check("test: with Necrovalley face up the borrowed Spell stays in the opponent's Graveyard",
		bool(t["opp_gy"]) and not bool(t["own_gy"]),
		"borrowed_in_p1_gy=%s borrowed_in_p0_gy=%s st=[%s]" % [str(t["opp_gy"]), str(t["own_gy"]), str(t["st"])])

	_p("== DOUBLE SPELL ARMS %s" % ("PASS" if failed == 0 else "FAIL"))
	if _log != null:
		_log.flush()
		_log.close()
	get_tree().quit(0 if failed == 0 else 1)
