extends Node
## card_effect_where_test: does an activation flash draw for a card that is NOT where the command says it is?
##
## PRODUCER (yugi/kaiba): duel/core/duel_port_a.gd f405f90, op 0x72 step 2 -
##   present("card_effect", {"p": p, "card": f401a70(index), "loc": cmd_b(), "c": cmd_c(), "cmd_a": ..., "index": ...})
## PRODUCER (joey, native): scenes/duel/joey_presentation_adapter.gd:805, event 450260 -
##   _emit("card_effect", {"p": ref & 1, "loc": (ref >> 1) & 31, "c": (ref >> 6) & 255,
##                         "card": engine.f4022e0(args[1]) & 0xffff, "native_activation": true, ...})
## CONSUMER: duel_presentation.gd:941 ("card_effect" branch - no test of the card at all), then
##   duel_basic_effects.gd:118-170 decides exists/centre, and duel_presentation.gd:1223 drops the event
##   when large_activation survives.
##
## Both producer shapes are posted here verbatim, through the real consumer. `native_activation` is the
## joey adapter's own field, and it forces exists=true in the normalizer, so the 1223 drop can never fire
## on that path. This cell measures what each shape draws, and what the four legitimate cases must keep.
##
## Run:
##   xvfb-run -a <godot> --path game res://tests/duel_harness/card_effect_where_test.tscn -- --data=/tmp/data/data
const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const BE := preload("res://scenes/duel/duel_basic_effects.gd")
const DuelGeometry := preload("res://scenes/duel/duel_geometry.gd")
const CENTRE := Vector2(525, 300)

var data_dir := "/tmp/data/data"
var game := "yugi"
var duel: Duel
var viewer: Node2D
var pres: Node2D
var vp: SubViewport
var _fails := 0
var _checks := 0

# Chosen from the loaded table at runtime, printed, and refused if absent.
var normal_id := 1504      # Earthbound Spirit, 500/2000, Normal, the card he named
var normal2_id := 0        # another Normal Monster, the 1300/1000 shape he named
var spell_id := 1010       # Pot of Greed, a Spell of the pack
var effect_id := 0         # an Effect Monster, the control for a category test
var nowhere_id := 0        # a real card row that stands nowhere on this board
var spell2_id := 0         # a second Spell, placed in the grave and nowhere else
var spell3_id := 0         # a third Spell, placed in the RIVAL hand and nowhere else

func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d

func _check(label: String, ok: bool, extra := "") -> void:
	_checks += 1
	if not ok: _fails += 1
	print("  %s %s%s" % ["OK  " if ok else "FAIL", label, ("" if extra == "" else "  [" + extra + "]")])

