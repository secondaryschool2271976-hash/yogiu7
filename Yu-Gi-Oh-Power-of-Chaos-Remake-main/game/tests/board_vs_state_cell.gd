extends Node
## Cell: the board draw against the state, zone by zone, frame by frame.
##
## WHY: the four ghost-card rows (todo-01M9EK5V2FKPF5A803QFQMTMEJ) and his "a card disappears from
## the field but its image stays" were all caught by eye on a screenshot. Nothing in the rig answers
## "is the sprite in this zone the card the table says, and the card memory says" for every zone on
## every frame, so no fix for that class can be proven. This cell is that reader.
##
## WHAT IT READS
##   sprite  the board's own record of what it drew: _hit_cards entries {rect, p, loc, i, id},
##           appended by replay_viewer._register_card for every card the redraw places.
##   table   the presentation's projection: duel_presentation.table.field[p][z].card.
##   memory  the engine: DuelCardTable.memory_zone(duel, p, z).card.
## The board draw itself is untouched: this reads the meta the draw already records.
##
## WHAT IT ASSERTS
##   PLACE   a card written into memory appears on the board with the same id, table and memory agree.
##   REMOVE  when memory loses the card, the board follows: the stale window (frames where the board
##           still draws a card memory no longer holds) is counted and printed, and it must close.
##   CLEAN   over the whole run, no frame is left where the board and the table disagree at rest.
##
## LIMIT, stated because it decides what the number means: this drives the presentation directly
## (_advance_visual per frame) on a board placed through memory, not through a summon's command
## sequence. It measures the board-vs-state contract, not the summon path; the summon path needs a
## fixture to drive, and that is the next arm.
##
## RUN
##   xvfb-run -a <godot> --headless --path game res://tests/board_vs_state_cell.tscn -- --data=<data root>

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const FRAME := 1.0 / 60.0
const WATCH_FRAMES := 240
const CARD_ID := 2555
const OTHER_ID := 2620
const HAND_IDS := [2555, 2620, 3251]
const INSERT_ID := 2556

var _fails := 0
var _viewer: Node2D
var _duel: Duel
var _vp: SubViewport


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _data_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			return arg.trim_prefix("--data=")
	return ""


## What the board drew in zone z of player p, or -1 when it drew nothing there.
func _board_id(p: int, z: int) -> int:
	for card in _viewer._hit_cards:
		if int(card["p"]) == p and int(card["loc"]) == z and int(card["i"]) == 0:
			return int(card["id"])
	return -1


func _table_id(p: int, z: int) -> int:
	var obj: Dictionary = _viewer._visual.table.field[p][z]
	return int(obj.get("card", -1)) if not obj.is_empty() else -1


func _mem_id(p: int, z: int) -> int:
	var obj := DuelCardTable.memory_zone(_duel, p, z)
	return int(obj.get("card", -1)) if not obj.is_empty() else -1


func _line(p: int, z: int) -> String:
	return "p%d z%d sprite=%d table=%d memory=%d" % [p, z, _board_id(p, z), _table_id(p, z), _mem_id(p, z)]


## One frame of the screen: advance the presentation, which redraws the board when it changes.
func _frame() -> void:
	_viewer._advance_visual(FRAME)


## The card ids the board drew in the player's hand, in slot order.
func _hand_drawn() -> Array:
	var out: Array = []
	for i in 32:
		var found := -1
		for card in _viewer._hit_cards:
			if int(card["p"]) == 0 and int(card["loc"]) == DuelMem.LOC_HAND and int(card["i"]) == i:
				found = int(card["id"])
		if found >= 0: out.append(found)
	return out


## Where the board DRAWS hand slot i now. Read from the sprite, not from the hit box: _hit_cards
## records the rect at build time, and the row glides afterwards (_show_hands), so the hit box is
## the position the card had when the row was rebuilt, not the one on screen.
func _hand_position(p: int, i: int) -> Vector2:
	for entry: Array in _viewer._hand_sprites:
		if int(entry[0]) == p * 256 + i and is_instance_valid(entry[1]):
			return (entry[1] as Sprite2D).position
	return Vector2(-9999, -9999)


