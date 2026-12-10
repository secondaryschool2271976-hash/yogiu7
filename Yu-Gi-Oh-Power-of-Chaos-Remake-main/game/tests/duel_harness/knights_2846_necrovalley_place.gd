extends "res://tests/duel_harness/duel_harness.gd"
## Necrovalley (2846) vs the legendary Knights' "when targeted for an attack" body, which sets a Spell/Trap out of
## the Graveyard. Trigger, not activation: it is called from custom_effects_monsters_2.gd:3238 (on_attack_declare),
## so can_activate never sees it - the same shape as Wedju Temple, which measured open.
##
## 3500 Knight of Time (KT) sets a SPELL from your GY; 3501 (KC) a Trap. custom_legendary.gd:415 is the call site and
## it passes a literal LOC_GRAVE to set_st_from_pile with no is_necrovalley_active check.
##
## ARMS
##   CONTROL : no Necrovalley -> the Spell leaves the GY and is set face down in the S/T zone.
##   TEST    : Necrovalley face up on p1 -> nothing may leave the GY; the Spell must stay put.
##
## WHAT IS DRIVEN: CustomLegendary.on_targeted_for_attack(duel, 0, 0, 3500), the body the attack declaration calls.
## Not the function under test (set_st_from_pile), and not a full attack.
##
## RUN: <godot> --headless --path game res://tests/duel_harness/knights_2846_necrovalley_place.tscn -- --data=<pack>

const KT := 3500
const SPELL := 1010
const ATTACKER := 2000       # Blue-Eyes, a plain attacker for the declaration arm
const KC := 3501             # Knight of Justice (trap half of the same branch)
const KH := 3502             # Legendary Knight Hermos (the different branch: copies a name, moves nothing)
const TRAP := 1002           # Trap Hole, a plain Trap for the Graveyard
const EFFECT_MON := 1432     # Amazon Archer, an Effect Monster for the Graveyard          # Pot of Greed, a plain Spell for the Graveyard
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


func _mon_zones(duel, p: int) -> String:
	var out: Array = []
	for z in range(0, 5):
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid != 0:
			out.append("m%d=%d" % [z, cid])
	return " ".join(out) if not out.is_empty() else "no-monsters"


func _arm(label: String, with_necrovalley: bool, data: String) -> Dictionary:
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		return {"ok": false}
	var mainc := _filler()
	for c in [KT, SPELL]:
		mainc.append(c)
	var oppc := _filler()
	if with_necrovalley:
		oppc.append(NECROVALLEY)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	# The Knight face up in p0's zone 0.
	var ki: Array = [-1, -1]
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, loc, KT)
		if i >= 0:
			ki = [loc, i]
			break
	if int(ki[0]) < 0:
		_p("  UNVERIFIED %s: %d is not in p0's hand or deck" % [label, KT])
		return {"ok": false}
	var z: int = CustomDuelOps.special_summon_from_pile(duel, 0, int(ki[0]), int(ki[1]), 0)
	duel.run_until_idle(SETTLE)
	if z != 0:
		_p("  UNVERIFIED %s: the Knight did not land in zone 0 (zone=%d)" % [label, z])
		return {"ok": false}

	# A Spell into p0's Graveyard.
	var si: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, SPELL)
	if si < 0:
		_p("  UNVERIFIED %s: %d is not in the deck" % [label, SPELL])
		return {"ok": false}
	CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, si, 0, CustomDuelOps.LOC_GRAVE)
	duel.run_until_idle(SETTLE)

	if with_necrovalley:
		var ni: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_DECK, NECROVALLEY)
		if ni < 0:
			_p("  UNVERIFIED %s: Necrovalley is not in p1's deck" % [label])
			return {"ok": false}
		CustomDuelOps.move_pile_card(duel, 1, CustomDuelOps.LOC_DECK, ni, 1, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_HAND, NECROVALLEY)
		CustomDuelOps.set_st_from_pile(duel, 1, CustomDuelOps.LOC_HAND, hi, 1, true)
		CustomDuelOps.refresh_field_terrain(duel)
		duel.run_until_idle(SETTLE)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT %s board: zone0=%d p1_field=%d is_necrovalley_active=%s gy_has_spell=%s st=[%s] skill_drain=%s" % [
		label, CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.zone_id(duel, 1, FIELD_ZONE), str(nv),
		str(_pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, SPELL)), _st_zones(duel, 0),
		str(CustomDuelOps.is_skill_drain_active(duel))])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active" % label)
		return {"ok": false}

	CustomLegendary.on_targeted_for_attack(duel, 0, 0, KT)
	duel.run_until_idle(SETTLE)
	var in_gy: bool = _pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, SPELL)
	var set_ok := false
	for zz in range(5, 10):
		if CustomDuelOps.zone_id(duel, 0, zz) == SPELL:
			set_ok = true
	_p("  PRINT %s after: spell_in_gy=%s spell_in_st=%s st=[%s]" % [label, str(in_gy), str(set_ok), _st_zones(duel, 0)])
	return {"ok": true, "in_gy": in_gy, "set_ok": set_ok, "st": _st_zones(duel, 0)}