func _ready() -> void:
	data_dir = _arg("data", data_dir)
	game = _arg("game", game)
	Paths.data_dir = data_dir
	Assets.reindex()
	duel = Duel.create(data_dir, game)
	if duel == null:
		print("REFUSED: no duel for %s at %s" % [game, data_dir])
		get_tree().quit(2)
		return
	_pick_cards()
	_build_board()
	_build_presentation()
	_arms()
	print("== CARD EFFECT WHERE %s checks=%d failed=%d" % [game, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)

## Cards come from the loaded table, never from a hardcoded guess: an id the table does not hold would make
## every arm read "nothing drawn" for the wrong reason.
func _pick_cards() -> void:
	var normals: Array[int] = []
	var effects: Array[int] = []
	var spells: Array[int] = []
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id <= 0: continue
		var row: Dictionary = CardDB.by_id(id)
		if row.is_empty(): continue
		var cat := str(row.get("category", ""))
		if cat == "monster":
			if str(row.get("monster_kind", "")) == "normal": normals.append(id)
			else: effects.append(id)
		elif cat == "spell": spells.append(id)
	if normal_id in normals: pass
	elif not normals.is_empty(): normal_id = normals[0]
	if not effects.is_empty(): effect_id = effects[0]
	if not spells.is_empty(): spell_id = spells[0]
	for id in spells:
		if id != spell_id and spell2_id == 0: spell2_id = id
		elif id != spell_id and id != spell2_id and spell3_id == 0: spell3_id = id
	for id in normals:
		if id != normal_id and CardDB.by_id(id).get("atk", 0) == 1300: normal2_id = id; break
	if normal2_id == 0:
		for id in normals:
			if id != normal_id: normal2_id = id; break
	print("PICK normal=%d(%s %d/%d) normal2=%d(%s %d/%d) spell=%d(%s) effect=%d(%s)" % [
		normal_id, _name(normal_id), int(CardDB.by_id(normal_id).get("atk", 0)), int(CardDB.by_id(normal_id).get("defense", 0)),
		normal2_id, _name(normal2_id), int(CardDB.by_id(normal2_id).get("atk", 0)), int(CardDB.by_id(normal2_id).get("defense", 0)),
		spell_id, _name(spell_id), effect_id, _name(effect_id)])
	_check("a Normal Monster row is in the table", normal_id > 0 and duel.cards.index_of(normal_id) >= 0)
	_check("a Spell row is in the table", spell_id > 0 and duel.cards.index_of(spell_id) >= 0)
	# The phantom's id: a real card row that this board never places.
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id > 0 and id not in [normal_id, normal2_id, spell_id, effect_id] and not CardDB.by_id(id).is_empty():
			nowhere_id = id
			break
	print("PICK spell2=%d(%s) spell3=%d(%s) nowhere=%d(%s)" % [spell2_id, _name(spell2_id), spell3_id, _name(spell3_id), nowhere_id, _name(nowhere_id)])
	_check("a second Spell row is in the table", spell2_id > 0)
	_check("a third Spell row is in the table", spell3_id > 0)
	_check("a real card stands nowhere on this board", nowhere_id > 0)

func _name(id: int) -> String:
	var row: Dictionary = CardDB.by_id(id)
	if row.is_empty(): return "?"
	return str((row.get("names", {}) as Dictionary).get("eng", "?"))

## Board: p0 zone 2 a Normal Monster, p0 zone 5 a face-up Spell, p0 zone 3 an Effect Monster, one Spell in
## p0's hand, one card in p0's grave.
func _build_board() -> void:
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		# The deal takes the top five, so p0's opening hand is exactly these: the Spell is in the hand by the
		# deal itself, and the same rows are in the deck for the scenario field to place.
		for id in [spell_id, spell_id, normal_id, effect_id, spell2_id]:
			main.append(id)
		while main.size() < 40:
			main.append(spell2_id if spell2_id > 0 else spell_id)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_normal(decks, 0, 1234)
	var warnings := duel.apply_scenario({
		"hands": [[], []],
		"field": [[{"zone": 2, "card": normal_id, "c": 0}, {"zone": 3, "card": effect_id, "c": 0},
			{"zone": 5, "card": spell_id, "c": 0}], []],
		"grave": [[spell2_id], []],
		"lp": [6800, 8000],
	})
	for w in warnings: print("SCENARIO WARNING %s" % w)
	var placed_at := -1
	for i in 400:
		duel.frame()
		if i > 10 and not duel.is_running() and duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and _board_ok():
			placed_at = i
			break
	var zones := []
	for z in 11: zones.append(CustomDuelOps.zone_id(duel, 0, z))
	var hand := []
	for h in duel.m.u8(DuelMem.pl(0) + 2): hand.append(duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + h * 4) & 0xfff))
	print("BOARD placed_at=%d zones=%s hand=%s grave_top=%d" % [placed_at, str(zones), str(hand), _grave_top(0)])
	_check("zone 2 holds the Normal Monster", int(zones[2]) == normal_id, str(zones[2]))
	_check("zone 3 holds the Effect Monster", int(zones[3]) == effect_id, str(zones[3]))
	_check("zone 5 holds the Spell", int(zones[5]) == spell_id, str(zones[5]))
	_check("the grave holds the second Spell", _grave_top(0) == spell2_id, str(_grave_top(0)))
	# The deal owns the hand, so the slot is written directly: the consumer only reads pile memory, and a shuffle
	# is the one thing a cell must not fight. Printed, so the arm cannot pass on a slot it did not set.
	duel.m.set_u16(DuelMem.pl(0) + DuelMem.P_HAND, duel.cards.index_of(spell_id) & 0xfff)
	print("HAND slot0=%d (spell %d)" % [duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND) & 0xfff), spell_id])
	_check("hand slot 0 holds the Spell", duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND) & 0xfff) == spell_id)

