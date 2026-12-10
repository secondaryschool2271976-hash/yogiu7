extends "res://tests/duel_harness/duel_harness.gd"
## Necrovalley (2846) vs a card effect that sets a card from the GRAVEYARD into the Spell/Trap zone.
##
## WHY: the landed guard (custom_duel_ops.gd:2278) sits in move_pile_card, and set_st_from_pile (:3875) does not
## call it. Measured with the function called directly on 1c9a45fa: GY -> S/T moves with Necrovalley face up
## (ret=5, GY 4->3, st 0->1). What that did NOT measure is whether a CARD reaches the route. It does:
## custom_duel_ops.gd:3292 and :6772 (Wedju Temple, 2680) call set_st_from_pile(p, LOC_GRAVE, ...) with a literal
## LOC_GRAVE and no is_necrovalley_active check anywhere on the path.
##
## THIS CELL drives the card, not the function: Wedju Temple face up, a Millennium monster summoned and then
## destroyed by a card effect, so the card's own optional placement callback runs.
##
## ARMS
##   CONTROL : Wedju Temple face up on p0, a Millennium monster in p0's Graveyard, no Necrovalley anywhere ->
##             the card's placement body must move it into the S/T zone.
##   TEST    : the same board with Necrovalley face up on the OPPONENT's side (the field zone holds one Field Spell,
##             so it cannot share p0's zone with Wedju Temple; is_necrovalley_active reads both sides and the printed
##             clause is symmetric) -> Necrovalley says nothing leaves the Graveyard, so the placement must not happen.
##
## WHAT IS DRIVEN, exactly: CustomDuelOps.wedju_battle_place (custom_duel_ops.gd:6764), the body the battle path
## calls from custom_card_effects.gd:1119/1121 when a Millennium monster is destroyed by battle. It is called
## directly, not through a battle, so this is one step short of a player's click; everything inside it is the card's
## own code, including its own guards (MILLENNIUM_IDS, _has_wedju_temple, free_st_zone) and its optional_text.
## It carries NO is_necrovalley_active check anywhere on the path.
##
## NOT what this cell measures: the destroy-by-card-effect placement at custom_duel_ops.gd:3292. That path is
## already known to place nothing at all on this tree (wedju_2680_callback_probe.gd, arms B/C: the callback runs
## before the card reaches the Graveyard), so it is a separate defect and this cell does not lean on it.
##
## RUN: xvfb-run -a -s "-screen 0 900x1500x24" <godot> --path game \
##        res://tests/duel_harness/wedju_2846_necrovalley_place.tscn -- --data=<pack>

const WEDJU := 2680
const MILLENNIUM := 2632      # Sengenjin, in MILLENNIUM_IDS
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


func _locate(duel, p: int, cid: int) -> Array:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid)
		if i >= 0:
			return [loc, i]
	return [-1, -1]


func _gy_has(duel, p: int, cid: int) -> bool:
	return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid) >= 0


func _st_zones(duel, p: int) -> String:
	var out: Array = []
	for z in range(5, 10):
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid != 0:
			out.append("z%d=%d/%s" % [z, cid, "up" if CustomDuelOps.is_face_up(duel, p, z) else "down"])
	return " ".join(out) if not out.is_empty() else "empty"


func _place_field(duel, p: int, cid: int) -> bool:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, p, int(li[0]), int(li[1]), p, CustomDuelOps.LOC_HAND) <= 0:
			return false
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return false
	if CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true) < 0:
		return false
	CustomDuelOps.refresh_field_terrain(duel)
	return CustomDuelOps.zone_id(duel, p, FIELD_ZONE) == cid


