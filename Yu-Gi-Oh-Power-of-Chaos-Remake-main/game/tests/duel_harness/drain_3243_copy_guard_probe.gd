extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: custom_legendary.gd's `_hermos_equip_on_summon` guarded with
##     zone_id(duel, p, z) != cid
## which asks "is the zone's card literally 3502?". A zone holding a COPIER answers no even while the effect being
## dispatched IS 3502, so the handler returns with no print, no fail and no work - the silent-no-op shape this row is
## about. The guard now asks the dispatch question instead: copied_effect_cid(zone's card) == cid.
##
## WHY A PROBE AND NOT A JSON CELL: the guard is not reachable from any act kind. It is called from Hermos's own
## Special-Summon path, and driving that needs a Special Summon plus a pick answer, which would measure the summon path
## and not the guard. This cell calls the function the dispatch calls, on four boards it builds itself, and reads the
## only observable the guard has: whether it opened its picker or returned early.
##
## ARMS (each on a fresh duel; the holder always has a second face-up monster beside the guarded zone, so an
## admitted guard reaches its pick and equips, which is the observable)
##   1  zone holds 3502, cid 3502                     -> ADMITTED  (the behaviour that must not change)
##   2  zone holds 2000, cid 3502                     -> REFUSED   (the guard still refuses a zone that is not the card)
##   3  zone holds 3243 with a live binding to 3502   -> ADMITTED  (THE FIX; red before it)
##   4  zone holds 3243 with NO binding, cid 3502     -> REFUSED   (over-reach: a copier with nothing to copy is not
##                                                                  Hermos, so a fix that deleted the guard goes red)
##
## EXPECTED LADDER: before the change 1 green, 2 green, 3 RED, 4 green; after it all four green. Arm 3 red with 1 and
## 4 green is the only shape that shows the guard was fixed rather than removed.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_3243_copy_guard_probe.tscn -- --data=<pack>

const HERMOS := 3502
const PANTHER := 3243
const PLAIN := 2000          # a monster with no copy binding of any kind
const OTHER := 2555          # a face-up monster on the HOLDER's side: the candidate the guard would equip to
const SETTLE := 2500

var failed := 0
var unverified := false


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


func _place(duel, p: int, cid: int) -> int:
	for l in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, l, cid)
		if i < 0:
			continue
		if l != CustomDuelOps.LOC_HAND:
			if CustomDuelOps.move_pile_card(duel, p & 1, l, i, p & 1, CustomDuelOps.LOC_HAND) <= 0:
				return -1
		break
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1)
	if z < 0 or CustomDuelOps.zone_id(duel, p & 1, z) != cid:
		return -1
	return z


## Builds the board for one arm. Returns [duel, zone] or null.
func _board(data: String, holder: int, with_binding: bool) -> Variant:
	var decks: Array[Dictionary] = [
		{"main": _deck([holder, OTHER]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	var duel: Duel = Duel.create(data, "yugi")
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(SETTLE)
	var z: int = _place(duel, 0, holder)
	if z < 0:
		return null
	# The equip filter is SAME SIDE: `pl == p and zz != z and is_face_up(...)`. The candidate has to be a face-up
	# monster on the holder's own side, so this is what makes an admitted guard reach its pick (and its equip) at all.
	# Measured: with the candidate on the opponent's side every arm refused, including the real Hermos control.
	if _place(duel, 0, OTHER) < 0:
		return null
	duel.run_until_idle(SETTLE)
	if with_binding:
		# Seeded through the zone flags, NOT through the setter: this cell has to compile and run on the tree BEFORE
		# the change too, or its red would be a parse error instead of a measurement. The keys are the copier's own
		# (a 3243 zone is keyed by its own table entry), which is what the setter writes in production.
		var zf: Dictionary = CustomDuelOps.zflags(duel, 0, z)
		zf["panther_copy_cid"] = HERMOS
		zf["panther_copy_until"] = CustomDuelOps.turn_number(duel)
		if int(CustomDuelOps.zflags(duel, 0, z).get("panther_copy_cid", 0)) != HERMOS:
			return null     # the seed did not take, so arm 3 would measure nothing
	duel.run_until_idle(SETTLE)
	return [duel, z]


## Runs the guard on the arm's board and reports whether it opened its picker.
func _arm(data: String, label: String, holder: int, cid: int, with_binding: bool, want_admit: bool) -> void:
	var b: Variant = _board(data, holder, with_binding)
	if b == null:
		_bail("%s: the board (zone holds %d, binding=%s) could not be built" % [label, holder, str(with_binding)])
		return
	var duel = b[0]
	var z: int = int(b[1])
	# The observable is the EQUIP, not a dialog. p1 has exactly one face-up monster, so an admitted guard
	# auto-resolves its one-candidate pick (ask_pick does not ask for a single mandatory candidate) and the card
	# leaves the monster zone. A refused guard returns before collecting candidates, so nothing moves.
	var eq_before: int = (CustomDuelOps.state(duel).get("equip_links", {}) as Dictionary).size()
	var held_before: int = CustomDuelOps.zone_id(duel, 0, z)
	CustomLegendary._hermos_equip_on_summon(duel, 0, z, cid)
	var eq_after: int = (CustomDuelOps.state(duel).get("equip_links", {}) as Dictionary).size()
	var held_after: int = CustomDuelOps.zone_id(duel, 0, z)
	var admitted: bool = eq_after > eq_before or held_after != held_before
	print("  PRINT %s zone_holds=%d cid=%d binding=%s admitted=%s equip_links=%d->%d zone=%d->%d" % [
			label, held_before, cid, str(with_binding), str(admitted), eq_before, eq_after, held_before, held_after])
	_check("%s: the guard %s" % [label, "admits" if want_admit else "refuses"],
			admitted == want_admit, "admitted=%s" % str(admitted))


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_bail("no --data=<pack> on the command line")
		print("== DRAIN 3243 COPY GUARD UNVERIFIED")
		get_tree().quit(2)
		return
	print("== Copy-aware guard in CustomLegendary._hermos_equip_on_summon (Hermos 3502, copier 3243)")
	# Control first, so arm 3 cannot pass by a guard that admits everything.
	_arm(data, "arm 1 control: a real Hermos zone", HERMOS, HERMOS, false, true)
	_arm(data, "arm 2 refuse: a zone that is not the card", PLAIN, HERMOS, false, false)
	_arm(data, "arm 3 fix: a copier carrying a Hermos binding", PANTHER, HERMOS, true, true)
	_arm(data, "arm 4 over-reach: a copier with no binding", PANTHER, HERMOS, false, false)
	if unverified:
		print("== DRAIN 3243 COPY GUARD UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== DRAIN 3243 COPY GUARD %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