## Slot -> card id the board drew in the hand on the last redraw.
func _hand_drawn_slots() -> Dictionary:
	var out := {}
	for card in _viewer._hit_cards:
		if int(card["p"]) == 0 and int(card["loc"]) == DuelMem.LOC_HAND:
			out[int(card["i"])] = int(card["id"])
	return out


## FLIGHT: the shape of his report - an effect pulls a card from the deck into the hand, the hand
## re-arranges, and a card is gone. This drives the presentation's OWN move event (kind "draw",
## mode "move", src deck / dst hand - the same branch a draw or a deck search takes) instead of
## writing the table, so the flight path is what runs.
func _flight_arm(label: String, adds: int) -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	var pulled := [2556, 2557]
	var deck_rest := [2558, 2559, 2560]
	var ids: Array = hand_ids.duplicate()
	for i in adds: ids.append(int(pulled[i]))
	ids.append_array(deck_rest)
	var unresolved := []
	for id in ids:
		if _duel.f401ad0(int(id)) == 0: unresolved.append(id)
	if not unresolved.is_empty():
		print("%s SKIP ids the card pack does not hold: %s" % [label, str(unresolved)])
		_check("%s every card id in the fixture resolves" % label, false, str(unresolved))
		return
	# 1. Board at rest, memory and table agreeing, the pulled cards on TOP of the deck.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	var deck_ids: Array = []
	for i in adds: deck_ids.append(int(pulled[i]))
	deck_ids.append_array(deck_rest)
	_duel.m.set_u8(pl0 + DuelMem.P_DECK_N, deck_ids.size())
	for i in deck_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, _duel.f401ad0(int(deck_ids[i])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("%s at_rest hand=%s drawn=%s" % [label, str(hand_ids), str(_hand_drawn())])
	_check("%s the board stands at rest before the flight" % label, _hand_drawn() == hand_ids, str(_hand_drawn()))

	# 2. Memory moves first, exactly as 548e80 leaves it: the card is already in the hand and the
	#    deck already short. The presentation then flies the object out of the deck pile.
	var mem_hand: Array = hand_ids.duplicate()
	for i in adds: mem_hand.append(int(pulled[i]))
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, mem_hand.size())
	for i in mem_hand.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(mem_hand[i])) & 0xfff)
	var rest: Array = deck_ids.slice(adds)
	_duel.m.set_u8(pl0 + DuelMem.P_DECK_N, rest.size())
	for i in rest.size():
		_duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, _duel.f401ad0(int(rest[i])) & 0xfff)
	for i in adds:
		_viewer._visual.enqueue({"kind": "draw", "p": 0, "card": int(pulled[i])}, _duel)

	# 3. Every frame: any hand card the table is NOT moving must be drawn, at its slot.
	var missing_frames := 0
	var first_missing := ""
	var moving_frames := 0
	var settled_at := -1
	var max_table := 0
	for n in 400:
		_frame()
		var slots := _hand_drawn_slots()
		var table_hand: Array = _viewer._visual.table.hand[0]
		max_table = maxi(max_table, table_hand.size())
		var moving := 0
		for i in table_hand.size():
			var obj: Dictionary = table_hand[i]
			if obj.has("moving"):
				moving += 1
				continue
			if int(slots.get(i, -1)) != int(obj["card"]):
				missing_frames += 1
				if first_missing == "":
					first_missing = "frame %d slot %d wants %d drew %d (table size %d moving %d drawn %s)" % [n + 1, i, int(obj["card"]), int(slots.get(i, -1)), table_hand.size(), moving, str(slots)]
		if moving > 0: moving_frames += 1
		elif settled_at < 0 and n > 2: settled_at = n + 1
		if n < 12 or n % 40 == 0 or n == 399:
			print("  %s frame %d table_size=%d moving=%d drawn=%s" % [label, n + 1, table_hand.size(), moving, str(slots)])
	var final_slots := _hand_drawn_slots()
	var final_table: Array = _viewer._visual.table.hand[0]
	var stuck := 0
	for obj: Dictionary in final_table:
		if obj.has("moving"): stuck += 1
	print("%s missing_stationary_frames=%d moving_frames=%d settled_at=%s max_table=%d final_table=%d final_drawn=%s stuck_moving=%d" % [label, missing_frames, moving_frames, str(settled_at), max_table, final_table.size(), str(final_slots), stuck])
	if first_missing != "": print("  FIRST %s" % first_missing)
	_check("%s every stationary hand card is drawn at its slot, every frame" % label, missing_frames == 0, first_missing)
	_check("%s the hand is drawn whole once the flights end" % label, final_slots.size() == final_table.size() and stuck == 0,
		"table %d drawn %d stuck_moving %d" % [final_table.size(), final_slots.size(), stuck])