## One full board, driven end to end. Returns {"ok":bool, "placed":bool, "gy":bool, "st":String}.
func _arm(label: String, with_necrovalley: bool, data: String) -> Dictionary:
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		return {"ok": false}
	var mainc := _filler()
	for c in [WEDJU, MILLENNIUM, MILLENNIUM]:
		mainc.append(c)
	var oppc := _filler()
	if with_necrovalley:
		oppc.append(NECROVALLEY)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	if not _place_field(duel, 0, WEDJU):
		_p("  UNVERIFIED %s: Wedju Temple could not be put face up in p0's field zone" % label)
		return {"ok": false}
	duel.run_until_idle(SETTLE)
	if with_necrovalley and not _place_field(duel, 1, NECROVALLEY):
		_p("  UNVERIFIED %s: Necrovalley could not be put face up in p1's field zone" % label)
		return {"ok": false}
	duel.run_until_idle(SETTLE)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT %s board: p0_field=%d p1_field=%d is_necrovalley_active=%s free_st_p0=%d" % [
		label, CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), CustomDuelOps.zone_id(duel, 1, FIELD_ZONE),
		str(nv), CustomDuelOps.free_st_zone(duel, 0)])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active; this arm would measure the wrong thing" % label)
		return {"ok": false}

	var li: Array = _locate(duel, 0, MILLENNIUM)
	if int(li[0]) < 0:
		_p("  UNVERIFIED %s: the Millennium monster is nowhere on the board" % label)
		return {"ok": false}
	if int(li[0]) != CustomDuelOps.LOC_GRAVE:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_GRAVE) <= 0:
			_p("  UNVERIFIED %s: the Millennium monster could not be put in the Graveyard" % label)
			return {"ok": false}
	duel.run_until_idle(SETTLE)
	_p("  PRINT %s before the placement body: gy_has=%s st=[%s] temple=%s" % [
		label, str(_gy_has(duel, 0, MILLENNIUM)), _st_zones(duel, 0),
		str(CustomDuelOps._has_wedju_temple(duel, 0))])
	if not _gy_has(duel, 0, MILLENNIUM):
		_p("  UNVERIFIED %s: the Millennium monster is not in the Graveyard, the body would return at once" % label)
		return {"ok": false}

	CustomDuelOps.wedju_battle_place(duel, 0, MILLENNIUM)
	duel.run_until_idle(SETTLE)
	var gy: bool = _gy_has(duel, 0, MILLENNIUM)
	var placed: bool = false
	for z in range(5, 10):
		if CustomDuelOps.zone_id(duel, 0, z) == MILLENNIUM:
			placed = true
	_p("  PRINT %s after the placement body: millennium_in_gy=%s placed_in_st=%s st=[%s]" % [
		label, str(gy), str(placed), _st_zones(duel, 0)])
	return {"ok": true, "placed": placed, "gy": gy, "st": _st_zones(duel, 0)}


func _run() -> void:
	await get_tree().process_frame
	_log = FileAccess.open("/tmp/wedju_necro.log", FileAccess.WRITE)
	var data := _arg("data")
	_p("== WEDJU 2680 x NECROVALLEY 2846 on the tip (data=%s, headless=%s)" % [data, str(DisplayServer.get_name() == "headless")])

	_p("== ARM CONTROL (Wedju Temple face up, NO Necrovalley anywhere)")
	var c: Dictionary = _arm("control", false, data)
	if not bool(c.get("ok", false)):
		_p("== WEDJU ARMS UNVERIFIED: the control board could not be built")
		get_tree().quit(2)
		return
	_check("control: the placement callback moves the destroyed Millennium monster out of the GY",
		bool(c["placed"]) and not bool(c["gy"]), "placed=%s gy=%s st=[%s]" % [str(c["placed"]), str(c["gy"]), str(c["st"])])
	if not bool(c["placed"]):
		_p("== WEDJU ARMS UNVERIFIED: the control did not place, so the Necrovalley arm measures nothing")
		get_tree().quit(2)
		return

	_p("== ARM TEST (same board, Necrovalley face up on p1)")
	var t: Dictionary = _arm("test", true, data)
	if not bool(t.get("ok", false)):
		_p("== WEDJU ARMS UNVERIFIED: the Necrovalley board could not be built")
		get_tree().quit(2)
		return
	_check("test: with Necrovalley face up the card stays in the GY and no S/T zone is filled",
		bool(t["gy"]) and not bool(t["placed"]), "gy=%s placed=%s st=[%s]" % [str(t["gy"]), str(t["placed"]), str(t["st"])])

	_p("== WEDJU ARMS %s" % ("PASS" if failed == 0 else "FAIL"))
	if _log != null:
		_log.flush()
		_log.close()
	get_tree().quit(0 if failed == 0 else 1)
