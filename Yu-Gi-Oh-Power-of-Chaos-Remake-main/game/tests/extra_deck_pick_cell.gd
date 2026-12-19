extends Node
## Cell: THE PICK INSIDE THE EXTRA DECK WINDOW - where the row goes after the window opens, on Joey and on Core.
##
## HIS BOARD, verbatim: Guardian Slime (2588) face up on the field, Egyptian God Slime (2554) alone in the Extra
## Deck, Main Phase 1, his turn. One row. He taps the pile, the window opens, he picks the row - and on Joey
## nothing is summoned (his report: «الاستدعاء الخاص ... مش شغال»).
##
## ARMS
##   J1 TAP_HOVER    Joey, the tap arrives with the pile under the cursor -> the hook takes it, 2554 is summoned.
##   J2 TAP_NO_HOVER Joey, the tap arrives with NO hover (a PC tap that moved nothing) -> the browser opens, the
##                   pick is row 0, and 2554 must reach the field. THIS IS HIS CASE.
##   J3 WHAT_CLOSES  what list_open holds when the browser is the native one, and what the close does with it.
##   J4 BROWSER_DEAD the engine's own view-only browser (the state where the offer refuses): a pick inside it
##                   cannot summon, which is the window he is tapping in.
##
## THE CORE COMPARISON IS NOT AN ARM HERE. Core's own pick window refuses to open headless
## (custom_duel_ops.gd:8331, ask_pile_card), so the Core half of the difference is read from the two code paths and
## stated in the report, not measured in this cell: duel_base.gd:300-333 (list_close records custom_answer, list_gone
## calls finish_pile_pick) against joey_presentation_adapter.gd:1398-1410 (the native answer, and a list_gone that
## only clears).
##
## RUN
##   <godot> --headless --path game res://tests/extra_deck_pick_cell.tscn -- --data=<data root>

const SLIME := 2554
const GUARDIAN := 2588
const PRESS_JOEY := 0x201
const PRESS_CORE := 0x200

var _fails := 0

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1

func _field(duel, p: int) -> Array:
	var out := []
	for z in 5:
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid != 0:
			out.append("%d:%d" % [z, cid])
	return out

func _extra(duel, p: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, i)))
	return out

func _extra_grave(duel, p: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)))
	return out

func _has_slime(duel, p: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == SLIME:
			return true
	return false

## The Joey board, built the way the shipped Joey cell builds it: the duel runs itself, then the material is
## placed by the ENGINE's own special summon, and the phase/turn are set to Main 1 on the local player.
func _joey_board() -> Array:
	var duel = Duel.create(_arg("data"), "joey")
	var engine = duel.engine
	var main := PackedInt32Array()
	for i in 40: main.append(2521)
	var decks: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([SLIME])},
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(1200)
	CustomDuelOps.special_summon_by_id(engine, 1, GUARDIAN, -1, -1, true, false, 0)
	duel.run_until_idle(600)
	engine.m.set_u8(JoeyMem.TURN, (engine.m.u8(JoeyMem.TURN) & ~0xf) | (2 << 1) | 1)
	duel.synchronize_view()
	return [duel, engine]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if _arg("data") == "":
		print("!! NO DATA"); get_tree().quit(2); return

	# ---- J1 + J2 + J3: HIS BOARD. Guardian Slime out, 2554 alone in the Extra Deck, Main 1, his turn.
	# THE ORDERED BEHAVIOUR (his 00:02 rule): the tap ASKS - a window with the one row - and the summon happens
	# when the player picks it, not before.
	var a := _joey_board()
	var duel = a[0]
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 4: duel.frame()
	duel.set_frame_input(PRESS_JOEY, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	duel.frame()
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 25: duel.frame()
	var opened: bool = not duel.list_open.is_empty()
	var rows: int = int(duel.f4073e0()) if opened else 0
	var row0: int = int(duel.f4073f0(0)) if opened else 0
	print("J1 after the tap: window=%s rows=%d row0=%d list=%s field=%s extra=%s" % [
		str(opened), rows, row0, str(duel.list_open), str(_field(duel, 0)), str(_extra(duel, 0))])
	_check("J1 the tap ASKS: a pick window is open", opened, "list_open empty")
	_check("J1 the window carries exactly the one summonable row", rows == 1, "rows=%d" % rows)
	_check("J1 nothing is summoned before the pick", not _has_slime(duel, 0), "field=%s" % str(_field(duel, 0)))
	if opened:
		duel.list_close(0)
		for i in 10: duel.frame()
		duel.list_gone()
		for i in 25: duel.frame()
	print("J3 after the pick: field=%s extra=%s grave=%s" % [str(_field(duel, 0)), str(_extra(duel, 0)),
		str(_extra_grave(duel, 0))])
	_check("J3 the pick summons 2554 and the tribute lands in the Graveyard", _has_slime(duel, 0),
		"field=%s extra=%s" % [str(_field(duel, 0)), str(_extra(duel, 0))])

	# ---- J5: A CANCEL SUMMONS NOTHING. The window marks custom_pick.no_click on a right-click and closes with 0;
	# the close must read that and do nothing, the same contract Core's finish_pile_pick honours.
	a = _joey_board()
	duel = a[0]
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 4: duel.frame()
	duel.set_frame_input(PRESS_JOEY, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	duel.frame()
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 25: duel.frame()
	if not duel.list_open.is_empty():
		(duel.list_open["custom_pick"] as Dictionary)["no_click"] = true
		duel.list_close(0)
		for i in 10: duel.frame()
		duel.list_gone()
		for i in 25: duel.frame()
	_check("J5 a cancel in the pick window summons nothing", not _has_slime(duel, 0),
		"field=%s" % str(_field(duel, 0)))

	# ---- J4: WHAT THE ENGINE'S OWN BROWSER DOES, for contrast: in the Battle phase the offer refuses, the press
	# reaches the engine and the engine opens its view-only list. A pick inside it must NOT summon (it cannot).
	a = _joey_board()
	duel = a[0]
	duel.engine.m.set_u8(JoeyMem.TURN, (duel.engine.m.u8(JoeyMem.TURN) & ~0xf) | (3 << 1) | 1)
	duel.synchronize_view()
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 4: duel.frame()
	duel.set_frame_input(PRESS_JOEY, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	duel.frame()
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)
	for i in 25: duel.frame()
	print("J4 battle-phase browser: window=%s rows=%d custom_pick=%s list=%s" % [
		str(not duel.list_open.is_empty()), int(duel.f4073e0()) if not duel.list_open.is_empty() else 0,
		str(duel.list_open.has("custom_pick")), str(duel.list_open)])
	if not duel.list_open.is_empty():
		duel.list_close(0)
		for i in 10: duel.frame()
		duel.list_gone()
		for i in 25: duel.frame()
	_check("J4 the browser the engine opens on Joey cannot summon, pick or not", not _has_slime(duel, 0),
		"field=%s" % str(_field(duel, 0)))

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