## End-to-end on the real entry point: CustomCardEffects.on_attack_declare, the function duel_port_m.gd:1501 calls when
## an attack is declared. The Knight sits face up in p0 zone 0 as the defender; p1 declares the attack from zone 0.
func _arm_entry(label: String, with_necrovalley: bool, data: String, knight_cid: int = KT, gy_card: int = SPELL) -> Dictionary:
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		return {"ok": false}
	var mainc := _filler()
	for c in [knight_cid, gy_card]:
		mainc.append(c)
	var oppc := _filler()
	for c in [ATTACKER]:
		oppc.append(c)
	if with_necrovalley:
		oppc.append(NECROVALLEY)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)
	var kz := -1
	var az := -1
	for side in [0, 1]:
		var scid: int = knight_cid if side == 0 else ATTACKER
		var pi: Array = [-1, -1]
		for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
			var i: int = CustomDuelOps.find_pile_index_by_id(duel, side, loc, scid)
			if i >= 0:
				pi = [loc, i]
				break
		if int(pi[0]) < 0:
			_p("  UNVERIFIED %s: %d is not in p%d's hand or deck" % [label, scid, side])
			return {"ok": false}
		var zz: int = CustomDuelOps.special_summon_from_pile(duel, side, int(pi[0]), int(pi[1]), side)
		duel.run_until_idle(SETTLE)
		if zz < 0 or zz > 4:
			_p("  UNVERIFIED %s: %d did not land on p%d's field (zone=%d)" % [label, scid, side, zz])
			return {"ok": false}
		if side == 0:
			kz = zz
		else:
			az = zz
		_p("  DBG summon p%d cid=%d -> zone=%d ; p%d field=%s" % [side, scid, zz, side, _st_zones(duel, side) + " | " + str(_mon_zones(duel, side))])
	var si: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, gy_card)
	CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, si, 0, CustomDuelOps.LOC_GRAVE)
	duel.run_until_idle(SETTLE)
	if with_necrovalley:
		var ni: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_DECK, NECROVALLEY)
		CustomDuelOps.move_pile_card(duel, 1, CustomDuelOps.LOC_DECK, ni, 1, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_HAND, NECROVALLEY)
		CustomDuelOps.set_st_from_pile(duel, 1, CustomDuelOps.LOC_HAND, hi, 1, true)
		CustomDuelOps.refresh_field_terrain(duel)
		duel.run_until_idle(SETTLE)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT %s board: knight_zone=%d (%d) attacker_zone=%d (%d) is_necrovalley_active=%s gy_has_spell=%s" % [
		label, kz, CustomDuelOps.zone_id(duel, 0, kz), az, CustomDuelOps.zone_id(duel, 1, az), str(nv),
		str(_pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, gy_card))])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active" % label)
		return {"ok": false}
	var proceeded: bool = CustomCardEffects.on_attack_declare(duel, 1, az, 0, kz)
	duel.run_until_idle(SETTLE)
	var in_gy: bool = _pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, gy_card)
	var set_ok := false
	for zz in range(5, 10):
		if CustomDuelOps.zone_id(duel, 0, zz) == gy_card:
			set_ok = true
	_p("  PRINT %s after: on_attack_declare=%s spell_in_gy=%s spell_in_st=%s st=[%s]" % [
		label, str(proceeded), str(in_gy), str(set_ok), _st_zones(duel, 0)])
	return {"ok": true, "in_gy": in_gy, "set_ok": set_ok, "st": _st_zones(duel, 0)}