func _board_ok() -> bool:
	if CustomDuelOps.zone_id(duel, 0, 2) != normal_id: return false
	if CustomDuelOps.zone_id(duel, 0, 5) != spell_id: return false
	if _grave_top(0) != spell2_id: return false
	for h in duel.m.u8(DuelMem.pl(0) + 2):
		if duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + h * 4) & 0xfff) == spell_id: return true
	return false


func _grave_top(p: int) -> int:
	var n: int = duel.m.u8(DuelMem.pl(p) + DuelMem.P_GRAVE_N)
	if n <= 0: return 0
	return duel.cards.id_of(duel.m.u16(DuelMem.pl(p) + DuelMem.P_GRAVE) & 0xfff)

func _build_presentation() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	viewer = VIEWER.new(game, "replay")
	viewer._duel = duel
	vp.add_child(viewer)
	# conceal_hand: the way normal_duel builds it (normal_duel.gd:449). Without it every hand is 'visible' and the
	# D arm measures nothing about a hidden hand.
	viewer._setup_presentation(true)
	pres = viewer._visual
	pres.reset(duel)
	duel.events.clear()

## The two producer shapes, copied field for field from the lines named at the top of this file.
func _yugi_shape(card: int, loc: int, slot: int, who := 0) -> Dictionary:
	var index: int = duel.cards.index_of(card)
	return {"kind": "card_effect", "p": who, "card": card, "loc": loc, "c": slot,
		"cmd_a": index & 0xffff, "index": index & 0xffff}

func _joey_shape(card: int, loc: int, slot: int, who := 0) -> Dictionary:
	return {"kind": "card_effect", "p": who, "loc": loc, "c": slot, "card": card,
		"native_activation": true, "flags": 0}

## Enqueue one event through the real consumer and report what it left to draw.
func _post(label: String, ev: Dictionary) -> Dictionary:
	pres.pending.clear()
	pres.active = {}
	pres.overlays.clear()
	pres.enqueue(ev, duel)
	var kept: Array = []
	if not pres.active.is_empty(): kept.append(pres.active)
	for e in pres.pending: kept.append(e)
	var out := {"kept": kept.size(), "center": Vector2.ZERO, "frames": 0, "large": false, "mode": ""}
	if kept.size() > 0:
		var e: Dictionary = kept[0]
		out["mode"] = str(e.get("mode", ""))
		out["center"] = e.get("center", Vector2.ZERO)
		out["frames"] = int(e.get("frames", 0))
		out["large"] = bool(e.get("large_activation", false))
	print("POST %-26s kept=%d mode=%s centre=%s frames=%d large=%s" % [
		label, int(out["kept"]), str(out["mode"]), str(out["center"]), int(out["frames"]), str(out["large"])])
	return out

func _draws(label: String, ev: Dictionary) -> bool:
	var r := _post(label, ev)
	return int(r["kept"]) > 0

