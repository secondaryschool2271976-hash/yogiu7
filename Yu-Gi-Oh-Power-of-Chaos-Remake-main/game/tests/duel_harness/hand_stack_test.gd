extends "res://tests/duel_harness/duel_harness.gd"
## The three 1.10.1 reports on one board: the row's spacing and its sprite count, against the two counts
## that drive it - the TABLE's hand and MEMORY's hand - in Kaiba and in Joey.
## `_sync_hand_layout` now lays the row out from `table.hand[p].size()` (:773); during a flight or an effect
## draw the table is behind memory, so a short table gives a short count, `DuelGeometry.hand(p, i, 1)` puts
## every card at the same x (the stacked backs he photographed), and the re-key block frees sprites past the
## count (the cards that disappear).
## Run: xvfb-run -a godot --path game res://tests/duel_harness/hand_stack_test.tscn -- --data=/tmp/data_full/data --game=joey

func _row(viewer, t: DuelCardTable, duel: Duel, label: String) -> void:
	var xs: Array = []
	var drawn := 0
	for entry: Array in viewer._hand_sprites:
		if int(entry[0]) / 256 == 0:
			drawn += 1
			xs.append(int((entry[1] as Sprite2D).position.x))
	xs.sort()
	var gaps: Array = []
	for i in range(1, xs.size()):
		gaps.append(int(xs[i]) - int(xs[i - 1]))
	print("  ROW %-26s table=%d memory=%d hand_counts=%d sprites=%d xs=%s gaps=%s" % [label,
		t.hand[0].size(), DuelCardTable.memory_hand(duel, 0).size(), int(viewer._hand_counts[0]), drawn, str(xs), str(gaps)])

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var mode := str(_arg("game", "kaiba"))
	var duel: Duel = Duel.create(data, mode)
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	var viewer = preload("res://scenes/duel/replay_viewer.gd").new(mode, "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null:
		viewer._setup_presentation()
	var pres = viewer._visual
	var t: DuelCardTable = pres.table
	viewer._redraw()
	_row(viewer, t, duel, "start")
	# (1) A NORMAL STATE: the table and memory agree.
	t.hand[0] = DuelCardTable.memory_hand(duel, 0).duplicate(true)
	t.revision += 1
	viewer._redraw()
	_row(viewer, t, duel, "table == memory")
	# (2) AN EFFECT DRAW with the table behind: memory gains two cards, the table keeps what it had.
	var pl := DuelMem.pl(0)
	var n0: int = int(duel.m.u8(pl + DuelMem.P_HAND_N))
	var deck_i: int = int(duel.m.u16(pl + DuelMem.P_DECK)) & 0xfff
	for k in 2:
		duel.m.set_u16(pl + DuelMem.P_HAND + (n0 + k) * 4, deck_i)
	duel.m.set_u8(pl + DuelMem.P_HAND_N, n0 + 2)
	viewer._table_revision = t.revision
	pres.active = {"mode": "move", "frames": 60, "p": 0}
	for i in 6:
		viewer._advance_visual(1.0 / 30.0)
	_row(viewer, t, duel, "effect draw, table behind")
	pres.active.clear()
	for i in 6:
		viewer._advance_visual(1.0 / 30.0)
	_row(viewer, t, duel, "effect draw, gate open")
	# (3) THE TABLE COLLAPSES to one card while memory holds the hand - the shape that stacks the row.
	t.hand[0] = t.hand[0].slice(0, 1)
	t.revision += 1
	viewer._redraw()
	_row(viewer, t, duel, "table collapsed to 1")
	# (4) THE TABLE CATCHES UP: the row must re-space to the full hand.
	t.hand[0] = DuelCardTable.memory_hand(duel, 0).duplicate(true)
	t.revision += 1
	viewer._redraw()
	for i in 20:
		viewer._advance_visual(1.0 / 30.0)
	_row(viewer, t, duel, "table caught up + glide")
	print("== HAND STACK done mode=%s" % mode)
	get_tree().quit(0)
