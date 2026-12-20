extends Node
## PROBE (2026-12-19): can the MARK and the OFFER disagree on a real Joey board?
## The row mark (duel_list_window._extra_has_mark) asks duel.extra_deck_feasible(p) - the MIRROR, with NO phase
## and NO turn gate. My hook asks extra_offer_slots(p) - the ENGINE, gated on a Main phase and on the pile owner's
## turn. So the two can only disagree on those two gates, and this probe reads both, plus the raw bytes, across a
## real duel's phases and turns.

var _adapter
var _engine

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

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

func _line(tag: String) -> void:
	var turn: int = _engine.m.u8(JoeyMem.TURN)
	var mirror: int = _adapter.m.u16(0xa133f2)
	var ep := 1
	var eng_atk: int = CustomDuelOps.eff_atk(_engine, ep, 0)
	var mir_atk: int = CustomDuelOps.eff_atk(_adapter, 0, 0)
	print("%s TURN=0x%02x (phase=%d turnbit=%d) mirror_a133f2=0x%04x (phase=%d turn_p=%d) | mark(extra_deck_feasible)=%s offer(engine)=%s | atk eng=%d mirror=%d | field=%s extra=%s" % [
		tag, turn, (turn >> 1) & 7, turn & 1, mirror, (mirror >> 1) & 7, mirror & 1,
		str(_adapter.extra_deck_feasible(0)), str(_adapter.extra_offer_slots(0)), eng_atk, mir_atk,
		str(_field(ep)), str(_pile(ep, 12))])

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	_adapter = Duel.create(data, "joey")
	_engine = _adapter.engine
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var side := PackedInt32Array()
	var decks: Array[Dictionary] = [
		{"main": main, "side": side, "fusion": PackedInt32Array([2554])},
		{"main": main, "side": side, "fusion": PackedInt32Array()},
	]
	_adapter.start_normal(decks, 0, 1234)
	_adapter.run_until_idle(1200)
	# 2588 through the ENGINE's own route, then let its continuous effects settle.
	var z: int = CustomDuelOps.special_summon_by_id(_engine, 1, 2588, -1, -1, true, false, 0)
	_adapter.run_until_idle(1200)
	print("== placed 2588 -> zone %d" % z)
	_line("S0")
	# THE GATE TABLE: every phase value the engine can hold, on the human's turn and on the CPU's. The mark has no
	# phase or turn gate; the offer has both. This says, for each, whether the two disagree - which is the only way
	# "the mark is on and the browser opens" can happen while the engine's board is fine.
	for turn_bit in [1, 0]:
		for ph in 6:
			_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (ph << 1) | turn_bit)
			_adapter.synchronize_view()
			_line("P%d T%d" % [ph, turn_bit])
	get_tree().quit(0)
