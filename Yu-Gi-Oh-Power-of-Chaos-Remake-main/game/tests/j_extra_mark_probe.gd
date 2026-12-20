extends Node
## PROBE (2026-12-19): THE SAME CLICK ON BOTH ENGINES. Cursor on the Extra Deck pile of the human's seat,
## one press with the scene's own confirm mask (normal_duel.gd:934: 0x201 joey, 0x200 yugi), engine at a real
## wait point. Board: 2588 Guardian Slime out, 2554 alone in the Extra Deck.
##   xvfb-run -a <godot> --path game res://tests/j_extra_mark_probe.tscn -- --data=<repo root> --game=joey|yugi

var _duel
var _engine
var _game := "joey"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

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

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	_game = _arg("game", "joey")
	_duel = Duel.create(data, _game)
	_engine = _duel.engine if _game == "joey" else _duel
	var ep := 1 if _game == "joey" else 0
	var vp := 0
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var side := PackedInt32Array()
	var decks: Array[Dictionary] = [
		{"main": main, "side": side, "fusion": PackedInt32Array([2554])},
		{"main": main, "side": side, "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	var z: int = CustomDuelOps.special_summon_by_id(_engine, ep, 2588, -1, -1, true, false, 0)
	_duel.run_until_idle(600)
	print("== %s board field(p%d)=%s extra(p%d)=%s wait=%s dot=%s" % [_game, ep, str(_field(ep)), ep,
		str(_pile(ep, 12)), str(_duel.call("waiting_for_player") if _duel.has_method("waiting_for_player") else "n/a"), str(_duel.extra_deck_summonable(vp))])
	var hover := {"p": vp, "loc": 12, "i": 0}
	var press := 0x201 if _game == "joey" else 0x200
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 5:
		_duel.frame()
	print("%s HOVER loc12 -> dlg=%s list=%s" % [_game, str(not _duel.dialog_open.is_empty()),
		str(not _duel.list_open.is_empty())])
	_duel.set_frame_input(press, 0, hover, -1)
	_duel.frame()
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 25:
		_duel.frame()
	print("%s CLICK -> dlg=%s list=%s field(p%d)=%s extra(p%d)=%s grave(p%d)=%s" % [_game,
		str(not _duel.dialog_open.is_empty()), str(not _duel.list_open.is_empty()), ep, str(_field(ep)), ep,
		str(_pile(ep, 12)), ep, str(_pile(ep, 14))])
	var ok: bool = _field(ep).has("0:2554") or _field(ep).has("1:2554") or _field(ep).has("2:2554")

	# ---- CONTROL: the same tap on a board where nothing is feasible must still browse (the fix must not turn
	# every tap into a summon).
	_duel = Duel.create(data, _game)
	_engine = _duel.engine if _game == "joey" else _duel
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	var z2: int = CustomDuelOps.special_summon_by_id(_engine, ep, 81, -1, -1, true, false, 0)
	_duel.run_until_idle(600)
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 5:
		_duel.frame()
	_duel.set_frame_input(press, 0, hover, -1)
	_duel.frame()
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 25:
		_duel.frame()
	print("BROWSE %s control (81 on the field) -> dlg=%s list=%s field(p%d)=%s extra(p%d)=%s" % [_game,
		str(not _duel.dialog_open.is_empty()), str(not _duel.list_open.is_empty()), ep, str(_field(ep)), ep,
		str(_pile(ep, 12))])

	print("VERDICT %s the tap on the Extra Deck pile summons 2554: %s" % [_game, str(ok)])
	get_tree().quit(0)
