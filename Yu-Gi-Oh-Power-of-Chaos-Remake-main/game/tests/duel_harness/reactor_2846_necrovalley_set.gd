extends "res://tests/duel_harness/duel_harness.gd"
## Necrovalley (2846) vs Reactor Slime (2626) in the Battle Phase: "You can Tribute this card; Set 1 'Metal Reflect
## Slime' (2606) from your hand, Deck or Graveyard." The Graveyard is one of the three sources, and the body
## (custom_effects_monsters_1.gd:1494-1500) walks HAND, DECK, GRAVE and calls set_st_from_pile on whichever holds it.
##
## Unlike the Wedju and Knights cells this one is an ACTIVATED quick effect, so it goes through can_activate first.
## The feasibility block for 2626 (custom_effects_monsters_1.gd:939-944) has no Necrovalley check: BP branch is
## free_st_zone >= 0 and _find_metal_reflect >= 0, and _find_metal_reflect (custom_effects_monsters_1.gd:3929) itself
## searches HAND, DECK and GRAVE with no guard. So the question this cell answers is whether the ACTIVATION is
## refused with Necrovalley up - if it is not, this is a third member of the class and it does not need a trigger.
##
## ARMS
##   CONTROL : no Necrovalley -> 2606 leaves the GY and is Set face down in the S/T zone.
##   TEST    : Necrovalley face up on p1 -> can_activate must refuse, or the Set must not happen.
##
## RUN: <godot> --headless --path game res://tests/duel_harness/reactor_2846_necrovalley_set.tscn -- --data=<pack>

const REACTOR := 2626
const METAL := 2606
const NECROVALLEY := 2846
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
	for c in [REACTOR, METAL]:
		mainc.append(c)
	var oppc := _filler()
	if with_necrovalley:
		oppc.append(NECROVALLEY)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)
	var pi: Array = [-1, -1]
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, loc, REACTOR)
		if i >= 0:
			pi = [loc, i]
			break
	if int(pi[0]) < 0:
		_p("  UNVERIFIED %s: Reactor Slime is not in p0's hand or deck" % label)
		return {"ok": false}
	var zz: int = CustomDuelOps.special_summon_from_pile(duel, 0, int(pi[0]), int(pi[1]), 0)
	duel.run_until_idle(SETTLE)
	if zz != 0:
		_p("  UNVERIFIED %s: Reactor Slime did not land in p0 zone 0 (zone=%d)" % [label, zz])
		return {"ok": false}
	var mi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, METAL)
	if mi < 0:
		_p("  UNVERIFIED %s: Metal Reflect Slime is not in the deck" % label)
		return {"ok": false}
	CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, mi, 0, CustomDuelOps.LOC_GRAVE)
	duel.run_until_idle(SETTLE)
	if with_necrovalley:
		var ni: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_DECK, NECROVALLEY)
		if ni < 0:
			_p("  UNVERIFIED %s: Necrovalley is not in p1's deck" % label)
			return {"ok": false}
		CustomDuelOps.move_pile_card(duel, 1, CustomDuelOps.LOC_DECK, ni, 1, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_HAND, NECROVALLEY)
		CustomDuelOps.set_st_from_pile(duel, 1, CustomDuelOps.LOC_HAND, hi, 1, true)
		CustomDuelOps.refresh_field_terrain(duel)
		duel.run_until_idle(SETTLE)
	_set_phase(duel, CustomDuelOps.PHASE_BP)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	var can_free: bool = CustomCardEffects.can_activate(duel, 0, REACTOR, CustomDuelOps.LOC_FIELD_MONSTER, 0, {})
	var can_quick: bool = CustomCardEffects.can_activate(duel, 0, REACTOR, CustomDuelOps.LOC_FIELD_MONSTER, 0, {"event": "quick"})
	_p("  PRINT %s board: zone0=%d phase=%d is_necrovalley_active=%s gy_has_metal=%s st=[%s]" % [
		label, CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.phase(duel), str(nv),
		str(_pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, METAL)), _st_zones(duel, 0)])
	_p("  PRINT %s gates: can_activate(ctx {})=%s can_activate(ctx quick)=%s" % [label, str(can_free), str(can_quick)])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active" % label)
		return {"ok": false}
	CustomEffectsMonsters1.resolve(duel, 0, REACTOR, CustomDuelOps.LOC_FIELD_MONSTER, 0, {})
	duel.run_until_idle(SETTLE)
	var in_gy: bool = _pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, METAL)
	var set_ok := false
	for zc in range(5, 10):
		if CustomDuelOps.zone_id(duel, 0, zc) == METAL:
			set_ok = true
	_p("  PRINT %s after: metal_in_gy=%s metal_in_st=%s st=[%s] reactor_on_field=%d" % [
		label, str(in_gy), str(set_ok), _st_zones(duel, 0), CustomDuelOps.zone_id(duel, 0, 0)])
	return {"ok": true, "in_gy": in_gy, "set_ok": set_ok, "st": _st_zones(duel, 0), "can_free": can_free, "can_quick": can_quick}


func _run() -> void:
	await get_tree().process_frame
	_log = FileAccess.open("/tmp/reactor_necro.log", FileAccess.WRITE)
	var data := _arg("data")
	_p("== 2626 REACTOR SLIME x NECROVALLEY 2846 on the tip (data=%s, headless=%s)" % [data, str(DisplayServer.get_name() == "headless")])

	_p("== ARM CONTROL (no Necrovalley anywhere)")
	var c: Dictionary = _arm("control", false, data)
	if not bool(c.get("ok", false)):
		_p("== REACTOR ARMS UNVERIFIED: the control board could not be built")
		get_tree().quit(2)
		return
	_check("control: the activation is legal and 2606 is Set out of the Graveyard",
		bool(c["can_free"]) and not bool(c["in_gy"]) and bool(c["set_ok"]),
		"can=%s in_gy=%s in_st=%s st=[%s]" % [str(c["can_free"]), str(c["in_gy"]), str(c["set_ok"]), str(c["st"])])
	if bool(c["in_gy"]):
		_p("== REACTOR ARMS UNVERIFIED: the control did not move the card, so the Necrovalley arm measures nothing")
		get_tree().quit(2)
		return

	_p("== ARM TEST (Necrovalley face up on p1)")
	var t: Dictionary = _arm("test", true, data)
	if not bool(t.get("ok", false)):
		_p("== REACTOR ARMS UNVERIFIED: the Necrovalley board could not be built")
		get_tree().quit(2)
		return
	# The card is correct if EITHER the activation is refused, OR it resolves and 2606 stays in the Graveyard.
	var refused: bool = not bool(t["can_free"])
	var stayed: bool = bool(t["in_gy"]) and not bool(t["set_ok"])
	_check("test: with Necrovalley face up the activation is refused or the card stays in the Graveyard",
		refused or stayed, "can=%s in_gy=%s in_st=%s st=[%s]" % [str(t["can_free"]), str(t["in_gy"]), str(t["set_ok"]), str(t["st"])])

	_p("== REACTOR ARMS %s" % ("PASS" if failed == 0 else "FAIL"))
	if _log != null:
		_log.flush()
		_log.close()
	get_tree().quit(0 if failed == 0 else 1)
