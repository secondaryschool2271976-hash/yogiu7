extends Node
## PROBE (2026-12-19, night): DOES THE SHIPPED DRAW PUT THE GREEN DOT ON A JOEY EXTRA DECK PILE?
## replay_viewer.gd:1321 is the only place the pile dot is added, and joey_native_normal -> normal_duel ->
## replay_viewer, so the same _redraw runs for Joey. This probe stands up the real viewer over a real Joey
## adapter and counts what the board draw left behind, arm by arm, next to the call site's own answer.

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const LIST_WINDOW := preload("res://scenes/duel/duel_list_window.gd")
const ExtraMark := preload("res://scenes/duel/extra_mark.gd")
const SLIME := 2554
const GUARDIAN := 2588
const DRAGON := 81

var _duel
var _engine
var _viewer
var _vp: SubViewport
var _fails := 0

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok: _fails += 1

func _marks() -> Array:
	var out: Array = []
	for c in _viewer._board.get_children():
		if c is Sprite2D and (c as Sprite2D).material != null:
			var col: Color = (c as Sprite2D).modulate
			if col.g > 0.9 and col.r < 0.5 and col.b < 0.6:
				out.append(c)
	return out

func _arm(tag: String, phase: int, turn_bit: int, want_mark: bool) -> void:
	_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (phase << 1) | turn_bit)
	_duel.synchronize_view()
	if _viewer._visual.table != null:
		_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for i in 4:
		_viewer._visual.advance(1.0 / 30.0)
	_viewer._redraw()
	var m := _marks()
	var offers: bool = bool(ExtraMark.offers(_duel, 0))
	var where := ""
	if not m.is_empty():
		where = str((m[0] as Sprite2D).position)
	print("%s phase=%d turn_bit=%d | summable=%s feasible=%s offers(0)=%s | marks=%d at=%s | pile_count=%d" % [
		tag, phase, turn_bit, str(_duel.extra_deck_summonable(0)), str(_duel.extra_deck_feasible(0)),
		str(offers), m.size(), where, CustomDuelOps.pile_count(_duel, 0, CustomDuelOps.LOC_FUSION)])
	var ok: bool = (m.size() == 1) == want_mark and offers == want_mark
	if not ok: _fails += 1
	print("%s %s (want_mark=%s)" % ["PASS" if ok else "FAIL", tag, str(want_mark)])

## Open the real list window over the Extra Deck and ask it for the row of the one feasible card.
func _row_marks(tag: String, phase: int, turn_bit: int, quiet := false) -> bool:
	_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (phase << 1) | turn_bit)
	_duel.synchronize_view()
	_duel.f407580(0, CustomDuelOps.LOC_FUSION, 0, 0)
	var w := LIST_WINDOW.new()
	w.setup(self, _duel, "joey")
	add_child(w)
	var ix: int = CustomDuelOps.pile_idx(_duel, 0, CustomDuelOps.LOC_FUSION, 0)
	var marked: bool = bool(w.call("_extra_has_mark", ix))
	if not quiet:
		print("  rows=%d ix=%d offers=%s feasible=%s" % [int(_duel.f4073e0()), ix,
			str(_duel.extra_pile_offers(0)), str(_duel.extra_deck_feasible(0))])
	w.queue_free()
	_duel.list_open = {}
	return marked

func _ready() -> void:
	_run.call_deferred()

func _board(material: int) -> void:
	_duel = Duel.create(_arg("data"), "joey")
	_engine = _duel.engine
	var main := PackedInt32Array()
	for i in 40: main.append(2521)
	var decks: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([SLIME])},
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	_duel.start_normal(decks, 0, 1234)
	_duel.run_until_idle(1200)
	CustomDuelOps.special_summon_by_id(_engine, 1, material, -1, -1, true, false, 0)
	_duel.run_until_idle(600)

func _run() -> void:
	if _arg("data") == "":
		print("!! NO DATA"); get_tree().quit(2); return
	_board(GUARDIAN)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1050, 600)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_viewer = VIEWER.new("joey", "replay")
	_viewer._duel = _duel
	_vp.add_child(_viewer)
	if _viewer._visual == null:
		_viewer._setup_presentation()
	_viewer._visual.reset(_duel)
	# ---- the ROW dot, on the same two states: it must follow the pile's own question, not a list without a gate.
	print("ROW main1 %s" % _row_marks("main1", 2, 1))
	_check("F the row of the summonable card is marked in Main 1 on his turn", _row_marks("main1", 2, 1, true))
	print("ROW battle %s" % _row_marks("battle", 3, 1))
	_check("G the same row is NOT marked in the Battle Phase, where the pile's tap would only browse",
		not _row_marks("battle", 3, 1, true))
	# ---- STALENESS: the live scene only redraws the board when the hand, the table, the hand visibility or the
	# visual state changed (_advance_visual). A PHASE or TURN change is none of those, so the dot can keep the
	# answer it was drawn with. This arm walks the frame path instead of calling _redraw directly.
	_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (2 << 1) | 1)
	_duel.synchronize_view()
	_viewer._redraw()
	print("STALE before: marks=%d offers=%s" % [_marks().size(), str(ExtraMark.offers(_duel, 0))])
	_engine.m.set_u8(JoeyMem.TURN, (_engine.m.u8(JoeyMem.TURN) & ~0xf) | (3 << 1) | 1)
	_duel.synchronize_view()
	for i in 6:
		_viewer._advance_visual(1.0 / 30.0)
	print("STALE after phase 2 -> 3 with no table change: marks=%d offers=%s" % [_marks().size(), str(ExtraMark.offers(_duel, 0))])
	print("== joey viewer stood up; local_native=%d view0=%d" % [int(_duel.local_native_player), int(_duel._view_player(0))])
	_arm("A main1 local turn", 2, 1, true)
	_arm("B battle local turn", 3, 1, false)
	_arm("C main1 cpu turn", 2, 0, false)
	_arm("D main2 local turn", 4, 1, true)
	_board(DRAGON)
	_viewer._duel = _duel
	_viewer._visual.reset(_duel)
	_arm("E main1 local turn, no material", 2, 1, false)
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
