extends "res://tests/duel_harness/duel_harness.gd"
## Necrovalley (2846) Graveyard clause, three arms on the tip 1c9a45fa.
##
## Printed clause: "Negate any card effect that would move a card in the GY to a different place."
## The board is the one the 2026-12-09 10:52 measurement used, line for line:
##   Duel.create(data, "yugi"), deck = _filler() + [2846, 7] vs _filler(), start_normal(..., 0, 1234),
##   run_until_idle(4000); the CONTROL banish runs first on the same duel (no Necrovalley), then Necrovalley is put
##   in the field zone face up and the same banish runs again. That order is what makes the banish pile read
##   0 -> 1 in the control and 1 -> 2 in the guarded arm, exactly as the 10:52 reading did.
##
## ARMS
##   CONTROL : no Necrovalley, banish out of the GY  -> must SUCCEED (ret > 0, GY 1 -> 0, banish 0 -> 1)
##   GREEN   : Necrovalley face up, same banish     -> must be REFUSED (ret 0, GY stays, banish stays)
##   RED     : the same cell on a tree whose guard is short-circuited -> must SUCCEED again, reproducing 10:52
##             (ret 1136, GY 1 -> 0, banish 1 -> 2). The red arm is a second run of THIS file on that tree; this file
##             does not patch anything.
##
## Route under test: the port path, CustomDuelOps.banish_from_pile -> move_pile_card. Nothing here drives the
## engine's native moves out of the Graveyard (f54e340 / f54ca50 family), which the guard's own comment says it
## does not cover.
##
## WHAT THIS CELL PROVES, AND WHAT IT DOES NOT (2026-12-10, tip 1c9a45fa)
##  MEASURED, all three on the guard as landed at custom_duel_ops.gd:2278:
##    control  ret=1136, GY 1->0, banish 0->1      (no Necrovalley: the route works)
##    green    ret=0,    GY 1->1, banish 1->1      (Necrovalley face up: refused, card stays)
##    red      ret=1136, GY 1->0, banish 1->2      (same cell on a tree whose guard reads `if false and ...`)
##    to hand  ret=0 on the tip, 1136 on the red tree; to deck ret=0 on the tip, 1137 on the red tree.
##  NOT COVERED BY THE GUARD, measured as a route and recorded only: the PORT-SET arm below. set_st_from_pile
##    (custom_duel_ops.gd:3875) takes the pile entry with _core_take_pile_entry itself and never calls
##    move_pile_card, so with Necrovalley face up it measured ret=5, GY 4->3, st 0->1 - the card leaves the
##    Graveyard and is set. Whether any card in the pool REACHES this route with a Graveyard source was NOT
##    measured; the arm drives the function directly, so it is an instrument reading, not a card reading.
##  NOT RUN: the engine's native moves out of the Graveyard. f54e340 and f54ca50 take a zone index, so they cannot
##    address a pile entry at all, and no custom card calls the native pile primitive directly. Whether that hole
##    is real or theoretical is unmeasured here and is not claimed in either direction.
##
## A green in this cell says the port's pile-to-pile routes out of the Graveyard refuse with Necrovalley face up.
## It does not say the clause is whole.

const NECROVALLEY := 2846
const FIELD_ZONE := 10
const MONSTER := 7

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


func _seed_grave(duel, cid := -1) -> bool:
	if cid < 0:
		return CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK) > 0 \
			and CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, 0, 0, CustomDuelOps.LOC_GRAVE) > 0
	var di: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, cid)
	if di < 0:
		return false
	return CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, di, 0, CustomDuelOps.LOC_GRAVE) > 0


func _gy(duel) -> int:
	return CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)


func _ban(duel) -> int:
	return CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)


func _st_count(duel, p: int) -> int:
	var n := 0
	for z in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p, z) != 0:
			n += 1
	return n


