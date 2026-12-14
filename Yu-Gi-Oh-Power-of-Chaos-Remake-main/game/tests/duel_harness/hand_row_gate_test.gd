extends "res://tests/duel_harness/duel_harness.gd"
## Does a hand-count change reach the hand row while the hand repair's gate is shut?
##
## The repair is `duel_presentation.gd:1652`, gated on `active`/`pending` empty and the duel not busy -
## NOT on `uncollected_events` (that gate belongs to the field resync at :2109, a different door).
## Two ways a held card can go missing from the row, kept apart:
##   A  light redraw: `replay_viewer.gd:1179` returns before `_hand_sprites.clear()` (:1186) and before the
##      sprite creation (:1271/:1282); `_sync_hand_layout` builds no sprites. A card the table gains while
##      only light redraws run is never drawn.
##   B  the draw bound: `replay_viewer.gd:1259` draws `mini(layout_n, table.hand[p].size())`, so a full
##      redraw that lands while the table is behind memory draws fewer cards than memory holds.
##   C  the gate itself: with an event playing, the repair must not run; once it clears, it must.
## Run: xvfb-run -a godot --path game res://tests/duel_harness/hand_row_gate_test.tscn -- --data=/tmp/data_full/data
var failed := 0

## A COMPLETE move event. `{"mode":"move","frames":30,"p":0}` is not one: duel_presentation.gd:2806-2809 reads
## from_pos, to_pos, from_size and to_size, and a dict without them throws on the frame the cell is measuring -
## so the frame that would have rebuilt the row aborted and the cell was reading the renderer, not the row.
func _move_event() -> Dictionary:
	var g := str(_arg("game", "kaiba"))
	return {"mode": "move", "frames": 30, "p": 0, "card": 2521, "a": 0,
		"from_pos": DuelGeometry.hand(0, 0, 7), "to_pos": DuelGeometry.zone(0, 0, g),
		"from_size": Vector2(110, 160), "to_size": Vector2(110, 160)}

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _row_cards(viewer) -> int:
	return viewer._hand_sprites.size()

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	var viewer = preload("res://scenes/duel/replay_viewer.gd").new("yugi", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null:
		viewer._setup_presentation()
	var pres = viewer._visual
	var t: DuelCardTable = pres.table
	viewer._redraw()
	var built: int = _row_cards(viewer)
	print("  ROW full redraw: sprites=%d table_hand=%d memory_hand=%d" % [built, t.hand[0].size(), DuelCardTable.memory_hand(duel, 0).size()])
	_check("A0 a full redraw builds the row (%d sprites)" % built, built > 0)

	# --- A: a card the table gains, with only a LIGHT redraw, is never drawn ---------------
	var before: int = _row_cards(viewer)
	var fresh_obj: Dictionary = t.hand[0][0].duplicate(true)
	fresh_obj["card"] = 2555
	t.hand[0].append(fresh_obj)
	var rev_before: int = t.revision
	viewer._redraw(true)
	var after_light: int = _row_cards(viewer)
	print("  A light redraw: sprites %d -> %d (table hand %d, revision %d -> %d)" % [before, after_light, t.hand[0].size(), rev_before, t.revision])
	_check("A1 a light redraw does not draw the card the table gained", after_light == before)
	viewer._redraw()
	# A2 is a DIAGNOSTIC, not a check: the light-redraw early return (:1179) is a SEPARATE defect and this
	# change does not touch it. With the table one card ahead of memory the row correctly keeps drawing
	# memory's count, so this line is here to show the light path was skipped, not to assert a count.
	print("  A2 light path: full redraw after the gain -> sprites %d (memory %d, table %d)" % [_row_cards(viewer), DuelCardTable.memory_hand(duel, 0).size(), t.hand[0].size()])

	# --- C: the repair gate. Table behind memory, an event playing: no repair. --------------
	var mem_n: int = DuelCardTable.memory_hand(duel, 0).size()
	t.hand[0] = t.hand[0].slice(0, maxi(1, mem_n - 2))
	var short_n: int = t.hand[0].size()
	pres.active = _move_event()
	pres.advance(1.0 / 30.0)
	var held: int = t.hand[0].size()
	print("  C gate shut: table %d, memory %d, after advance %d" % [short_n, mem_n, held])
	_check("C1 with an event playing the table's hand stays behind memory (%d)" % held, held == short_n)
	pres.active.clear()
	var ticks := 0
	while ticks < 5 and t.hand[0].size() != mem_n:
		pres.advance(1.0 / 30.0)
		ticks += 1
	print("  C gate open: table %d, memory %d after %d advances" % [t.hand[0].size(), mem_n, ticks])
	_check("C2 once the gate clears the table's hand is rebuilt from memory", t.hand[0].size() == mem_n)

	# --- B: with the table rebuilt, the row still needs a full redraw to show it -----------
	var row_now: int = _row_cards(viewer)
	viewer._redraw(true)
	print("  B light redraw after the repair: sprites %d -> %d, table hand %d" % [row_now, _row_cards(viewer), t.hand[0].size()])
	_check("B1 the repair alone does not draw the restored cards", _row_cards(viewer) == row_now)
	viewer._redraw()
	print("  B full redraw: sprites %d, table hand %d" % [_row_cards(viewer), t.hand[0].size()])
	_check("B2 a full redraw after the repair draws memory's count", _row_cards(viewer) >= t.hand[0].size())

	# --- D: the draw bound, measured. Table behind memory, _hand_counts at MEMORY's count (what the
	# layout uses, :786), full redraw: does the row draw memory's cards or the table's?
	var mem_n2: int = DuelCardTable.memory_hand(duel, 0).size()
	t.hand[0] = t.hand[0].slice(0, maxi(1, mem_n2 - 2))
	viewer._hand_counts[0] = mem_n2
	viewer._hand_cards[0] = []
	viewer._hand_objects[0] = []
	viewer._redraw()
	var p0_sprites := 0
	for entry: Array in viewer._hand_sprites:
		if int(entry[0]) / 256 == 0: p0_sprites += 1
	print("  D bound: table %d, memory %d, layout %d -> row drew %d for player 0" % [t.hand[0].size(), mem_n2, int(viewer._hand_counts[0]), p0_sprites])
	_check("D1 the row draws MEMORY's count while the table is behind (%d vs %d)" % [p0_sprites, mem_n2], p0_sprites == mem_n2)

	# --- E: counts disagree with a MIDDLE removal, not a trailing one. The table holds memory's cards
	# 0, 2, 3 (card 1 gone, the rest not yet adopted) - indices have shifted, so a row that mixed
	# table and memory by index would draw the wrong card or the same card twice. One source per row:
	# the whole row must come from memory, so the row's count is memory's.
	var mem_full: Array = DuelCardTable.memory_hand(duel, 0)
	var mid_removed: Array = []
	if mem_full.size() >= 4:
		mid_removed = [mem_full[0], mem_full[2], mem_full[3]]
	else:
		mid_removed = mem_full.duplicate(true)
	t.hand[0] = mid_removed.duplicate(true)
	viewer._hand_counts[0] = mem_full.size()
	viewer._hand_cards[0] = []
	viewer._hand_objects[0] = []
	viewer._redraw()
	var p0_e := 0
	for entry2: Array in viewer._hand_sprites:
		if int(entry2[0]) / 256 == 0: p0_e += 1
	print("  E shift: table %d (middle removed), memory %d -> row drew %d" % [t.hand[0].size(), mem_full.size(), p0_e])
	_check("E1 the row draws memory's count, not the shifted table's (%d vs %d)" % [p0_e, mem_full.size()], p0_e == mem_full.size())

	# --- F: a COUNT change. Memory gains a card the way a draw does - the slot and the count - with no
	# table revision change, and the caller is asked to advance once. A light redraw cannot create a
	# sprite (:1179 returns before :1271/:1282), so the count change must force a FULL one.
	var pl0 := DuelMem.pl(0)
	var n_before: int = int(duel.m.u8(pl0 + DuelMem.P_HAND_N))
	var deck_index: int = int(duel.m.u16(pl0 + DuelMem.P_DECK)) & 0xfff
	t.hand[0] = DuelCardTable.memory_hand(duel, 0).duplicate(true)
	viewer._hand_cards[0] = []
	viewer._hand_objects[0] = []
	viewer._redraw()
	var f_before := 0
	for entry3: Array in viewer._hand_sprites:
		if int(entry3[0]) / 256 == 0: f_before += 1
	duel.m.set_u16(pl0 + DuelMem.P_HAND + n_before * 4, deck_index)
	if duel.m.has_method("set_u8"):
		duel.m.set_u8(pl0 + DuelMem.P_HAND_N, n_before + 1)
	else:
		duel.m.set_u16(pl0 + DuelMem.P_HAND_N, n_before + 1)
	var mem_after: int = DuelCardTable.memory_hand(duel, 0).size()
	var rev_f: int = t.revision
	# The gate is SHUT for this advance: with nothing playing, the repair in advance() rebuilds the table
	# and bumps the revision, which forces a full redraw on its own and would hide the defect. The case
	# that matters is the one he reports - a count change while an event is playing.
	pres.active = _move_event()
	# The viewer caches the revision it last drew; the setup above drew directly, so the cache must be
	# brought up to date or the advance sees a "table changed" that already happened and takes a full
	# redraw for the wrong reason.
	viewer._table_revision = t.revision
	viewer._advance_visual(1.0 / 30.0)
	pres.active.clear()
	var f_after := 0
	for entry4: Array in viewer._hand_sprites:
		if int(entry4[0]) / 256 == 0: f_after += 1
	print("  F count change: memory %d -> %d, row %d -> %d (table revision %d -> %d)" % [n_before, mem_after, f_before, f_after, rev_f, t.revision])
	_check("F1 a COUNT change is drawn after one advance (row %d, memory %d)" % [f_after, mem_after], mem_after > n_before and f_after == mem_after)

	# --- COST: 300 advances with NO hand change, timed. This is the common case, and it is where a
	# change to the caller's redraw decision could hurt if it started asking for full redraws.
	var t0 := Time.get_ticks_usec()
	for _i in 300:
		viewer._advance_visual(1.0 / 30.0)
	var usec: int = Time.get_ticks_usec() - t0
	print("  COST 300 advances, no hand change: %d usec (%.1f us/advance)" % [usec, float(usec) / 300.0])

	print("== HAND ROW GATE %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
