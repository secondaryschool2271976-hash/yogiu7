extends Node
## Cell: THE EXTRA DECK SPECIAL SUMMON ON THE JOEY ENGINE - the tap, the browse control, and the mark's state.
##
## WHY THIS CELL EXISTS. On 2026-12-19 the same tap was measured on both engines, same board, same click: in Yugi
## the pile offers the summon (duel_port_m.gd f5710b0 loc 12 -> mask 0x400, action 11) and the card lands; in Joey
## the native engine computed one action for the same object (0x1000) and it opened the view-only browser, so the
## green mark said "summonable" while the tap could only browse. No cell could hold that on Joey: every Extra Deck
## fixture in the corpus is refused there ("act kind 'st_native' writes the yugi/kaiba memory map"), and the
## extra_mark op lives inside st_native steps. This cell drives the ADAPTER, which is what the Joey scene drives.
##
## WHAT IT READS
##   state   adapter.extra_deck_summonable(p) - the function scenes/duel/extra_mark.gd offers() calls.
##   tap     the call normal_duel.gd:933-934 makes: set_frame_input(press, 0, hover, -1) with the scene's own
##           confirm mask (0x201 joey), cursor on the local seat's Extra Deck pile, engine at a player wait point.
##   board   the ENGINE's zones and piles, so a move that only touched the adapter's read mirror cannot pass.
##
## ARMS
##   A MARK_ON     Guardian Slime 2588 out, 2554 alone in the Extra Deck -> the state reads summonable.
##   B TAP+PICK    the same board, one click on the pile -> the pick window with the one feasible row, and the
##                 pick (never the click) -> 2554 on the field and 2588 in the Graveyard.
##   C BROWSE      nothing feasible (81 out instead) -> the click still opens the list and nothing is summoned.
##   D MARK_OFF    the C board -> the state reads NOT summonable.
##
## RUN
##   xvfb-run -a <godot> --path game res://tests/extra_deck_joey_cell.tscn -- --data=<repo root> [--out=dir]

const SLIME := 2554
const GUARDIAN := 2588
const DRAGON := 81
const PRESS := 0x201

var _fails := 0
var _duel
var _engine
var _out := "/tmp/joeyshots"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1

func _pile(p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(_engine, p, loc):
		out.append(CustomDuelOps.raw_id(_engine, CustomDuelOps.pile_idx(_engine, p, loc, i)))
	return out

func _field(p: int) -> Array:
	var out := []
	for z in 5:
		var cid: int = CustomDuelOps.zone_id(_engine, p, z)
		if cid != 0:
			out.append("%d:%d" % [z, cid])
	return out

func _board(material: int) -> void:
	var data := _arg("data")
	_duel = Duel.create(data, "joey")
	_engine = _duel.engine
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var side := PackedInt32Array()
	var decks: Array[Dictionary] = [
		{"main": main, "side": side, "fusion": PackedInt32Array([SLIME])},
		{"main": main, "side": side, "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	# The material goes onto the field through the engine's own placement, as the harness's jfield does.
	CustomDuelOps.special_summon_by_id(_engine, 1, material, -1, -1, true, false, 0)
	_duel.run_until_idle(600)

func _tap() -> void:
	var hover := {"p": 0, "loc": 12, "i": 0}
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 5:
		_duel.frame()
	_duel.set_frame_input(PRESS, 0, hover, -1)
	_duel.frame()
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 25:
		_duel.frame()

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	_out = _arg("out", _out)
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/bin and common/duel>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)

	# ---- A + B: Guardian Slime out, 2554 alone in the Extra Deck.
	_board(GUARDIAN)
	print("A board field(p1)=%s extra(p1)=%s dot=%s wait=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(_duel.extra_deck_summonable(0)), str(_duel.waiting_for_player())])
	_check("A the mark's state reads summonable with Guardian Slime out", bool(_duel.extra_deck_summonable(0)),
		"extra_deck_summonable(0)=%s" % str(_duel.extra_deck_summonable(0)))
	_tap()
	print("B after the tap: field(p1)=%s extra(p1)=%s grave(p1)=%s list=%s dlg=%s" % [str(_field(1)),
		str(_pile(1, 12)), str(_pile(1, 14)), str(not _duel.list_open.is_empty()),
		str(not _duel.dialog_open.is_empty())])
	# THE TAP ASKS (2026-12-20, the player's own rule): even one legal option is a question, so the tap opens the
	# pick window and summons nothing until a row is chosen.
	_check("B the tap opens the pick window with the one feasible row and summons nothing yet",
		not _duel.list_open.is_empty() and int(_duel.f4073e0()) == 1
			and not (_field(1).has("0:2554") or _field(1).has("1:2554") or _field(1).has("2:2554")
				or _field(1).has("3:2554") or _field(1).has("4:2554")),
		"list=%s rows=%d field=%s" % [str(not _duel.list_open.is_empty()),
			int(_duel.f4073e0()) if not _duel.list_open.is_empty() else -1, str(_field(1))])
	if not _duel.list_open.is_empty():
		_duel.list_close(0)
		for i in 10: _duel.frame()
		_duel.list_gone()
		for i in 25: _duel.frame()
	print("B after the pick: field(p1)=%s extra(p1)=%s grave(p1)=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(_pile(1, 14))])
	_check("B the pick on the Extra Deck pile summons 2554", _field(1).has("0:2554") or _field(1).has("1:2554")
		or _field(1).has("2:2554") or _field(1).has("3:2554") or _field(1).has("4:2554"),
		"field=%s extra=%s" % [str(_field(1)), str(_pile(1, 12))])
	_check("B the tribute is in the Graveyard", _pile(1, 14).has(GUARDIAN), "grave=%s" % str(_pile(1, 14)))

	# ---- C + D: the control, nothing to tribute.
	_board(DRAGON)
	print("C board field(p1)=%s extra(p1)=%s dot=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(_duel.extra_deck_summonable(0))])
	_tap()
	print("C after the tap: field(p1)=%s extra(p1)=%s list=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(not _duel.list_open.is_empty())])
	_check("C nothing is feasible, so the tap still opens the browser and summons nothing",
		not _duel.list_open.is_empty() and _pile(1, 12).has(SLIME),
		"list=%s extra=%s" % [str(not _duel.list_open.is_empty()), str(_pile(1, 12))])
	_check("D the mark's state reads NOT summonable with no material out", not bool(_duel.extra_deck_summonable(0)),
		"extra_deck_summonable(0)=%s" % str(_duel.extra_deck_summonable(0)))

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