## HANDMOVE: two hand -> graveyard moves queued together, the shape of any "discard 2" effect. The
## second event's slot index was computed against the four-card hand; by the time it begins, the first
## move has already popped a card, so that index holds a DIFFERENT card. The field path guards exactly
## this (duel_card_table.take's expect_card check, :179-180); the hand path pops by index unchecked
## (:184-186).
func _handmove_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251, 2556]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("HANDMOVE at_rest hand=%s" % str(_hand_drawn()))
	# Memory follows both moves before the presentation starts them, as the engine leaves it.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 2)
	_duel.m.set_u16(pl0 + DuelMem.P_HAND + 0 * 4, _duel.f401ad0(2555) & 0xfff)
	_duel.m.set_u16(pl0 + DuelMem.P_HAND + 1 * 4, _duel.f401ad0(2556) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 2)
	var from1 := (1 << 5) | (DuelMem.LOC_HAND << 1)
	var from2 := (2 << 5) | (DuelMem.LOC_HAND << 1)
	var to := (DuelMem.LOC_GRAVE << 1) | 0x8000
	_viewer._visual.enqueue({"kind": "move", "from": from1, "to": to, "card": 2620}, _duel)
	_viewer._visual.enqueue({"kind": "move", "from": from2, "to": to, "card": 3251}, _duel)
	var left: Array = []
	var taken: Array = []
	var read_at := -1
	for n in 300:
		_frame()
		var act: Dictionary = _viewer._visual.active
		if not act.is_empty() and String(act.get("mode", "")) == "move" and act.has("src") and int(act["src"][1]) == DuelMem.LOC_HAND:
			var id := int(act.get("card", -1))
			if taken.is_empty() or int(taken[taken.size() - 1]) != id: taken.append(id)
		if n > 5 and _viewer._visual.active.is_empty() and _viewer._visual.pending.is_empty():
			read_at = n + 1
			break
	for obj: Dictionary in _viewer._visual.table.hand[0]: left.append(int(obj["card"]))
	print("HANDMOVE after %d frames taken=%s left_in_hand=%s (the two events name 2620 then 3251; the hand left should be [2555, 2556])" % [read_at, str(taken), str(left)])
	_check("HANDMOVE the two queued hand moves take the cards they name", taken == [2620, 3251], str(taken))
	_check("HANDMOVE the hand keeps the two cards neither event names", left == [2555, 2556], str(left))


