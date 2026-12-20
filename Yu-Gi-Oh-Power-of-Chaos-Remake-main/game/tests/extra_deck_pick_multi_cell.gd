extends Node
## Cell: THE MULTI-ROW EXTRA DECK PICK ON JOEY - the case the one-row contract never measured.
##
## WHY THIS CELL EXISTS. The Joey pick contract (6de19b24) was proven with ONE row: Guardian Slime out, 2554 alone
## in the Extra Deck. The window's rows are PILE SLOTS (_extra_pick_slots), not card positions, and with one row the
## two readings name the same card, so a row/slot mismatch would summon the wrong card and the one-row cell cannot
## see it. This cell is the Joey twin of the Core fixture's arm 3E (tests/duel_harness/zz_2554_pile_menu.json): the
## SAME board, the same six-card pile, the same pick of row 3, asserted on the Joey engine.
##
## THE BOARDS ARE BUILT SO A ROW IS NOT A PILE SLOT. Every pick arm puts an INFEASIBLE decoy at the bottom of the
## pile, so the feasible slots are 1..N while the window's rows are 0..N-1. Picking the LAST row must summon the
## card in the LAST feasible slot; a window that indexes its rows as pile positions summons the card one slot
## earlier instead, so the two readings name different cards and the arm cannot pass by accident.
##
## ARMS
##   M1 FOUR_ROWS   X-Head Cannon / Y-Dragon Head / Z-Metal Tank out, six-card pile with an infeasible card at each
##                  end: the tap ASKS with FOUR rows, the rows name the four feasible cards, nothing is summoned yet.
##   M2 PICK_ROW_3  row 3 summons 2691 (pile slot 4) and NOT 2689 (slot 3, what a pile-position row would name).
##   M3 CANCEL      a cancel with four rows open summons nothing and leaves the Extra Deck where it was.
##   M4 ROWS_FILTER the window's row count is the feasible count (4), not the pile count (6).
##   H1 ARMITYLE    the Armityle pair (2513, 2514) on their real material board (Uria + Hamon + Raviel out), with an
##                  infeasible decoy at the bottom: two rows, row 1 summons 2514 and not 2513.
##   M5 HOVER       the tap with the cursor on a FEASIBLE row (slot 2) still ASKS: four rows, nothing summoned,
##                  and picking row 0 summons 2687, NOT the hovered 2689. Core's resolver takes the hovered slot
##                  before it ever asks (duel_port_f.gd _m_extra_resolve), which is the divergence his 00:02 rule
##                  forbids; on Joey the hover must not choose.
##   H2 NEOS        Magma Neos 3211, Grand Neos 3224 and Flare Neos 3226 on their real material board (Neos + Flare
##                  Scarab + Grand Mole out), with an infeasible decoy at the bottom: three rows, row 2 summons 3226.
##
## WHAT A ROW IS, AND WHERE THE ROW/SLOT RISK ACTUALLY LIVES. The rows are PILE SLOTS only on the ANSWER side:
## list_close(value) maps the row through _extra_pick_slots to a pile slot and summons that slot
## (joey_presentation_adapter.gd:1423-1443). The DISPLAY side, f4073f0(i), answers a CARD INDEX
## (CustomDuelOps.pile_idx), not a slot and not a card id - the same currency the window and the engine's own
## selector buffer speak. So the row/slot mismatch risk lives in exactly two places, and the mutants named in the
## commit cover them one at a time: the summon half and the display half fail separately. A comment elsewhere that
## says "the rows are slots" is describing the answer side only; do not read it as the whole contract. Every row
## assertion below resolves the card index through raw_id and compares it to a hard-coded card id, so a row that
## names the wrong card cannot pass.
##
## WHY THIS IS A CONTRACT TEST AND NOT A SYNTHETIC CALL. The real window's press path is duel_list_window.gd:479-495
## (_pick sets answer = row + i, a ROW index) and :616-621 (_close -> duel.list_close(value)); the cell calls
## list_close with exactly the number the UI sends, so what is measured here is the number a player's tap produces.
##
## RUN
##   <godot> --headless --path game res://tests/extra_deck_pick_multi_cell.tscn -- --data=<repo root>

const SLIME := 2554
const XY := 2687
const XYZ := 2688
const XZ := 2689
const YZ := 2691
const X_HEAD := 2686
const Y_DRAGON := 2690
const Z_TANK := 2692
const MAGMA_NEOS := 3211
const ARMITYLE := 2513
const ARMITYLE_FURY := 2514
const URIA := 2677
const HAMON := 2589
const RAVIEL := 2624
const NEOS := 2561
const FLARE_SCARAB := 3245
const GRAND_MOLE := 3244
const GRAND_NEOS := 3224
const FLARE_NEOS := 3226
const PRESS_JOEY := 0x201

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

func _pile(duel, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)))
	return out