func _run() -> void:
	await get_tree().process_frame
	_log = FileAccess.open("/tmp/necro_arms.log", FileAccess.WRITE)
	var data := _arg("data")
	_p("== NECRO ARMS on %s (data=%s)" % [ProjectSettings.globalize_path("res://").get_base_dir(), data])
	var duel: Duel = Duel.create(data, "yugi")
	if duel == null:
		_p("  UNVERIFIED Duel.create failed (check --data)")
		get_tree().quit(2)
		return
	var mainc := _filler()
	mainc.append(NECROVALLEY)
	mainc.append(MONSTER)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(4000)
	_p("  PRINT board dealt: hand=%d deck=%d gy=%d banish=%d" % [
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK), _gy(duel), _ban(duel)])

	# ---- ARM CONTROL: no Necrovalley, the banish must succeed. Runs first, on this duel, as the 10:52 cell did.
	if not _seed_grave(duel):
		_p("  UNVERIFIED could not put a card in the Graveyard")
		get_tree().quit(2)
		return
	var gy0: int = _gy(duel)
	var b0: int = _ban(duel)
	var rc: int = CustomDuelOps.banish_from_pile(duel, 0, CustomDuelOps.LOC_GRAVE, 0)
	_p("== ARM CONTROL (no Necrovalley, route=port banish_from_pile->move_pile_card): ret=%d gy %d->%d banish %d->%d" % [
		rc, gy0, _gy(duel), b0, _ban(duel)])
	_check("control: banishing from the Graveyard works with no Necrovalley",
		rc > 0 and _gy(duel) == gy0 - 1 and _ban(duel) == b0 + 1,
		"ret=%d gy %d->%d banish %d->%d" % [rc, gy0, _gy(duel), b0, _ban(duel)])

	# ---- Necrovalley face up.
	var si: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, NECROVALLEY)
	if si < 0:
		_p("  UNVERIFIED %d is not in the test deck" % NECROVALLEY)
		get_tree().quit(2)
		return
	CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, si, 0, CustomDuelOps.LOC_HAND)
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, NECROVALLEY)
	CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
	CustomDuelOps.refresh_field_terrain(duel)
	var nv_up: bool = CustomDuelOps.is_necrovalley_active(duel)
	_p("  PRINT necrovalley face_up=%s zone10=%d is_necrovalley_active=%s" % [
		str(CustomDuelOps.is_face_up(duel, 0, FIELD_ZONE)), CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(nv_up)])
	if not nv_up:
		_p("  UNVERIFIED Necrovalley is not active; the green arm below would measure the wrong thing")
		get_tree().quit(2)
		return

	# ---- ARM GREEN: same banish, Necrovalley face up, must be refused.
	if _seed_grave(duel):
		var g1: int = _gy(duel)
		var b1: int = _ban(duel)
		var r1: int = CustomDuelOps.banish_from_pile(duel, 0, CustomDuelOps.LOC_GRAVE, 0)
		_p("== ARM GREEN (Necrovalley face up, route=port banish_from_pile->move_pile_card): ret=%d gy %d->%d banish %d->%d" % [
			r1, g1, _gy(duel), b1, _ban(duel)])
		_check("green: with Necrovalley face up nothing leaves the Graveyard",
			r1 == 0 and _gy(duel) == g1 and _ban(duel) == b1,
			"ret=%d gy %d->%d banish %d->%d" % [r1, g1, _gy(duel), b1, _ban(duel)])
	else:
		_p("  UNVERIFIED could not seed the Graveyard for the green arm")

	# ---- ARMS on the other two port routes out of the GY (measured RED on 2026-12-09: to hand ret 1136, to deck
	# ret 1137). Same guard condition covers them (to_loc != LOC_GRAVE), so they belong in the same reading.
	if _seed_grave(duel):
		var gh: int = _gy(duel)
		var hh: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND)
		var rh: int = CustomDuelOps.add_from_pile_to_hand(duel, 0, CustomDuelOps.LOC_GRAVE, 0)
		_p("== ARM GREEN-HAND (Necrovalley face up, route=port add_from_pile_to_hand->move_pile_card): ret=%d gy %d->%d hand %d->%d" % [
			rh, gh, _gy(duel), hh, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND)])
		_check("green-hand: with Necrovalley face up nothing leaves the Graveyard for the hand",
			rh <= 0 and _gy(duel) == gh,
			"ret=%d gy %d->%d" % [rh, gh, _gy(duel)])
	else:
		_p("  UNVERIFIED could not seed the Graveyard for the to-hand arm")

	if _seed_grave(duel):
		var gd: int = _gy(duel)
		var dd: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK)
		var rd: int = CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_GRAVE, 0, 0, CustomDuelOps.LOC_DECK)
		_p("== ARM GREEN-DECK (Necrovalley face up, route=port move_pile_card GY->DECK): ret=%d gy %d->%d deck %d->%d" % [
			rd, gd, _gy(duel), dd, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK)])
		_check("green-deck: with Necrovalley face up nothing leaves the Graveyard for the Deck",
			rd == 0 and _gy(duel) == gd,
			"ret=%d gy %d->%d" % [rd, gd, _gy(duel)])
	else:
		_p("  UNVERIFIED could not seed the Graveyard for the to-deck arm")

	# ---- ARM PORT-SET, RECORD-ONLY (instrument arm, not a card effect): a GY card set into the S/T zone through
	# CustomDuelOps.set_st_from_pile, which takes the pile entry itself and never calls move_pile_card. Recorded, not
	# asserted: whether a card in the pool reaches this route with a GY source was NOT measured.
	if _seed_grave(duel):
		var gs: int = _gy(duel)
		var st0: int = _st_count(duel, 0)
		var rs: int = CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_GRAVE, 0, 0, false)
		_p("== ARM PORT-SET RECORD-ONLY (Necrovalley face up, route=port set_st_from_pile GY->S/T, does not call move_pile_card): ret=%d gy %d->%d st %d->%d" % [
			rs, gs, _gy(duel), st0, _st_count(duel, 0)])
	else:
		_p("  UNVERIFIED could not seed the Graveyard for the S/T arm")

	_p("== NECRO ARMS %s" % ("PASS" if failed == 0 else "FAIL"))
	if _log != null:
		_log.flush()
		_log.close()
	get_tree().quit(0 if failed == 0 else 1)
