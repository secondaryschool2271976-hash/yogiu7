extends Node
## One regression cell: menu and direct engine execution for BOTH normal hand actions, with two Tributes ready.
## Run: godot --path game res://tests/duel_harness/gate_741_summon_set.tscn -- --data=/path/to/data --game=yugi
## Repeat with --game=joey or --game=kaiba. The direct actions deliberately ignore the hand menu's answer.

const CARD := 741
const CONTROL := 81 # Red-Eyes B. Dragon, an ordinary Level 7 Normal Monster.
const TRIBUTES := [454, 1] # Barrel Rock and Mystical Elf; neither can pay 741's printed Metalmorph cost.
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	var prefix := "--%s=" % key
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback


func _check(ok: bool, label: String) -> bool:
	print("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_failures += 1
	return ok


func _slot(eng, p: int, cid: int) -> int:
	return CustomDuelOps.find_pile_index_by_id(eng, p, CustomDuelOps.LOC_HAND, cid)


func _menu(eng, p: int, cid: int, joey: bool) -> int:
	var slot := _slot(eng, p, cid)
	var idx: int = CustomDuelOps.pile_idx(eng, p, CustomDuelOps.LOC_HAND, slot)
	return eng.f5a02a0(idx, p, slot) if joey else eng.f570450(p, slot, idx)


func _begin_action(eng, p: int, cid: int, is_set: bool, joey: bool) -> int:
	var slot := _slot(eng, p, cid)
	var idx: int = CustomDuelOps.pile_idx(eng, p, CustomDuelOps.LOC_HAND, slot)
	var action := 4 if is_set else 0
	if joey:
		eng.m.set_u16(0xa57802, idx)
		eng.m.set_u16(0xa57804, 2 | (action << 3))
		eng.m.set_u8(0xa57809, 0)
		eng.m.set_u16(0xa5780a, ((11 << 1) | p) << 8)
		eng.m.set_u8(0xa5780c, slot)
		eng.f5b8c60()
		return eng.m.u8(0xa57809)
	eng.m.set_u16(0xa13404, idx)
	eng.m.set_u32(0xa13408, 2 | (action << 2))
	eng.m.set_u8(0xa1340d, 0)
	eng.m.set_u8(0xa1340f, (11 << 1) | p)
	eng.m.set_u8(0xa13410, slot)
	eng.f53a400()
	return eng.m.u8(0xa1340d)


func _live_board(eng, p: int) -> bool:
	return _slot(eng, p, CARD) >= 0 and _slot(eng, p, CONTROL) >= 0 \
		and CustomDuelOps.zone_id(eng, p, 0) == TRIBUTES[0] \
		and CustomDuelOps.zone_id(eng, p, 1) == TRIBUTES[1] \
		and CustomDuelOps.find_zone_of_id(eng, p, CARD) < 0 \
		and CustomDuelOps.pile_count(eng, p, CustomDuelOps.LOC_GRAVE) == 0


func _run() -> void:
	var game := _arg("game", "yugi")
	var duel := Duel.create(_arg("data", ""), game)
	if not _check(duel != null, "%s: load duel and data pack" % game):
		get_tree().quit(1)
		return
	var joey := duel is JoeyPresentationAdapter
	var eng = duel.engine if joey else duel
	var p: int = 1 if joey else 0
	var filler := PackedInt32Array()
	filler.resize(40)
	filler.fill(454)
	var main := filler.duplicate()
	main[0] = CARD
	main[1] = CONTROL
	var decks: Array[Dictionary] = [
		{"main": main, "fusion": PackedInt32Array(), "side": PackedInt32Array()},
		{"main": filler, "fusion": PackedInt32Array(), "side": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	var field := [[], []] if joey else [[{"zone": 0, "card": TRIBUTES[0]}, {"zone": 1, "card": TRIBUTES[1]}], []]
	var warnings := duel.apply_scenario({"hands": [[CARD, CONTROL], []], "field": field})
	duel.run_until_idle(4000)
	if joey:
		for z in TRIBUTES.size():
			CustomDuelOps.special_summon_by_id(eng, p, TRIBUTES[z], -1, -1, true, false, z)
			duel.run_until_idle(1000)
		eng.m.set_u8(JoeyMem.TURN, (eng.m.u8(JoeyMem.TURN) & ~0xf) | 4 | p)
	else:
		eng.m.set_u8(0xa133f2, (eng.m.u8(0xa133f2) & ~0xf) | 4 | p)
	if not _check(warnings.is_empty() and duel.rules_game == game and _live_board(eng, p), "%s: 741 and control in hand, two Tributes on field" % game):
		get_tree().quit(1)
		return
	var mask := _menu(eng, p, CARD, joey)
	_check((mask & 0x11) == 0, "741 menu refuses Tribute Summon and Set: mask=0x%x" % mask)
	var ordinary_mask := _menu(eng, p, CONTROL, joey)
	_check((ordinary_mask & 0x11) == 0x11, "ordinary monster menu offers both: mask=0x%x" % ordinary_mask)
	for is_set in [false, true]:
		var state := _begin_action(eng, p, CARD, is_set, joey)
		var active: bool = (eng.m.u16(0xa57804) & 2) != 0 if joey else (eng.m.u32(0xa13408) & 2) != 0
		_check(state == 0 and not active and _live_board(eng, p), "741 direct %s refused before choosing or paying Tributes (state=%d active=%s)" % ["Set" if is_set else "Tribute Summon", state, active])
	var ordinary_state := _begin_action(eng, p, CONTROL, false, joey)
	_check(ordinary_state != 0, "ordinary Tribute Summon reaches the Tribute flow (state=%d)" % ordinary_state)
	print("== 741 normal hand actions: %s failures=%d" % [game, _failures])
	get_tree().quit(int(_failures != 0))