func _on_field(duel, p: int, cid: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == cid:
			return true
	return false

## The card a window row NAMES: the adapter answers a card index, and raw_id turns it into the card the window draws.
func _row_card(duel, i: int) -> int:
	var idx: int = int(duel.f4073f0(i))
	return 0 if idx == 0 else int(CustomDuelOps.raw_id(duel.engine, idx))

func _rows(duel) -> Array:
	var out: Array = []
	if duel.list_open.is_empty():
		return out
	for i in int(duel.f4073e0()): out.append(_row_card(duel, i))
	return out

func _board(materials: Array, pile: Array) -> Array:
	var duel = Duel.create(_arg("data"), "joey")
	var engine = duel.engine
	var main := PackedInt32Array()
	for i in 40: main.append(2521)
	var decks: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array(pile)},
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(1200)
	for cid in materials:
		CustomDuelOps.special_summon_by_id(engine, 1, int(cid), -1, -1, true, false, 0)
	duel.run_until_idle(800)
	engine.m.set_u8(JoeyMem.TURN, (engine.m.u8(JoeyMem.TURN) & ~0xf) | (2 << 1) | 1)
	duel.synchronize_view()
	return [duel, engine]

func _tap(duel, hover_i := 0) -> void:
	var hover := {"p": 0, "loc": 12, "i": hover_i}
	duel.set_frame_input(0, 0, hover, -1)
	for i in 4: duel.frame()
	duel.set_frame_input(PRESS_JOEY, 0, hover, -1)
	duel.frame()
	duel.set_frame_input(0, 0, hover, -1)
	for i in 25: duel.frame()

