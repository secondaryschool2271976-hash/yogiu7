extends Node
## PROBE (2026-12-19): the MULTI-CARD pick arm of the Joey Extra Deck offer.
## Board: X-Head Cannon 2686, Y-Dragon Head 2690, Z-Metal Tank 2692 on the field -> 2687, 2688, 2689, 2691 are all
## feasible; 2554 sits on top of the pile and is NOT feasible. The cursor is on the top card, so the resolver must
## answer "ask", open the filtered window with the FOUR feasible rows, and summon the row that is picked.

var _duel
var _engine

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
	_duel = Duel.create(data, "joey")
	_engine = _duel.engine
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var side := PackedInt32Array()
	var decks: Array[Dictionary] = [
		{"main": main, "side": side, "fusion": PackedInt32Array([2687, 2688, 2689, 2691, 2554])},
		{"main": main, "side": side, "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	for pair in [[2686, 0], [2690, 1], [2692, 2]]:
		CustomDuelOps.special_summon_by_id(_engine, 1, int(pair[0]), -1, -1, true, false, int(pair[1]))
	_duel.run_until_idle(800)
	print("== board field(p1)=%s extra(p1)=%s dot=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(_duel.extra_deck_summonable(0))])
	var hover := {"p": 0, "loc": 12, "i": 4}
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 5:
		_duel.frame()
	_duel.set_frame_input(0x201, 0, hover, -1)
	_duel.frame()
	_duel.set_frame_input(0, 0, hover, -1)
	for i in 20:
		_duel.frame()
	print("ASK list=%s open=%s" % [str(not _duel.list_open.is_empty()), str(_duel.list_open)])
	var rows := []
	for i in _duel.f4073e0():
		rows.append(_duel.cards.id_of(_duel.f4073f0(i)) & 0xffff)
	print("ASK rows=%s" % str(rows))
	if not _duel.list_open.is_empty():
		_duel.list_close(1)
		_duel.run_until_idle(800)
		for i in 20:
			_duel.frame()
	print("AFTER PICK 1: field(p1)=%s extra(p1)=%s list=%s" % [str(_field(1)), str(_pile(1, 12)),
		str(not _duel.list_open.is_empty())])
	get_tree().quit(0)