func _arms() -> void:
	print("-- A. the card stands nowhere: nothing may be drawn")
	_check("A1 yugi shape, nowhere, at a zone that holds another card",
		not _draws("A1 yugi nowhere@z2", _yugi_shape(nowhere_id, 0, 2)))
	_check("A2 yugi shape, nowhere, at an empty zone",
		not _draws("A2 yugi nowhere@z1", _yugi_shape(nowhere_id, 0, 1)))
	_check("A3 yugi shape, nowhere, at a hand slot",
		not _draws("A3 yugi nowhere@hand", _yugi_shape(nowhere_id, 11, 0)))
	_check("A4 joey native shape, nowhere, at a zone that holds another card",
		not _draws("A4 joey nowhere@z2", _joey_shape(nowhere_id, 0, 2)))
	_check("A5 joey native shape, nowhere, at a hand slot",
		not _draws("A5 joey nowhere@hand", _joey_shape(nowhere_id, 11, 0)))

	print("-- B. a Normal Monster on the field has nothing to activate")
	_check("B1 yugi shape, Normal Monster in its own zone",
		not _draws("B1 yugi normal@z2", _yugi_shape(normal_id, 0, 2)))
	_check("B2 joey native shape, Normal Monster in its own zone",
		not _draws("B2 joey normal@z2", _joey_shape(normal_id, 0, 2)))

	print("-- C. the legitimate cases must still draw")
	var c1 := _post("C1 yugi effect monster@z3", _yugi_shape(effect_id, 0, 3))
	_check("C1 an Effect Monster on the field still draws, at its zone",
		int(c1["kept"]) > 0 and int(c1["frames"]) > 0 and (c1["center"] as Vector2).distance_to(DuelGeometry.zone(0, 3, game)) <= 1)
	var c2 := _post("C2 yugi spell in the hand", _yugi_shape(spell_id, 11, 0))
	_check("C2 a Spell in the hand still draws, at the hand",
		int(c2["kept"]) > 0 and int(c2["frames"]) > 0 and (c2["center"] as Vector2).distance_to(DuelGeometry.hand(0, 0, duel.m.u8(DuelMem.pl(0) + 2))) <= 1)
	var c3 := _post("C3 yugi spell in the S/T zone", _yugi_shape(spell_id, 5, 0))
	_check("C3 a Spell face up in its S/T zone still draws, at its zone",
		int(c3["kept"]) > 0 and int(c3["frames"]) > 0 and (c3["center"] as Vector2).distance_to(DuelGeometry.zone(0, 5, game)) <= 1)
	var c4 := _post("C4 joey native, spell in the grave", _joey_shape(spell2_id, 14, 0))
	_check("C4 a native activation whose card is in the grave still draws", int(c4["kept"]) > 0)
	var c5 := _post("C5 yugi spell in the grave", _yugi_shape(spell2_id, 14, 0))
	_check("C5 a card_effect naming the grave still draws", int(c5["kept"]) > 0)
	# The two guards are separate on purpose: this one is killed by the category test, not the presence test.
	_check("C7 a Normal Monster in the grave still draws nothing",
		not _draws("C7 yugi normal in grave", _yugi_shape(normal2_id, 14, 0)))
	# The control main asked for: a card that IS in a zone draws at that zone, 33 frames.
	print("-- D. the rival's hand: hidden draws nothing, revealed draws")
	# A Spell in the rival's hand, written directly for the same reason the local slot was. The reveal flag is the
	# engine's own byte (0xa11950 + p * PLAYER_SIZE, bit 0 - what f5450e0 reads), not a presentation field.
	duel.m.set_u16(DuelMem.pl(1) + DuelMem.P_HAND, duel.cards.index_of(spell3_id) & 0xfff)
	if duel.m.u8(DuelMem.pl(1) + DuelMem.P_HAND_N) < 1: duel.m.set_u8(DuelMem.pl(1) + DuelMem.P_HAND_N, 1)
	var reveal_at: int = 0xa11950 + DuelMem.PLAYER_SIZE
	var reveal_flags: int = duel.m.u8(reveal_at)
	duel.m.set_u8(reveal_at, reveal_flags & ~1)
	print("DSTATE rival_slot0=%d rival_hand_n=%d hand_face_up(1)=%s flags=0x%x" % [
		duel.cards.id_of(duel.m.u16(DuelMem.pl(1) + DuelMem.P_HAND) & 0xfff),
		duel.m.u8(DuelMem.pl(1) + DuelMem.P_HAND_N), str(duel.hand_face_up(1)), reveal_flags])
	_check("D0 the rival's hand is hidden for this arm", not duel.hand_face_up(1))
	_check("D1 hidden rival hand, yugi shape: nothing drawn",
		not _draws("D1 yugi rival hand hidden", _yugi_shape(spell3_id, 11, 0, 1)))
	_check("D2 hidden rival hand, joey shape: nothing drawn",
		not _draws("D2 joey rival hand hidden", _joey_shape(spell3_id, 11, 0, 1)))
	# The mid-board shape: a card in the rival's hand named at a FIELD zone. This is the one that draws in the
	# middle of the screen on the shipped guard, and it is the shape he would report.
	_check("D2b hidden rival hand named at zone 2: nothing drawn",
		not _draws("D2b joey rival hand@z2 hidden", _joey_shape(spell3_id, 0, 2, 1)))
	duel.m.set_u8(reveal_at, reveal_flags | 1)
	_check("D3 the reveal makes the rival's hand visible", duel.hand_face_up(1))
	var d4 := _post("D4 yugi rival hand revealed", _yugi_shape(spell3_id, 11, 0, 1))
	_check("D4 revealed rival hand, yugi shape: draws", int(d4["kept"]) > 0)
	var d5 := _post("D5 joey rival hand revealed", _joey_shape(spell3_id, 11, 0, 1))
	_check("D5 revealed rival hand, joey shape: draws", int(d5["kept"]) > 0)
	var d6 := _post("D6 joey rival hand@z2 revealed", _joey_shape(spell3_id, 0, 2, 1))
	_check("D6 revealed rival hand named at zone 2: draws", int(d6["kept"]) > 0)
	print("-- E. the 2026-12-19 detach case: the zone is empty, the card is nowhere, the detach names it")
	# 0x78 takes the index off the zone and the object is left with no destination: the command still names the
	# zone the card activated from. That flash was a measured fix on 2026-12-19 and must keep drawing.
	pres.table.field[0][4] = {}
	pres.table.detached["0:4"] = spell_id
	var e1 := _post("E1 detached record at z4", _yugi_shape(spell_id, 0, 4))
	_check("E1 a detached activation still draws at its zone",
		int(e1["kept"]) > 0 and (e1["center"] as Vector2).distance_to(DuelGeometry.zone(0, 4, game)) <= 1)
	pres.table.detached.erase("0:4")
	# Control against an over-broad guard: this Spell is face up in p0 zone 5, so even with the zone it names
	# empty the card IS on this player's board and the flash is legitimate.
	_check("E2 a card that is face up in another zone still draws",
		_draws("E2 no detach, card in z5", _yugi_shape(spell_id, 0, 4)))
	print("-- F. the detail panel (the last-shown card, it never clears by itself)")
	viewer._preview_card_id = -1
	viewer._detail_event({"kind": "detail", "card": nowhere_id})
	_check("F1 a row that stands nowhere does not enter the panel", viewer._preview_card_id == -1)
	viewer._detail_event({"kind": "detail", "card": effect_id})
	_check("F2 a card of the duel does enter the panel", viewer._preview_card_id == effect_id)
	# The control main asked for, measured: a card that IS in a zone draws AT that zone, and the 33 frames he
	# named are the large (middle-of-screen) timing - a located activation is 17.
	_check("C6 a located activation is 17 frames, and 33 is the large flash",
		int(c1["frames"]) == 17 and BE.timings({"mode": "card_effect", "large_activation": true}) == 33,
		"%d/%d" % [int(c1["frames"]), BE.timings({"mode": "card_effect", "large_activation": true})])