## The other two Knights. KC takes the SAME branch as KT with want_spell=false; KH takes a different branch that
## reads a name out of the Graveyard and moves nothing. Same board shape as the KT arms.
func _arm_knight(label: String, cid: int, gy_card: int, with_necrovalley: bool, data: String) -> Dictionary:
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		return {"ok": false}
	var mainc := _filler()
	for c in [cid, gy_card]:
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
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, loc, cid)
		if i >= 0:
			pi = [loc, i]
			break
	if int(pi[0]) < 0:
		_p("  UNVERIFIED %s: %d is not in p0's hand or deck" % [label, cid])
		return {"ok": false}
	var zz: int = CustomDuelOps.special_summon_from_pile(duel, 0, int(pi[0]), int(pi[1]), 0)
	duel.run_until_idle(SETTLE)
	if zz != 0:
		_p("  UNVERIFIED %s: %d did not land in p0 zone 0 (zone=%d)" % [label, cid, zz])
		return {"ok": false}
	var gi0: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, gy_card)
	if gi0 < 0:
		_p("  UNVERIFIED %s: %d is not in the deck" % [label, gy_card])
		return {"ok": false}
	CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, gi0, 0, CustomDuelOps.LOC_GRAVE)
	duel.run_until_idle(SETTLE)
	if with_necrovalley:
		var ni: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_DECK, NECROVALLEY)
		if ni < 0:
			_p("  UNVERIFIED %s: Necrovalley is not in p1's deck" % [label])
			return {"ok": false}
		CustomDuelOps.move_pile_card(duel, 1, CustomDuelOps.LOC_DECK, ni, 1, CustomDuelOps.LOC_HAND)
		var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 1, CustomDuelOps.LOC_HAND, NECROVALLEY)
		CustomDuelOps.set_st_from_pile(duel, 1, CustomDuelOps.LOC_HAND, hi, 1, true)
		CustomDuelOps.refresh_field_terrain(duel)
		duel.run_until_idle(SETTLE)
	var nv: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT %s board: zone0=%d is_necrovalley_active=%s gy_has_card=%s" % [
		label, CustomDuelOps.zone_id(duel, 0, 0), str(nv), str(_pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, gy_card))])
	if with_necrovalley and not nv:
		_p("  UNVERIFIED %s: Necrovalley is not active" % label)
		return {"ok": false}
	CustomLegendary.on_targeted_for_attack(duel, 0, 0, cid)
	duel.run_until_idle(SETTLE)
	var in_gy: bool = _pile_has(duel, 0, CustomDuelOps.LOC_GRAVE, gy_card)
	var set_ok := false
	for zc in range(5, 10):
		if CustomDuelOps.zone_id(duel, 0, zc) == gy_card:
			set_ok = true
	var copy_id: int = CustomLegendary.hermos_name_cid(duel, 0, 0)
	_p("  PRINT %s after: gy_has_card=%s in_st=%s st=[%s] hermos_name_cid=%d" % [
		label, str(in_gy), str(set_ok), _st_zones(duel, 0), copy_id])
	return {"ok": true, "in_gy": in_gy, "set_ok": set_ok, "st": _st_zones(duel, 0), "copy_id": copy_id}


