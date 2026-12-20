extends Node
## PROBE (2026-12-19, night): does scenes/duel/extra_mark.gd offers() - the ONE call site that puts the green dot
## on the Joey Extra Deck pile (replay_viewer.gd:1321) - ever answer true on a Joey board, and if not, which of its
## three terms is the one that never becomes true?
##   term 1  phase in {2,4} read from duel.m.u8(0xa133f2) bits 1-3
##   term 2  (tp & 1) == (p & 1)         the turn bit, same byte
##   term 3  duel.extra_deck_summonable(p)   the mirror's feasibility list
## The board is the one the shipped Joey cell uses: Guardian Slime 2588 on the field through the ENGINE's own
## placement, Egyptian God Slime 2554 alone in the Extra Deck.

const ExtraMark := preload("res://scenes/duel/extra_mark.gd")

var _duel
var _engine

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

func _line(tag: String) -> void:
	var et: int = _engine.m.u8(JoeyMem.TURN)
	var tp: int = _duel.m.u8(0xa133f2)
	var summable: bool = bool(_duel.extra_deck_summonable(0))
	print("%s engTURN=0x%02x ph=%d tb=%d | mirror_a133f2=0x%02x ph=%d tb=%d | summable0=%s feasible0=%s | offers(0)=%s offers(1)=%s | local_native=%d view0=%d hot_seat=%s" % [
		tag, et, (et >> 1) & 7, et & 1, tp, (tp >> 1) & 7, tp & 1, str(summable),
		str(_duel.extra_deck_feasible(0)), str(ExtraMark.offers(_duel, 0)), str(ExtraMark.offers(_duel, 1)),
		int(_duel.local_native_player), int(_duel._view_player(0)), str(_duel.hot_seat)])

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	if data == "":
		print("!! NO DATA"); get_tree().quit(2); return
	_duel = Duel.create(data, "joey")
	if _duel == null:
		print("!! Duel.create(data,'joey') returned null"); get_tree().quit(2); return
	_engine = _duel.engine
	var main := PackedInt32Array()
	for i in 40: main.append(2521)
	var decks: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([2554])},
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	var z: int = CustomDuelOps.special_summon_by_id(_engine, 1, 2588, -1, -1, true, false, 0)
	_duel.run_until_idle(1200)
	print("== placed 2588 in engine zone %d; wait=%s" % [z, str(_duel.waiting_for_player())])
	_line("WAIT")
	for tb in [0, 1]:
		for ph in 6:
			_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (ph << 1) | tb)
			_duel.synchronize_view()
			_line("P%d T%d" % [ph, tb])
	get_tree().quit(0)
