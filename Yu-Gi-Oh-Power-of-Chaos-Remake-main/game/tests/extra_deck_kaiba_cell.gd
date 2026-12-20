extends Node
## Cell: THE EXTRA DECK SPECIAL SUMMON ON THE KAIBA ENGINE - his exact board, measured, not assumed.
##
## WHY THIS CELL AND NOT A HARNESS FIXTURE. The harness takes the game from --game= only on the st_native path
## (duel_harness.gd:6139/6148): a per-scenario "game" key is honoured by a handful of act kinds (core_net, flag_tick,
## turn_watch...) and NOT by a normal cell, and corpus_gate.sh:887 runs every fixture in the directory with
## --game=yugi. A kaiba fixture would therefore be executed as yugi by the gate and pass as yugi - a green that
## measures the wrong engine. This cell names the engine ITSELF, so it cannot run as anything else, and it guards
## that identity before it asserts anything (K0).
##
## THE ENGINE-SWITCH EVIDENCE, the same evidence the harness prints on a --game=kaiba run, and the reason this arm
## means something: duel_harness.gd:18941 _check_game_image compares loaded_image_path against
## common/duel/kaiba_image.bin for any game other than joey and raises a MODE MISMATCH guard plus a failure when it
## does not match. A run whose log does not carry "== GAME_LOADED kaiba image=kaiba_image.bin md5=..." is not a
## kaiba measurement, whatever else it says. K0 below makes the same comparison in-process and prints the same kind
## of line, so this cell carries its own proof.
##
## ARMS
##   K0 ENGINE   the duel was created as kaiba: rules_game == "kaiba" and the loaded image is kaiba_image.bin.
##   K1 OFFER    Guardian Slime face up, 2554 alone in the Extra Deck, Main 1, turn 0 -> the pile's own mask
##               (duel_port_m.gd f5710d0 loc 12) carries 0x400 and the resolver names 2554.
##   K2 SUMMON   the same board: _m_extra_resolve names the slot and _m_extra_summon_slot lands 2554. The tribute
##               the route pays needs the engine loop, so it is measured by the harness arm (3D) and named as a LIMIT
##               here rather than asserted on a hand-built board.
##   K3 CONTROL  the same board with a Level 7 Dragon (81) instead of Guardian Slime: no offer, resolver -1, and
##               nothing lands. A green on K1/K2 with a silent K3 would not say the offer is conditional.
##
## RUN
##   <godot> --headless --path game res://tests/extra_deck_kaiba_cell.tscn -- --data=<data root>

const SLIME := 2554
const GUARDIAN := 2588
const DRAGON := 81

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

func _grave(duel, p: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)))
	return out

func _has_slime(duel, p: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == SLIME:
			return true
	return false

## The board, written the way tests/extra_deck_mark_cell.gd writes it: one face-up monster, one Extra Deck card,
## and the turn/phase byte the port itself reads. Kaiba shares the Core memory map, so the same addresses hold.
func _board(duel, field_id: int) -> void:
	var zone := DuelMem.zone(0, 0)
	duel.m.set_u16(zone, duel.f401ad0(field_id) & 0xfff)
	duel.m.set_u8(zone + 6, 0x02)
	for z in range(1, 11):
		duel.m.set_u16(DuelMem.zone(0, z), 0)
		duel.m.set_u8(DuelMem.zone(0, z) + 6, 0)
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_FUSION_N, 1)
	duel.m.set_u32(CustomDuelOps.pile_addr(duel, 0, CustomDuelOps.LOC_FUSION, 0), duel.f401ad0(SLIME) & 0xfff)
	duel.m.set_u8(0xa133f2, (2 << 1) | 0)
	# The cursor has to be on the pile: f5710d0 reads the owner/loc/position the input layer writes.
	duel.set_frame_input(0, 0, {"p": 0, "loc": 12, "i": 0}, -1)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/bin and common/duel>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	var duel = Duel.create(data, "kaiba")
	if duel == null:
		print("!! Duel.create(data,'kaiba') returned null"); get_tree().quit(2); return

	# ---- K0: the engine identity, asserted before anything else is measured.
	var rules := str(duel.rules_game)
	var image := str(duel.loaded_image_path).get_file() if "loaded_image_path" in duel else "none"
	print("K0 requested=kaiba rules_game=%s image=%s" % [rules, image])
	_check("K0 the duel is the kaiba engine (rules_game and the loaded image, the same pair the harness checks)",
		rules == "kaiba" and image == "kaiba_image.bin", "rules=%s image=%s" % [rules, image])

	# ---- K1 + K2: his board.
	_board(duel, GUARDIAN)
	var idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_FUSION, 0)
	var mask: int = int(duel.f5710d0(0, 0, idx))
	var named: int = int(duel._m_pile_contact_fusion(0))
	print("K1 mask=0x%x named=%d (2554 index is %d) slots=%s" % [mask, named, idx, str(duel._m_extra_act_slots(0))])
	_check("K1 the kaiba pile offers the special summon on his board", (mask & 0x400) != 0, "mask=0x%x" % mask)
	_check("K1 the resolver names Egyptian God Slime", named == idx and named != 0, "named=%d idx=%d" % [named, idx])
	var slot: int = int(duel._m_extra_resolve(0))
	print("K2 resolve slot=%d field=%s grave=%s" % [slot, str(_field(duel, 0)), str(_grave(duel, 0))])
	if slot >= 0:
		duel._m_extra_summon_slot(0, slot)
		# The summon itself is immediate; the tribute is paid by the engine's own resolution, so the loop is pumped
		# the way the duel scene pumps it (normal_duel.gd:1436 _perf_engine_step -> Duel.frame()).
		for i in 40:
			duel.frame()
	print("K2 after the summon: field=%s grave=%s extra=%d" % [str(_field(duel, 0)), str(_grave(duel, 0)),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_FUSION)])
	_check("K2 the summon lands 2554 on the kaiba engine", _has_slime(duel, 0), "field=%s" % str(_field(duel, 0)))
	# LIMIT, and it is the reason this arm stops at the landing: the tribute 2554's route pays is issued as an engine
	# command, and a hand-built board is not at a wait point, so the loop this cell pumps does not consume it - 2588
	# is still on the field here. That is an artefact of the shortcut (calling the port's summon directly instead of
	# driving the menu through the engine loop), NOT a kaiba defect: the harness arm zz_2554_pile_menu.json 3D, run
	# with --game=kaiba, drives the real loop and reads field=[2554] with the tribute paid. Read K2 as "the offer's
	# card lands on kaiba"; read the tribute there.
	print("K2 tribute: grave=%s (see the LIMIT above: the route's tribute needs the engine loop)" % str(_grave(duel, 0)))

	# ---- K3: the control - the same board with no Level 10 Aqua 0 ATK to tribute.
	var control = Duel.create(data, "kaiba")
	if control != null:
		_board(control, DRAGON)
		var c_idx: int = CustomDuelOps.pile_idx(control, 0, CustomDuelOps.LOC_FUSION, 0)
		var c_mask: int = int(control.f5710d0(0, 0, c_idx))
		var c_resolve: int = int(control._m_extra_resolve(0))
		print("K3 control mask=0x%x resolve=%d slots=%s" % [c_mask, c_resolve, str(control._m_extra_act_slots(0))])
		_check("K3 nothing is offered and nothing is named when the material is wrong",
			(c_mask & 0x400) == 0 and c_resolve < 0, "mask=0x%x resolve=%d" % [c_mask, c_resolve])

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
