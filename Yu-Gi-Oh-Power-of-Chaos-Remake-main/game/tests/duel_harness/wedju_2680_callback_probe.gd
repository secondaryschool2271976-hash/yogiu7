extends "res://tests/duel_harness/duel_harness.gd"
## DIAGNOSIS, NOT A RED/GREEN ON THE CARD: Wedju Temple (2680), effect 2. Does the placement callback that
## custom_duel_ops.gd:2996-3004 builds actually run in a headless run, and if it runs, does it find the card?
##
## WHY THIS EXISTS: a cell on the tip destroyed a Millennium monster by card effect and the monster stayed in the
## Graveyard. The reading of the code says the body of `if wedju_place:` IS an optional_text call whose callback
## performs the placement, so either (a) the ask path never runs the callback headless, or (b) it runs and finds
## nothing to move, or (c) wedju_place was false. This cell separates those three without editing the tree.
##
## THE CODE IT IS TESTING, read at the tip:
##   optional_text (custom_duel_ops.gd:5722): if not ask_or_queue(duel, p, func(): return ask_optional(...)):
##                                              body.call()          <- the auto-yes branch runs the callback
##   ask_or_queue   (custom_duel_ops.gd:5961): returns true only when a local human is awaiting a pick
##   _ask_optional_ui (custom_duel_ops.gd:4499): headless -> false
##   _local_human_awaiting_pick (custom_duel_ops.gd:5933): headless -> false
## So on those four functions read together, headless runs the callback. This cell measures whether it does.
##
## ARMS:
##   A  the primitive: does a lambda handed to optional_text run? printed as CALLBACK=entered / not-entered.
##   B  the real path: Wedju Temple face up, a Millennium monster destroyed by a card effect. Prints the Graveyard
##      index of the card IMMEDIATELY after destroy_zone returns and again after the board settles, because the
##      callback reads the Graveyard and a card that has not arrived yet reads exactly like a card that never will.
##   C  the callback body on its own: wedju_battle_place called directly with the card in the Graveyard. If C places
##      it and B did not, the body is fine and the difference is when it ran, not what it does.
##
## EXIT CODES: 0 = the diagnosis completed (whatever it found), 2 = UNVERIFIED, the board could not be built.
##
## RUN: godot --headless --path game res://tests/duel_harness/wedju_2680_callback_probe.tscn -- --data=<pack>

const WEDJU := 2680
const MILLENNIUM := 2632      # Sengenjin, 2750/2500, in MILLENNIUM_IDS
const FILLER := 2686          # X-Head Cannon, a plain monster for the opponent's side
const FIELD_ZONE := 10
const SETTLE := 1500

var cb_entered := false
var aq_result := true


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


func _place_field(duel, cid: int) -> bool:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
			return false
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return false
	if CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true) < 0:
		return false
	CustomDuelOps.refresh_field_terrain(duel)
	return CustomDuelOps.zone_id(duel, 0, FIELD_ZONE) == cid


func _summon(duel, p: int, cid: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	return CustomDuelOps.special_summon_from_pile(duel, p, int(li[0]), int(li[1]), p)


func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [WEDJU, MILLENNIUM, MILLENNIUM]:
		mainc.append(c)
	var oppc := _filler()
	oppc.append(FILLER)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	# ---------------- Arm A: does a lambda handed to optional_text run at all?
	print("  PRINT armA headless=%s local_human_awaiting=%s" % [
		str(DisplayServer.get_name() == "headless"),
		str(CustomDuelOps._local_human_awaiting_pick(duel, 0))])
	cb_entered = false
	CustomDuelOps.optional_text(duel, 0, "probe: run the callback", func() -> void: cb_entered = true)
	aq_result = CustomDuelOps.ask_or_queue(duel, 0, func() -> bool: return false)
	print("  PRINT armA ask_or_queue(false-asker)=%s callback_entered=%s" % [str(aq_result), str(cb_entered)])
	print("  CALLBACK=%s" % ("entered" if cb_entered else "not-entered"))

	# ---------------- Arm B: the real path, a Millennium monster destroyed by a card effect.
	if not _place_field(duel, WEDJU):
		print("  UNVERIFIED Wedju Temple could not be put face up in the field zone")
		get_tree().quit(2)
		return
	duel.run_until_idle(SETTLE)
	var z_m: int = _summon(duel, 0, MILLENNIUM)
	duel.run_until_idle(SETTLE)
	if z_m < 0:
		print("  UNVERIFIED the Millennium monster could not be summoned")
		get_tree().quit(2)
		return
	print("  PRINT armB pre  temple=%s millennium_in_list=%s free_st=%d gy_has=%s st=[%s]" % [
		str(CustomDuelOps._has_wedju_temple(duel, 0)), str(MILLENNIUM in CustomDuelOps.MILLENNIUM_IDS),
		CustomDuelOps.free_st_zone(duel, 0), str(_gy_has(duel, 0, MILLENNIUM)), _st_zones(duel, 0)])
	if not CustomDuelOps._has_wedju_temple(duel, 0) or CustomDuelOps.free_st_zone(duel, 0) < 0:
		print("  UNVERIFIED wedju_place cannot be true on this board (temple or free S/T zone missing)")
		get_tree().quit(2)
		return

	var by_battle := false
	var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, z_m, by_battle)
	# THE INSTANT AFTER THE CALLBACK WOULD HAVE RUN, before the engine's queues drain.
	var gy_now: bool = _gy_has(duel, 0, MILLENNIUM)
	print("  PRINT armB now  destroyed=%s gy_has_IMMEDIATELY=%s st=[%s]" % [str(destroyed), str(gy_now), _st_zones(duel, 0)])
	duel.run_until_idle(SETTLE)
	var gy_later: bool = _gy_has(duel, 0, MILLENNIUM)
	var placed: bool = CustomDuelOps.zone_id(duel, 0, 5) == MILLENNIUM
	print("  PRINT armB later destroyed=%s gy_has_after_settle=%s st=[%s] placed_in_st=%s" % [
		str(destroyed), str(gy_later), _st_zones(duel, 0), str(placed)])

	# ---------------- Arm C: the callback body called directly, with the card in the Graveyard.
	if not gy_later:
		print("  PRINT armC skipped: the card is not in the Graveyard after the destroy, so there is nothing to place")
	else:
		if CustomDuelOps.free_st_zone(duel, 0) < 0:
			print("  PRINT armC skipped: no free Spell/Trap zone left")
		else:
			CustomDuelOps.wedju_battle_place(duel, 0, MILLENNIUM)
			duel.run_until_idle(SETTLE)
			print("  PRINT armC direct wedju_battle_place -> placed=%s st=[%s] gy_has=%s" % [
				str(CustomDuelOps.zone_id(duel, 0, 5) == MILLENNIUM), _st_zones(duel, 0), str(_gy_has(duel, 0, MILLENNIUM))])

	print("== 2680 CALLBACK DIAGNOSIS callback=%s gy_immediately_after_destroy=%s gy_after_settle=%s placed_by_destroy=%s" % [
		"entered" if cb_entered else "not-entered", str(gy_now), str(gy_later), str(placed)])
	get_tree().quit(0)