func _run() -> void:
	await get_tree().process_frame
	_log = FileAccess.open("/tmp/knights_necro.log", FileAccess.WRITE)
	var data := _arg("data")
	_p("== 3500 KNIGHT OF TIME x NECROVALLEY 2846 on the tip (data=%s, headless=%s)" % [data, str(DisplayServer.get_name() == "headless")])

	_p("== ARM CONTROL (no Necrovalley anywhere)")
	var c: Dictionary = _arm("control", false, data)
	if not bool(c.get("ok", false)):
		_p("== KNIGHTS ARMS UNVERIFIED: the control board could not be built")
		get_tree().quit(2)
		return
	_check("control: the Knight sets the Spell out of the Graveyard",
		not bool(c["in_gy"]) and bool(c["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(c["in_gy"]), str(c["set_ok"]), str(c["st"])])
	if bool(c["in_gy"]):
		_p("== KNIGHTS ARMS UNVERIFIED: the control did not move the card, so the Necrovalley arm measures nothing")
		get_tree().quit(2)
		return

	_p("== ARM TEST (Necrovalley face up on p1)")
	var t: Dictionary = _arm("test", true, data)
	if not bool(t.get("ok", false)):
		_p("== KNIGHTS ARMS UNVERIFIED: the Necrovalley board could not be built")
		get_tree().quit(2)
		return
	_check("test: with Necrovalley face up the Spell stays in the Graveyard",
		bool(t["in_gy"]) and not bool(t["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(t["in_gy"]), str(t["set_ok"]), str(t["st"])])


	_p("== ARM ENTRY-CONTROL (CustomCardEffects.on_attack_declare, no Necrovalley)")
	var ec: Dictionary = _arm_entry("entry-control", false, data)
	if not bool(ec.get("ok", false)):
		_p("== KNIGHTS ENTRY UNVERIFIED")
	else:
		_check("entry-control: the declared attack triggers the Knight and the Spell is set",
			not bool(ec["in_gy"]) and bool(ec["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(ec["in_gy"]), str(ec["set_ok"]), str(ec["st"])])
		_p("== ARM ENTRY-TEST (same declaration, Necrovalley face up on p1)")
		var et: Dictionary = _arm_entry("entry-test", true, data)
		if not bool(et.get("ok", false)):
			_p("== KNIGHTS ENTRY UNVERIFIED")
		else:
			_check("entry-test: with Necrovalley face up the Spell stays in the Graveyard",
				bool(et["in_gy"]) and not bool(et["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(et["in_gy"]), str(et["set_ok"]), str(et["st"])])


	_p("== ARM 3501 KC BODY-CONTROL (no Necrovalley, Trap in the GY)")
	var kcc: Dictionary = _arm_knight("kc-control", KC, TRAP, false, data)
	if not bool(kcc.get("ok", false)):
		_p("== 3501 UNVERIFIED")
	else:
		_check("3501 control: the Knight sets the Trap out of the Graveyard",
			not bool(kcc["in_gy"]) and bool(kcc["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(kcc["in_gy"]), str(kcc["set_ok"]), str(kcc["st"])])
		_p("== ARM 3501 KC BODY-TEST (Necrovalley face up on p1)")
		var kct: Dictionary = _arm_knight("kc-test", KC, TRAP, true, data)
		if not bool(kct.get("ok", false)):
			_p("== 3501 TEST UNVERIFIED")
		else:
			_check("3501 test: with Necrovalley face up the Trap stays in the Graveyard",
				bool(kct["in_gy"]) and not bool(kct["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(kct["in_gy"]), str(kct["set_ok"]), str(kct["st"])])
	_p("== ARM 3502 KH BODY-CONTROL (no Necrovalley, Effect Monster in the GY)")
	var khc: Dictionary = _arm_knight("kh-control", KH, EFFECT_MON, false, data)
	if not bool(khc.get("ok", false)):
		_p("== 3502 UNVERIFIED")
	else:
		_check("3502 control: the card copies the name and the monster STAYS in the Graveyard",
			bool(khc["in_gy"]) and int(khc["copy_id"]) == EFFECT_MON, "in_gy=%s copy_id=%d st=[%s]" % [str(khc["in_gy"]), int(khc["copy_id"]), str(khc["st"])])
		_p("== ARM 3502 KH BODY-TEST (Necrovalley face up on p1)")
		var kht: Dictionary = _arm_knight("kh-test", KH, EFFECT_MON, true, data)
		if not bool(kht.get("ok", false)):
			_p("== 3502 TEST UNVERIFIED")
		else:
			_check("3502 test: with Necrovalley face up nothing leaves the Graveyard either",
				bool(kht["in_gy"]) and int(kht["copy_id"]) == EFFECT_MON, "in_gy=%s copy_id=%d st=[%s]" % [str(kht["in_gy"]), int(kht["copy_id"]), str(kht["st"])])


	_p("== ARM 3501 KC ENTRY-CONTROL (on_attack_declare, no Necrovalley)")
	var kec: Dictionary = _arm_entry("kc-entry-control", false, data, KC, TRAP)
	if not bool(kec.get("ok", false)):
		_p("== 3501 ENTRY UNVERIFIED")
	else:
		_check("3501 entry-control: the declared attack sets the Trap out of the Graveyard",
			not bool(kec["in_gy"]) and bool(kec["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(kec["in_gy"]), str(kec["set_ok"]), str(kec["st"])])
		_p("== ARM 3501 KC ENTRY-TEST (on_attack_declare, Necrovalley face up on p1)")
		var ket: Dictionary = _arm_entry("kc-entry-test", true, data, KC, TRAP)
		if not bool(ket.get("ok", false)):
			_p("== 3501 ENTRY TEST UNVERIFIED")
		else:
			_check("3501 entry-test: with Necrovalley face up the Trap stays in the Graveyard",
				bool(ket["in_gy"]) and not bool(ket["set_ok"]), "in_gy=%s in_st=%s st=[%s]" % [str(ket["in_gy"]), str(ket["set_ok"]), str(ket["st"])])

	_p("== KNIGHTS ARMS %s" % ("PASS" if failed == 0 else "FAIL"))
	if _log != null:
		_log.flush()
		_log.close()
	get_tree().quit(0 if failed == 0 else 1)