func _pick(duel, row: int) -> void:
	duel.list_close(row)
	for i in 10: duel.frame()
	duel.list_gone()
	for i in 25: duel.frame()

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if _arg("data") == "":
		print("!! NO DATA"); get_tree().quit(2); return

	# ---- M1 + M2 + M4: FOUR FEASIBLE AT ONCE, pick row 3. The Core 3E board: 2554 (bottom) and 3211 (top) are
	# infeasible, so the feasible slots are 1,2,3,4 and the rows are 0,1,2,3.
	var a := _board([X_HEAD, Y_DRAGON, Z_TANK], [SLIME, XY, XYZ, XZ, YZ, MAGMA_NEOS])
	var duel = a[0]
	print("M1 board: field=%s extra=%s offer=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(duel.extra_offer_slots(0))])
	_tap(duel)
	var opened: bool = not duel.list_open.is_empty()
	var rows: int = int(duel.f4073e0()) if opened else -1
	var row_cards := _rows(duel)
	print("M1 after the tap: window=%s rows=%d row_cards=%s slots=%s field=%s extra=%s" % [
		str(opened), rows, str(row_cards), str(duel._extra_pick_slots), str(_field(duel, 0)),
		str(_pile(duel, 0, 12))])
	_check("M1 the tap ASKS on a multi-row pile: a pick window is open", opened, "list_open empty")
	_check("M1 the window shows FOUR rows for four feasible cards", rows == 4, "rows=%d" % rows)
	_check("M1 the rows name the four feasible cards in pile order, skipping the infeasible ends",
		row_cards == [XY, XYZ, XZ, YZ], "row_cards=%s" % str(row_cards))
	_check("M1 row 0 names 2687 and NOT the infeasible 2554 in slot 0", row_cards.size() > 0
		and row_cards[0] == XY, "row_cards=%s" % str(row_cards))
	_check("M1 nothing is summoned before the pick", not _on_field(duel, 0, YZ),
		"field=%s" % str(_field(duel, 0)))
	_check("M4 the row count is the feasible count, not the pile count (6 in the pile)",
		rows == 4 and _pile(duel, 0, 12).size() == 6, "rows=%d pile=%s" % [rows, str(_pile(duel, 0, 12))])
	_pick(duel, 3)
	print("M2 after the pick: field=%s extra=%s grave=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(_pile(duel, 0, 14))])
	_check("M2 row 3 summons 2691 (pile slot 4)", _on_field(duel, 0, YZ),
		"field=%s" % str(_field(duel, 0)))
	_check("M2 row 3 does NOT summon 2689 (what a pile-position reading of row 3 would name)",
		not _on_field(duel, 0, XZ), "field=%s" % str(_field(duel, 0)))
	_check("M2 the window closed after the pick", duel.list_open.is_empty(), "list=%s" % str(duel.list_open))

	# ---- M3: CANCEL with four rows open.
	a = _board([X_HEAD, Y_DRAGON, Z_TANK], [SLIME, XY, XYZ, XZ, YZ, MAGMA_NEOS])
	duel = a[0]
	var before := _pile(duel, 0, 12)
	_tap(duel)
	var cancel_opened: bool = not duel.list_open.is_empty() and int(duel.f4073e0()) == 4
	if cancel_opened:
		(duel.list_open["custom_pick"] as Dictionary)["no_click"] = true
		_pick(duel, 0)
	print("M3 after the cancel: field=%s extra=%s grave=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(_pile(duel, 0, 14))])
	_check("M3 the cancel arm opened a four-row window to cancel in", cancel_opened,
		"list=%s" % str(duel.list_open))
	_check("M3 a cancel with four rows open summons nothing and leaves the pile where it was",
		not _on_field(duel, 0, YZ) and not _on_field(duel, 0, XZ) and _pile(duel, 0, 12) == before,
		"field=%s extra=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12))])

	# ---- M5: THE HOVER MUST NOT CHOOSE. Cursor on slot 2 (2688, a feasible card), tap: still a question, and the
	# row the player picks decides - not the card under the cursor.
	a = _board([X_HEAD, Y_DRAGON, Z_TANK], [SLIME, XY, XYZ, XZ, YZ, MAGMA_NEOS])
	duel = a[0]
	_tap(duel, 2)
	var m5_rows := _rows(duel)
	print("M5 after the tap with the cursor on slot 2: rows=%d row_cards=%s slots=%s field=%s" % [
		m5_rows.size(), str(m5_rows), str(duel._extra_pick_slots), str(_field(duel, 0))])
	_check("M5 the tap with the cursor on a feasible row still ASKS (four rows, nothing summoned)",
		m5_rows == [XY, XYZ, XZ, YZ] and not _on_field(duel, 0, XYZ),
		"row_cards=%s field=%s" % [str(m5_rows), str(_field(duel, 0))])
	_pick(duel, 0)
	print("M5 after picking row 0: field=%s extra=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12))])
	_check("M5 row 0 summons 2687, NOT the hovered 2688", _on_field(duel, 0, XY)
		and not _on_field(duel, 0, XYZ), "field=%s" % str(_field(duel, 0)))

	# ---- H1: ARMITYLE, the pair on its real material board. 3211 at the bottom cannot be summoned here (no Neos),
	# so the feasible slots are 1 and 2 and the rows are 0 and 1.
	a = _board([URIA, HAMON, RAVIEL], [MAGMA_NEOS, ARMITYLE, ARMITYLE_FURY])
	duel = a[0]
	print("H1 board: field=%s extra=%s offer=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(duel.extra_offer_slots(0))])
	_tap(duel)
	var h1_rows := _rows(duel)
	print("H1 after the tap: rows=%d row_cards=%s slots=%s" % [h1_rows.size(), str(h1_rows),
		str(duel._extra_pick_slots)])
	_check("H1 Armityle and Phantom of Fury are both offered on their real material board",
		h1_rows == [ARMITYLE, ARMITYLE_FURY], "row_cards=%s" % str(h1_rows))
	_pick(duel, 1)
	print("H1 after the pick: field=%s extra=%s grave=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(_pile(duel, 0, 14))])
	_check("H1 row 1 summons 2514 (pile slot 2)", _on_field(duel, 0, ARMITYLE_FURY),
		"field=%s" % str(_field(duel, 0)))
	_check("H1 row 1 does NOT summon 2513 (what a pile-position reading of row 1 would name)",
		not _on_field(duel, 0, ARMITYLE), "field=%s" % str(_field(duel, 0)))

	# ---- H2: NEOS CONTACT FUSIONS on their real material board. 2513 at the bottom cannot be summoned here (no
	# sacred beasts), so the feasible slots are 1,2,3 and the rows are 0,1,2.
	a = _board([NEOS, FLARE_SCARAB, GRAND_MOLE], [ARMITYLE, MAGMA_NEOS, GRAND_NEOS, FLARE_NEOS])
	duel = a[0]
	print("H2 board: field=%s extra=%s offer=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(duel.extra_offer_slots(0))])
	_tap(duel)
	var h2_rows := _rows(duel)
	print("H2 after the tap: rows=%d row_cards=%s slots=%s" % [h2_rows.size(), str(h2_rows),
		str(duel._extra_pick_slots)])
	_check("H2 Magma Neos, Grand Neos and Flare Neos are all offered on their real material board",
		h2_rows == [MAGMA_NEOS, GRAND_NEOS, FLARE_NEOS], "row_cards=%s" % str(h2_rows))
	_pick(duel, 2)
	print("H2 after the pick: field=%s extra=%s grave=%s" % [str(_field(duel, 0)), str(_pile(duel, 0, 12)),
		str(_pile(duel, 0, 14))])
	_check("H2 row 2 summons 3226 (pile slot 3)", _on_field(duel, 0, FLARE_NEOS),
		"field=%s" % str(_field(duel, 0)))
	_check("H2 row 2 does NOT summon 3224 (what a pile-position reading of row 2 would name)",
		not _on_field(duel, 0, GRAND_NEOS), "field=%s" % str(_field(duel, 0)))

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