## THUNDER: the exact sequence he reported - Thunder Dragon's effect, discard this card then add up to
## two copies from the deck to the hand. One hand -> graveyard move followed by two deck -> hand
## flights, queued in that order, with memory already at its final state as the engine leaves it.
## Measures both halves he named: whether the wrong card leaves the hand, and how long the row is
## visibly re-arranged (holes in the row, cards mid-glide).
func _thunder_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var card_a := 2555
	var card_b := 2620
	var td := 3251
	var td2 := 2556
	var td3 := 2557
	var deck_rest := [2558, 2559]
	var before_hand := [card_a, card_b, td]
	var before_deck: Array = [td2, td3]
	before_deck.append_array(deck_rest)
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, before_hand.size())
	for i in before_hand.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(before_hand[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_DECK_N, before_deck.size())
	for i in before_deck.size():
		_duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, _duel.f401ad0(int(before_deck[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("THUNDER at_rest hand=%s" % str(_hand_drawn()))
	# The whole effect has already resolved in memory: TD in the graveyard, the two copies in hand.
	var after_hand := [card_a, card_b, td2, td3]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, after_hand.size())
	for i in after_hand.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(after_hand[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_DECK_N, deck_rest.size())
	for i in deck_rest.size():
		_duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, _duel.f401ad0(int(deck_rest[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 1)
	_duel.m.set_u16(pl0 + DuelMem.P_GRAVE, _duel.f401ad0(td) & 0xfff)
	# 1) the cost: Thunder Dragon leaves the hand from the slot it was in.
	var from_discard := (2 << 5) | (DuelMem.LOC_HAND << 1)
	var to_grave := (DuelMem.LOC_GRAVE << 1) | 0x8000
	_viewer._visual.enqueue({"kind": "move", "from": from_discard, "to": to_grave, "card": td}, _duel)
	# 2) the search: two copies out of the deck into the hand.
	_viewer._visual.enqueue({"kind": "draw", "p": 0, "card": td2}, _duel)
	_viewer._visual.enqueue({"kind": "draw", "p": 0, "card": td3}, _duel)
	var taken: Array = []
	var missing_frames := 0
	var first_missing := ""
	var hole_frames := 0
	var glide_frames := 0
	var motion_frames := 0
	var motion_card_frames := 0
	var last_pos := {}
	var reflows := 0
	var row_reflows := 0
	var row_last := -1
	var disagree_frames := 0
	var end_positions := ""
	var last_count := -1
	var read_at := -1
	for n in 400:
		_frame()
		var act: Dictionary = _viewer._visual.active
		if not act.is_empty() and String(act.get("mode", "")) == "move" and act.has("src") and int(act["src"][1]) == DuelMem.LOC_HAND:
			var id := int(act.get("card", -1))
			if taken.is_empty() or int(taken[taken.size() - 1]) != id: taken.append(id)
		var slots := _hand_drawn_slots()
		var table_hand: Array = _viewer._visual.table.hand[0]
		var count := table_hand.size()
		if count != last_count:
			reflows += 1
			last_count = count
		var row_count: int = _viewer._hand_cards[0].size()
		if row_count != row_last:
			row_reflows += 1
			row_last = row_count
		if row_count != count: disagree_frames += 1
		# El recuento con el que se COLOCA la fila (solo existe con el arreglo del recuento de memoria).
		var hc: Variant = _viewer.get("_hand_counts")
		if hc is Array and (hc as Array)[0] != DuelCardTable.memory_hand(_duel, 0).size():
			disagree_frames += 1000
		if slots.size() < count: hole_frames += 1
		# Lo que el jugador ve moverse: la posicion de cada sprite de la mano contra la del fotograma
		# anterior. `glide_frames` mide contra el hueco del recuento VIVO, asi que una fila congelada
		# tambien puntua ahi; esto mide movimiento real en pantalla.
		var moved := 0
		for i in count:
			var here := _hand_position(0, i)
			if last_pos.has(i) and here.distance_to(last_pos[i]) > 1.0: moved += 1
			last_pos[i] = here
		if moved > 0:
			motion_frames += 1
			motion_card_frames += moved
		for i in count:
			var obj: Dictionary = table_hand[i]
			if obj.has("moving"): continue
			if int(slots.get(i, -1)) != int(obj["card"]):
				missing_frames += 1
				if first_missing == "":
					first_missing = "frame %d slot %d wants %d drew %d (size %d drawn %s)" % [n + 1, i, int(obj["card"]), int(slots.get(i, -1)), count, str(slots)]
			var want := DuelGeometry.hand(0, i, count)
			if _hand_position(0, i).distance_to(want) > 1.0: glide_frames += 1
		if n < 70:
			print("  THUNDER frame %d size=%d moving=%d drawn=%s" % [n + 1, count, count - slots.size(), str(slots)])
		if n > 5 and act.is_empty() and _viewer._visual.pending.is_empty():
			read_at = n + 1
			var at_end := []
			for i in count:
				at_end.append("%d:%s" % [i, str(_hand_position(0, i))])
			end_positions = str(at_end)
			break
	var final_slots := _hand_drawn_slots()
	var final_table: Array = _viewer._visual.table.hand[0]
	var final_ids: Array = []
	for obj: Dictionary in final_table: final_ids.append(int(obj["card"]))
	print("THUNDER read_at=%d taken_from_hand=%s (the discard names %d) missing_stationary_frames=%d hole_frames=%d motion_frames=%d motion_card_frames=%d row_reflows=%d row_lag_frames=%d reflows=%d final=%s drawn=%s end_positions=%s" % [read_at, str(taken), td, missing_frames, hole_frames, motion_frames, motion_card_frames, row_reflows, disagree_frames, reflows, str(final_ids), str(final_slots), end_positions])
	if first_missing != "": print("  FIRST %s" % first_missing)
	_check("THUNDER the discarded card is the one the effect named", taken == [td], str(taken))
	_check("THUNDER no stationary hand card is ever missing from the row", missing_frames == 0, first_missing)
	_check("THUNDER the hand ends as the engine holds it", final_ids == after_hand, str(final_ids))



## HANDMISS: the named card is NOT in the hand at all. take() must not satisfy the move by popping
## whatever sits at the slot the event carried: the honest answer is an empty result and an untouched
## hand, because a silent wrong pop is the exact defect this file exists for. The field path answers
## {} for a mismatch; this asks the hand path for the same answer when there is no card to find.
func _handmiss_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	var before: Array = []
	for obj: Dictionary in _viewer._visual.table.hand[0]: before.append(int(obj["card"]))
	var got: Dictionary = _viewer._visual.table.take(_duel, 0, DuelMem.LOC_HAND, 1, 2556)
	var after: Array = []
	for obj: Dictionary in _viewer._visual.table.hand[0]: after.append(int(obj["card"]))
	print("HANDMISS hand_before=%s take(slot 1, expect 2556 which is not in hand)=%s hand_after=%s" % [str(before), str(got), str(after)])
	_check("HANDMISS a move naming a card that is not in the hand takes nothing and returns empty",
		got.is_empty() and after == before, "got %s, hand %s -> %s" % [str(got), str(before), str(after)])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var data := _data_arg()
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/duel/yugi_image.bin>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	_duel = Duel.create(data, "yugi")
	if _duel == null:
		print("!! Duel.create failed on %s" % data)
		get_tree().quit(2)
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(1050, 600)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_viewer = VIEWER.new("yugi", "replay")
	_viewer._duel = _duel
	_vp.add_child(_viewer)
	if _viewer._visual == null: _viewer._setup_presentation()
	_viewer._visual.reset(_duel)
	print("== BOARD stood up on %s" % data)

	# PLACE: the engine's own card index for 2555 into p0 zone 0, face up, then one redraw.
	var index: int = _duel.f401ad0(CARD_ID)
	var zone := DuelMem.zone(0, 0)
	_duel.m.set_u16(zone, index & 0xfff)
	_duel.m.set_u8(zone + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	print("PLACE %s" % _line(0, 0))
	_check("PLACE the card written into memory is drawn with the same id",
		_board_id(0, 0) == CARD_ID and _table_id(0, 0) == CARD_ID and _mem_id(0, 0) == CARD_ID,
		_line(0, 0))

	# SWAP: memory now holds a DIFFERENT card in the same zone, with no event of any kind. This is the
	# shape of "another card's image shows instead of the right one": the board keeps the old face
	# while memory already holds the new card. How long?
	var swap_index: int = _duel.f401ad0(OTHER_ID)
	_duel.m.set_u16(zone, swap_index & 0xfff)
	_duel.m.set_u8(zone + 6, 0x02)
	var wrong_face_frames := 0
	var swapped_at := -1
	for i in WATCH_FRAMES:
		_frame()
		if _board_id(0, 0) == CARD_ID and _mem_id(0, 0) == OTHER_ID:
			wrong_face_frames += 1
		elif _board_id(0, 0) == OTHER_ID and swapped_at < 0:
			swapped_at = i + 1
	print("SWAP wrong_face_frames=%d corrected_at_frame=%s last=%s" % [wrong_face_frames, str(swapped_at), _line(0, 0)])
	_check("SWAP the board shows the card memory holds", swapped_at >= 0,
		"still drawing %d after %d frames" % [CARD_ID, WATCH_FRAMES])

	# REMOVE: memory loses the card. How long does the board keep drawing it?
	_duel.m.set_u16(zone, index & 0xfff)
	_duel.m.set_u8(zone + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	_duel.m.set_u16(zone, 0)
	_duel.m.set_u8(zone + 6, 0)
	_duel.m.set_u16(zone, 0)
	_duel.m.set_u8(zone + 6, 0)
	var stale_frames := 0
	var healed_at := -1
	var first := _line(0, 0)
	for i in WATCH_FRAMES:
		_frame()
		var sprite := _board_id(0, 0)
		var memory := _mem_id(0, 0)
		if memory < 0 and sprite >= 0:
			stale_frames += 1
		elif memory < 0 and sprite < 0 and healed_at < 0:
			healed_at = i + 1
		if i < 6 or i == WATCH_FRAMES - 1:
			print("  frame %d %s" % [i + 1, _line(0, 0)])
	print("REMOVE stale_frames=%d healed_at_frame=%s first=%s" % [stale_frames, str(healed_at), first])
	_check("REMOVE the board stops drawing a card memory no longer holds", healed_at >= 0,
		"still drawing after %d frames" % WATCH_FRAMES)
	_check("REMOVE the stale window is short at rest [SHIPPED MUST-FAIL WITNESS - this one is meant to be RED: it is this file's control, and making it green is not a fix]", stale_frames <= 60, "%d frames" % stale_frames)

	# CLEAN: at rest, no zone is left where the board and the table disagree.
	var disagreements := 0
	for p in 2:
		for z in 11:
			if _board_id(p, z) != _table_id(p, z):
				disagreements += 1
				if disagreements <= 4: print("  DISAGREE %s" % _line(p, z))
	_check("CLEAN every zone the board draws is the zone the table holds", disagreements == 0,
		"%d zone(s) disagree" % disagreements)

	# HAND: the same contract on the hand, which is what he reports now. The hand row is drawn from
	# the table's hand (replay_viewer.gd:1229-1245) and re-laid out from the live count every frame
	# (_sync_hand_layout, :728-792), so a card added in the MIDDLE moves every card after it.
	var pl0 := DuelMem.pl(0)
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 3)
	for i in 3:
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(HAND_IDS[i])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	var drawn := _hand_drawn()
	print("HAND seeded=%s drawn=%s" % [str(HAND_IDS), str(drawn)])
	_check("HAND the three cards in memory are the three cards drawn", drawn == HAND_IDS, str(drawn))

	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 4)
	for i in [3, 2, 1]:
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.m.u16(pl0 + DuelMem.P_HAND + (i - 1) * 4))
	_duel.m.set_u16(pl0 + DuelMem.P_HAND + 1 * 4, _duel.f401ad0(INSERT_ID) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	# The row glides to its new slots a quarter of the way per tick (_advance_hands), so the frame
	# right after the insert is the START of the move, not its end: settle first, then read.
	for n in 60:
		_frame()
	var expected: Array = [HAND_IDS[0], INSERT_ID, HAND_IDS[1], HAND_IDS[2]]
	var after := _hand_drawn()
	print("HAND after_insert expected=%s drawn=%s" % [str(expected), str(after)])
	_check("HAND a card inserted mid-hand is drawn and nothing else is lost", after == expected, str(after))

	var slots_ok := true
	for i in after.size():
		var want := DuelGeometry.hand(0, i, after.size())
		var got := _hand_position(0, i)
		if got.distance_to(want) > 1.0:
			slots_ok = false
			print("  SLOT %d want=%s got=%s" % [i, str(want), str(got)])
	_check("HAND every drawn card sits at its slot for the new count", slots_ok, "see SLOT lines")

	# FLIGHT: one card pulled from the deck, then two pulled back to back (Thunder Dragon's shape).
	_flight_arm("FLIGHT1", 1)
	_flight_arm("FLIGHT2", 2)
	_handmove_arm()
	_thunder_arm()
	_handmiss_arm()

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
