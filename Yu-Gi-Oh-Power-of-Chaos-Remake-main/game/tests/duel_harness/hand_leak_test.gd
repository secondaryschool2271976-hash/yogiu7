extends "res://tests/duel_harness/duel_harness.gd"
## THE LEAK QUESTION. `_sync_hand_layout` no longer frees sprites when a count goes down; the only thing
## that releases them is the full redraw (`_redraw` without `light`: `for c in _board.get_children(): c.free()`).
## This drives 40 draw/discard cycles on one board and prints the board's child count, the hand sprite count,
## the Sprite2D count under the board and the process node count every 5 cycles, then proves the full redraw
## frees the sprites it replaces and that a light redraw does not grow the list.
## Run: xvfb-run -a godot --path game res://tests/duel_harness/hand_leak_test.tscn -- --data=/tmp/data_full/data --game=joey

func _sprites_under(n: Node, acc: int) -> int:
	var c := acc
	for ch in n.get_children():
		if ch is Sprite2D: c += 1
		c = _sprites_under(ch, c)
	return c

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
	var pl := DuelMem.pl(0)
	var hand_n0: int = int(duel.m.u8(pl + DuelMem.P_HAND_N))
	var deck_i: int = int(duel.m.u16(pl + DuelMem.P_DECK)) & 0xfff
	print("  LEAK start hand=%d board_children=%d hand_sprites=%d sprites_under_board=%d nodes=%d" % [hand_n0,
		viewer._board.get_child_count(), viewer._hand_sprites.size(), _sprites_under(viewer._board, 0),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	for cycle in 40:
		# draw two: memory first, the table behind for three frames (the shape that used to free sprites)
		var n: int = int(duel.m.u8(pl + DuelMem.P_HAND_N))
		for k in 2:
			duel.m.set_u16(pl + DuelMem.P_HAND + (n + k) * 4, (deck_i + k) % 900)
		duel.m.set_u8(pl + DuelMem.P_HAND_N, n + 2)
		viewer._table_revision = t.revision
		# Three frames with the table short: each redraw runs _sync_hand_layout with the table behind memory,
		# which is the shape the removed loop fired on.
		for i in 3:
			viewer._redraw()
		# the table catches up
		t.hand[0] = DuelCardTable.memory_hand(duel, 0).duplicate(true)
		t.revision += 1
		viewer._redraw()
		# then both are discarded: memory drops first and the table collapses a frame later
		duel.m.set_u8(pl + DuelMem.P_HAND_N, n)
		viewer._table_revision = t.revision
		t.hand[0] = t.hand[0].slice(0, n)
		t.revision += 1
		viewer._redraw()
		if (cycle + 1) % 5 == 0:
			print("  LEAK cycle=%2d hand=%d board_children=%d hand_sprites=%d sprites_under_board=%d nodes=%d" % [cycle + 1,
				int(duel.m.u8(pl + DuelMem.P_HAND_N)), viewer._board.get_child_count(), viewer._hand_sprites.size(),
				_sprites_under(viewer._board, 0), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	# GROWTH: the hand grows to 12 and comes back to 6. The row is allowed to grow with the hand; what it
	# must not do is keep anything once the cards are gone.
	var grow_n: int = int(duel.m.u8(pl + DuelMem.P_HAND_N))
	for k in 6:
		duel.m.set_u16(pl + DuelMem.P_HAND + (grow_n + k) * 4, (deck_i + 3 + k) % 900)
	duel.m.set_u8(pl + DuelMem.P_HAND_N, grow_n + 6)
	t.hand[0] = DuelCardTable.memory_hand(duel, 0).duplicate(true)
	t.revision += 1
	viewer._redraw()
	print("  LEAK grown hand=%d board_children=%d hand_sprites=%d sprites_under_board=%d nodes=%d" % [
		int(duel.m.u8(pl + DuelMem.P_HAND_N)), viewer._board.get_child_count(), viewer._hand_sprites.size(),
		_sprites_under(viewer._board, 0), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	duel.m.set_u8(pl + DuelMem.P_HAND_N, grow_n)
	t.hand[0] = t.hand[0].slice(0, grow_n)
	t.revision += 1
	viewer._redraw()
	print("  LEAK back hand=%d board_children=%d hand_sprites=%d sprites_under_board=%d nodes=%d" % [
		int(duel.m.u8(pl + DuelMem.P_HAND_N)), viewer._board.get_child_count(), viewer._hand_sprites.size(),
		_sprites_under(viewer._board, 0), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	# PROOF: the full redraw frees the sprites it replaces.
	var old: Array = []
	for entry: Array in viewer._hand_sprites: old.append(entry[1])
	viewer._redraw()
	await get_tree().process_frame
	var alive := 0
	for s in old:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion(): alive += 1
	print("  FREE full redraw replaced %d hand sprites, %d still alive one frame later" % [old.size(), alive])
	var before_light: int = viewer._hand_sprites.size()
	viewer._redraw(true)
	print("  LIGHT redraw: hand_sprites %d -> %d (must not grow)" % [before_light, viewer._hand_sprites.size()])
	print("== HAND LEAK done mode=%s" % mode)
	get_tree().quit(0)
