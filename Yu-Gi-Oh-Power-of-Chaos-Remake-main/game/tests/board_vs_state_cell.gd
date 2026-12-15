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
	# El registro del campo usa (familia, indice): zona 3 se registra loc=0 i=3, no loc=3 i=0. La
	# version anterior buscaba loc==z i==0, que solo coincide en la zona 0, asi que para z>0 devolvia
	# -1 en los dos lados y CLEAN pasaba sin comparar nada.
	var loc_family: int = 0 if z < 5 else 5
	for card in _viewer._hit_cards:
		if int(card["p"]) == p and int(card["loc"]) == loc_family and int(card["i"]) == z:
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
## Frames where replay_viewer.gd:1246 would bound its draw loop with a count larger than the table's
## hand array, which is the index error :1251 throws. Counted every frame, for the whole run.
var _hand_ahead_frames := 0
var _hand_ahead_max := 0


func _frame() -> void:
	_viewer._advance_visual(FRAME)
	if _viewer != null and _viewer._visual != null:
		for p in 2:
			var ahead: int = int(_viewer._hand_counts[p]) - _viewer._visual.table.hand[p].size()
			if ahead > 0:
				_hand_ahead_frames += 1
				if ahead > _hand_ahead_max: _hand_ahead_max = ahead
				break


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


## EMPTY: can the row be emptied by the idle repair? duel_presentation.gd:1650 replaces the whole hand
## with memory's when the sizes differ (table.hand[hp] = mem_hand.duplicate(true)). If memory reads no
## cards while the table still holds them, the row is rebuilt empty. This arm puts the board in exactly
## that state and counts the frames the row is blank, and the frames it takes to come back once memory
## holds the cards again.
func _empty_row_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("EMPTY at_rest hand=%s" % str(_hand_drawn()))
	# Memory now reads an empty hand while the table still holds the three cards.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	var blank_frames := 0
	var blank_at := -1
	var back_at := -1
	for n in 200:
		_frame()
		var drawn := _hand_drawn_slots()
		if drawn.is_empty():
			blank_frames += 1
			if blank_at < 0: blank_at = n + 1
		if n == 1:
			print("EMPTY table_hand=%d drawn=%s" % [_viewer._visual.table.hand[0].size(), str(drawn)])
	# Memory gets the cards back, as it would on the next draw.
	if blank_at > 0:
		_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
		for i in hand_ids.size():
			_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
		for n in 200:
			_frame()
			if not _hand_drawn_slots().is_empty():
				back_at = n + 1
				break
	print("EMPTY blank_frames=%d first_blank_frame=%s refilled_after=%s final_drawn=%s" % [blank_frames, str(blank_at), str(back_at), str(_hand_drawn())])
	_check("EMPTY the row comes back once memory holds the cards again", blank_at < 0 or back_at > 0,
		"blank for %d frames, never refilled" % blank_frames)


## THUNDER-GAP: the same effect, but the two adds arrive one engine tick later than the discard, which
## is how a command-per-tick engine actually emits them. In the gap the presentation drains and goes
## idle while memory already holds the searched cards, which is the window the idle repair at
## duel_presentation.gd:1650 watches (sizes differ -> the whole hand is replaced with memory's).
## Counts: does the table's hand ever exceed memory's (duplicate objects), and what does the row show.
func _thunder_gap_arm() -> void:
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
	# The cost, alone: it plays out and the presentation drains to idle.
	var from_discard := (2 << 5) | (DuelMem.LOC_HAND << 1)
	var to_grave := (DuelMem.LOC_GRAVE << 1) | 0x8000
	_viewer._visual.enqueue({"kind": "move", "from": from_discard, "to": to_grave, "card": td}, _duel)
	for n in 40: _frame()
	var after_discard_table: int = _viewer._visual.table.hand[0].size()
	# The engine resolves the search now: memory already holds both copies when the events arrive.
	var after_hand := [card_a, card_b, td2, td3]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, after_hand.size())
	for i in after_hand.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(after_hand[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_DECK_N, deck_rest.size())
	for i in deck_rest.size():
		_duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, _duel.f401ad0(int(deck_rest[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 1)
	_duel.m.set_u16(pl0 + DuelMem.P_GRAVE, _duel.f401ad0(td) & 0xfff)
	# One idle frame with the counts disagreeing is enough for the repair to run.
	_frame()
	var after_repair: int = _viewer._visual.table.hand[0].size()
	_viewer._visual.enqueue({"kind": "draw", "p": 0, "card": td2}, _duel)
	_viewer._visual.enqueue({"kind": "draw", "p": 0, "card": td3}, _duel)
	var max_table := 0
	var over_frames := 0
	var last_table := 0
	for n in 200:
		_frame()
		var tsize: int = _viewer._visual.table.hand[0].size()
		max_table = maxi(max_table, tsize)
		if tsize > DuelCardTable.memory_hand(_duel, 0).size(): over_frames += 1
		if tsize != last_table:
			print("  THUNDERGAP frame %d table_hand=%d memory_hand=%d drawn=%s" % [n + 1, tsize, DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn())])
			last_table = tsize
	print("THUNDERGAP after_discard_table=%d after_one_idle_frame=%d memory=%d max_table=%d over_memory_frames=%d final_drawn=%s" % [after_discard_table, after_repair, DuelCardTable.memory_hand(_duel, 0).size(), max_table, over_frames, str(_hand_drawn())])
	_check("THUNDERGAP the table's hand never exceeds memory's after the repair fires", over_frames == 0, "%d frames over memory, max table %d" % [over_frames, max_table])


## HANDHOLE: the native shape at duel_port_d.gd:663-666 - a hand slot is zeroed for a move and the
## compaction (0xca / f544e00) is a SEPARATE command. Between the two, the hand COUNT still includes
## the zeroed slot while memory_hand skips it, so the engine counts a card the row does not show.
## Measures count, readable cards and the drawn row at rest, while the hole exists, and after the
## compaction.
func _hand_hole_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("HANDHOLE at_rest count=%d memory_hand=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn())])
	# Zero the middle slot the way a take does, and do NOT compact: 0xca is a separate command.
	var slot1: int = pl0 + DuelMem.P_HAND + 1 * 4
	_duel.m.set_u32(slot1, _duel.m.u32(slot1) & 0xfffff000)
	print("HANDHOLE after_zero count=%d memory_hand=%d" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size()])
	var hole_frames := 0
	var row_over_frames := 0
	var first := ""
	for n in 40:
		_frame()
		var count: int = _duel.m.u8(pl0 + DuelMem.P_HAND_N)
		var mem: int = DuelCardTable.memory_hand(_duel, 0).size()
		var drawn := _hand_drawn()
		if count != mem:
			hole_frames += 1
			if first == "": first = "frame %d count %d cards %d drawn %s" % [n + 1, count, mem, str(drawn)]
		if drawn.size() > mem: row_over_frames += 1
	print("HANDHOLE while_hole count_vs_cards_mismatch_frames=%d row_over_memory_frames=%d first=%s" % [hole_frames, row_over_frames, first])
	_duel.f544e00(0)
	for n in 10: _frame()
	print("HANDHOLE after_compact count=%d memory_hand=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn())])
	_check("HANDHOLE the count and the readable cards agree after the compaction",
		_duel.m.u8(pl0 + DuelMem.P_HAND_N) == DuelCardTable.memory_hand(_duel, 0).size(),
		"count %d cards %d" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size()])


## HANDHOLES: the same hole made repeatedly with no compaction between, which is what 0xce with b == 0
## does every time the engine sends it (duel_port_d.gd:689-708: zero the slot, compact only if b != 0).
## If holes accumulate, the row shrinks by one per firing while the count stays: the row can reach
## ZERO cards while the engine still counts a full hand.
func _hand_holes_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251, 2556, 2557]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("HANDHOLES at_rest count=%d cards=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn())])
	var row_sizes: Array = []
	for slot_i in [1, 2, 3, 4, 0]:
		var at: int = pl0 + DuelMem.P_HAND + int(slot_i) * 4
		_duel.m.set_u32(at, _duel.m.u32(at) & 0xfffff000)
		for n in 15: _frame()
		row_sizes.append(_hand_drawn().size())
		print("HANDHOLES after_zero_slot_%d count=%d cards=%d drawn=%s" % [int(slot_i), _duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn())])
	_duel.f544e00(0)
	for n in 10: _frame()
	print("HANDHOLES after_compact count=%d cards=%d drawn=%s row_sizes=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn()), str(row_sizes)])
	_check("HANDHOLES five holes without a compaction take the row to zero while the count stays",
		row_sizes == [4, 3, 2, 1, 0], str(row_sizes))


## STALEROW: the shape he reports now - the row stays SHORT until he does something unrelated (a
## phase change, an end of turn, a re-entry). The idle repair at duel_presentation.gd:1650 is gated on
## table.detached being empty and on _battle["state"] == 0, so a table hand that lost cards while a
## zone was detached or the battle phase was up is never repaired until a full rebuild. This arm:
## memory holds four, the table holds two, the repair is gated, then the gate is released and a
## table_sync is sent. It separates DISPLAY-ONLY (the rebuild brings the cards back, so memory had
## them) from STATE (it does not - see HANDHOLES).
func _stale_row_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251, 2556]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("STALEROW at_rest count=%d cards=%d table=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), _viewer._visual.table.hand[0].size(), str(_hand_drawn())])
	# The table loses two cards memory still holds, and the repair is gated the way a detached zone
	# or the battle phase gates it.
	_viewer._visual.table.hand[0].resize(2)
	_viewer._visual.table.revision += 1
	# The persistent gate: the battle phase. _resync_idle_field clears a detached zone within a frame
	# or two (duel_presentation.gd:2056-2062), but _battle["state"] != 0 holds for the whole phase, and
	# the hand repair at :1643 is inside that condition.
	_viewer._visual._battle["state"] = 1
	print("STALEROW right_after_resize table=%d battle_state=%d" % [_viewer._visual.table.hand[0].size(), int(_viewer._visual._battle["state"])])
	for n in 120: _frame()
	print("STALEROW gated_after_120_frames count=%d cards=%d table=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), _viewer._visual.table.hand[0].size(), str(_hand_drawn())])
	# Release the gate and change nothing else: does the idle repair alone bring them back?
	_viewer._visual._battle["state"] = 0
	for n in 60: _frame()
	print("STALEROW gate_released count=%d cards=%d table=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), _viewer._visual.table.hand[0].size(), str(_hand_drawn())])
	# The trigger he names: a phase change or a re-entry forces a full table_sync.
	_viewer._visual.enqueue({"kind": "table_sync", "p": 0}, _duel)
	for n in 30: _frame()
	print("STALEROW after_table_sync count=%d cards=%d table=%d drawn=%s" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), _viewer._visual.table.hand[0].size(), str(_hand_drawn())])
	_check("STALEROW a full rebuild brings back the cards memory still holds",
		_hand_drawn().size() == DuelCardTable.memory_hand(_duel, 0).size(), str(_hand_drawn()))


## SUMMONFACE: he plays a card and it is drawn as ANOTHER card for a few seconds, then goes back.
## The texture cache is clean (by_id and _face_overlay are keyed by internal id) and every
## present_card_motion(3, ...) passes an index, so the suspect is the id the flight or the zone object
## carries. This arm plays a named card from the hand to a field zone and records, every frame, the id
## the flight carries and the id the zone object holds, against the card the effect named.
func _summon_face_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	var played := 3251
	var zone := 3
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	# The engine leaves memory after the play: the card is in the zone, out of the hand.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 2)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(played) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x02)
	var b := (2 << 4) | 0x100
	_viewer._visual.enqueue({"kind": "hand_to_monster", "p": 0, "b": b, "zone": zone,
		"center": DuelGeometry.zone(0, zone)}, _duel)
	var flight_wrong := 0
	var zone_wrong := 0
	var first := ""
	for n in 200:
		_frame()
		var act: Dictionary = _viewer._visual.active
		if not act.is_empty() and act.has("card") and int(act["card"]) != played:
			flight_wrong += 1
			if first == "": first = "frame %d flight card %d" % [n + 1, int(act["card"])]
		var zobj: Dictionary = _viewer._visual.table.field[0][zone]
		if not zobj.is_empty() and int(zobj.get("card", -1)) != played:
			zone_wrong += 1
			if first == "": first = "frame %d zone card %d" % [n + 1, int(zobj.get("card", -1))]
		if n > 5 and act.is_empty() and _viewer._visual.pending.is_empty(): break
	print("SUMMONFACE played=%d flight_wrong=%d zone_wrong=%d drawn_at_zone=%d first=%s" % [played, flight_wrong, zone_wrong, _board_id(0, zone), first])
	_check("SUMMONFACE the played card is the card drawn in the zone", _board_id(0, zone) == played, str(_board_id(0, zone)))
	_check("SUMMONFACE no frame flies or holds a different card", flight_wrong == 0 and zone_wrong == 0, first)


## WHOLEHAND: what he actually sees - the ENTIRE hand goes empty at any hand size and stays empty
## until he forces a rebuild. The shape: memory's hand reads empty for a moment (any effect that
## empties and refills it, or the repair catching memory in that window), the idle repair at
## duel_presentation.gd:1650 replaces the table's whole hand with that empty hand, memory then holds
## the cards again - and the repair cannot bring them back because its gate is up (battle state,
## an effect playing). Reports how many frames the row stays empty after memory has the cards back.
func _whole_hand_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251, 2556, 2557]
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	print("WHOLEHAND at_rest count=%d cards=%d drawn=%d" % [_duel.m.u8(pl0 + DuelMem.P_HAND_N), DuelCardTable.memory_hand(_duel, 0).size(), _hand_drawn().size()])
	# 1. the window: memory reads an empty hand for one idle frame, and the repair adopts it.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	_frame()
	print("WHOLEHAND after_empty_window table=%d drawn=%d" % [_viewer._visual.table.hand[0].size(), _hand_drawn().size()])
	# 2. memory has the cards again, and the gate is up the way it is mid-battle or mid-effect.
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	_viewer._visual._battle["state"] = 1
	var empty_frames := 0
	var recovered_at := -1
	for n in 120:
		_frame()
		if _hand_drawn().is_empty():
			empty_frames += 1
		elif recovered_at < 0:
			recovered_at = n + 1
			break
	print("WHOLEHAND memory_back_with_gate_up empty_frames=%d recovered_at=%s cards=%d" % [empty_frames, str(recovered_at), DuelCardTable.memory_hand(_duel, 0).size()])
	_viewer._visual._battle["state"] = 0
	for n in 30: _frame()
	print("WHOLEHAND after_gate_down drawn=%d" % _hand_drawn().size())
	_check("WHOLEHAND the row comes back as soon as memory holds the cards, even with the battle gate up",
		recovered_at > 0, "empty for %d frames of 120" % empty_frames)


## DESTROY: his second symptom - a card disappears during a destruction and then suddenly shows up in
## the graveyard. A field card goes to the GY through the presentation's own move, and every frame we
## ask where the card is DRAWN: in its field zone, in the GY pile, or nowhere. "Nowhere" frames are the
## gap he describes; the pile following memory only when no flight is inflight for it is the suspect
## (duel_presentation.gd:1990-2005, _follow_piles skips while table.inflight has the pile).
func _destroy_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var doomed := 2620
	var zone := 2
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(doomed) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	# memory after the destruction: zone empty, the card on top of the grave.
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 1)
	_duel.m.set_u16(pl0 + DuelMem.P_GRAVE, _duel.f401ad0(doomed) & 0xfff)
	var from_word: int = (zone << 5) | (0 << 1)
	var to_word: int = (0 << 5) | (DuelMem.LOC_GRAVE << 1) | 0x8000
	_viewer._visual.enqueue({"kind": "move", "from": from_word, "to": to_word, "card": doomed}, _duel)
	var nowhere_frames := 0
	var first := ""
	var trace := []
	for n in 200:
		_frame()
		var on_field := _board_id(0, zone)
		var in_grave := -1
		for c in _viewer._hit_cards:
			if int(c["p"]) == 0 and int(c["loc"]) == DuelMem.LOC_GRAVE: in_grave = int(c["id"])
		var act: Dictionary = _viewer._visual.active
		var flying: bool = not act.is_empty() and int(act.get("card", -1)) == doomed
		if on_field != doomed and in_grave != doomed and not flying:
			nowhere_frames += 1
			if first == "": first = "frame %d field=%d grave=%d active=%s" % [n + 1, on_field, in_grave, str(act.get("mode", ""))]
		if n < 24: trace.append("%d:f%d/g%d%s" % [n + 1, on_field, in_grave, "F" if flying else ""])
		if n > 5 and act.is_empty() and _viewer._visual.pending.is_empty(): break
	print("DESTROY doomed=%d nowhere_frames=%d first=%s" % [doomed, nowhere_frames, first])
	print("DESTROY trace %s" % " ".join(trace))
	_check("DESTROY the card is never drawn nowhere: it is on the field, in the air, or in the grave", nowhere_frames == 0, first)


## SETFACE: the same play as SUMMONFACE but face-down, which is the branch that queues a SECOND event
## (duel_presentation.gd:826-834 duplicates the move and turns it into mode "set"). Checks every frame
## that the flight and the zone carry the card the play named, and that the card is not drawn face up.
func _set_face_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var hand_ids := [2555, 2620, 3251]
	var played := 3251
	var zone := 4
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, hand_ids.size())
	for i in hand_ids.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(hand_ids[i])) & 0xfff)
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 2)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(played) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x00)
	var b := (2 << 4)
	_viewer._visual.enqueue({"kind": "hand_to_monster", "p": 0, "b": b, "zone": zone,
		"center": DuelGeometry.zone(0, zone)}, _duel)
	var flight_wrong := 0
	var zone_wrong := 0
	var face_up_frames := 0
	var first := ""
	for n in 240:
		_frame()
		var act: Dictionary = _viewer._visual.active
		if not act.is_empty() and act.has("card") and int(act["card"]) != played:
			flight_wrong += 1
			if first == "": first = "frame %d flight card %d" % [n + 1, int(act["card"])]
		var zobj: Dictionary = _viewer._visual.table.field[0][zone]
		if not zobj.is_empty() and int(zobj.get("card", -1)) != played:
			zone_wrong += 1
			if first == "": first = "frame %d zone card %d" % [n + 1, int(zobj.get("card", -1))]
		if not zobj.is_empty() and bool(zobj.get("face", true)) and act.is_empty():
			face_up_frames += 1
		if n > 5 and act.is_empty() and _viewer._visual.pending.is_empty(): break
	print("SETFACE played=%d flight_wrong=%d zone_wrong=%d face_up_frames=%d drawn_at_zone=%d first=%s" % [played, flight_wrong, zone_wrong, face_up_frames, _board_id(0, zone), first])
	_check("SETFACE no frame flies or holds a different card", flight_wrong == 0 and zone_wrong == 0, first)
	_check("SETFACE a set card is not left face up", face_up_frames == 0, str(face_up_frames))


## PACKMISS: a card id the pack does not hold. Is the stand-in a WRONG FACE (another card's art) or an
## ABSENCE (a blank frame)? Those are different defects and only one of them is "drawn as another card".
func _pack_miss_arm() -> void:
	# Id 0 is the "resolves to nothing" case (the sentinel row): by_id(0) is empty and the draw falls
	# back to a generated frame. Probing 9000-9200 found no unpacked id, so this is the one we have.
	var bad := 0
	var known := 2555
	var t_bad: Texture2D = CardDB.card_texture(bad, false)
	var t_bad2: Texture2D = CardDB.card_texture(1, false)
	var t_known: Texture2D = CardDB.card_texture(known, false)
	var t_bad_mini: Texture2D = CardDB.card_texture(bad, true)
	var t_known_mini: Texture2D = CardDB.card_texture(known, true)
	print("PACKMISS bad_id=%d resolves_to_index=%d by_id_empty=%s" % [bad, _duel.f401ad0(bad), str(CardDB.by_id(bad).is_empty())])
	print("PACKMISS textures bad_null=%s bad_same_as_known=%s bad_same_as_other_bad=%s mini_bad_same_as_known=%s" % [
		str(t_bad == null), str(t_bad != null and t_bad == t_known), str(t_bad != null and t_bad2 != null and t_bad == t_bad2),
		str(t_bad_mini != null and t_bad_mini == t_known_mini)])
	# And the same card drawn on the board, to see what a player would see.
	_duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_HAND_N, 0)
	_duel.m.set_u16(DuelMem.zone(0, 1), bad & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, 1) + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 10: _frame()
	print("PACKMISS on_board zone1_drawn=%d" % _board_id(0, 1))
	_check("PACKMISS an id the pack does not hold does not draw another card's face",
		not (t_bad != null and t_bad == t_known), "bad texture equals the known card's texture")


## WRONGPLAY: his first symptom - a card he plays shows as ANOTHER card for a few seconds and then
## goes back. A summon takes its object from the TABLE's hand slot; when the table's hand order differs
## from memory's (the state the row work is about), slot i holds another card, the flight and the zone
## carry it, and the field repair later rewrites the zone from memory - which is the "goes back".
func _wrong_play_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var table_order := [2555, 2620, 3251]
	var wanted := 2620
	var zone := 5
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, table_order.size())
	for i in table_order.size():
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(table_order[i])) & 0xfff)
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	# memory: the new order with the played card first, out of the hand, into the zone
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 2)
	_duel.m.set_u16(pl0 + DuelMem.P_HAND + 0 * 4, _duel.f401ad0(2555) & 0xfff)
	_duel.m.set_u16(pl0 + DuelMem.P_HAND + 1 * 4, _duel.f401ad0(3251) & 0xfff)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(wanted) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x02)
	var b := (0 << 4) | 0x100
	_viewer._visual.enqueue({"kind": "hand_to_monster", "p": 0, "b": b, "zone": zone,
		"center": DuelGeometry.zone(0, zone)}, _duel)
	var wrong_zone_frames := 0
	var corrected_at := -1
	var first := ""
	for n in 240:
		_frame()
		var zobj: Dictionary = _viewer._visual.table.field[0][zone]
		var zcard: int = int(zobj.get("card", -1)) if not zobj.is_empty() else -1
		if zcard >= 0 and zcard != wanted:
			wrong_zone_frames += 1
			if first == "": first = "frame %d zone card %d (wanted %d)" % [n + 1, zcard, wanted]
		elif zcard == wanted and corrected_at < 0 and n > 0:
			corrected_at = n + 1
		if n > 5 and _viewer._visual.active.is_empty() and _viewer._visual.pending.is_empty() and corrected_at > 0:
			break
	print("WRONGPLAY wanted=%d wrong_zone_frames=%d corrected_at=%s first=%s" % [wanted, wrong_zone_frames, str(corrected_at), first])
	_check("WRONGPLAY the zone never shows a card other than the one memory played there", wrong_zone_frames == 0, first)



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
	_empty_row_arm()
	_thunder_gap_arm()
	_hand_hole_arm()
	_hand_holes_arm()
	_stale_row_arm()
	_summon_face_arm()
	_whole_hand_arm()
	_destroy_arm()
	_destroy_break_arm()
	_hand_behind_arm()
	_special_face_arm()
	_turn_frames_arm()
	_stuck_flight_arm()
	_set_face_arm()
	_control_change_arm()
	_pack_miss_arm()
	_wrong_play_arm()
	_overlay_survival_arm()
	_turn_banner_text_arm()

	print("HANDCOUNTS frames_memory_ahead_of_table=%d max_ahead=%d" % [_hand_ahead_frames, _hand_ahead_max])
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## DESTROYBROKEN: the shatter itself, which DESTROY does not touch. DESTROY drives the plain `move`
## (the "flies to the Graveyard" branch of 0x79), where the field card keeps being drawn. The other
## branch of 0x79 is the shatter: duel_port_a.gd:570 presents a destroy_effect, duel_basic_effects.gd:171
## HIDES the field card (d["hide"] = [d["center"]]) and the only thing left carrying the card for the
## effect's 26 frames is the break sprite built at :190 from CardDB.card_texture(d["card"]). So the
## shatter is the one place where a wrong or missing card id is invisible on the board AND in memory:
## the player sees his card vanish and then find it in the Graveyard, which is his second symptom.
## This arm presents the port's exact dictionary and measures (a) whether the sprite is his card's art
## or the generated frame that id 0 draws, and (b) whether any frame is left with the card drawn
## nowhere: not on the field, not in the shatter, not in the Graveyard.
func _destroy_break_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var doomed := 3251
	var zone := 3
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 0)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(doomed) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	# duel_port_a.gd:570, verbatim: the victim named by f401a70, no loc/slot (field branch).
	_viewer._visual.enqueue({"kind": "destroy_effect", "p": 0, "zone": zone, "card": doomed}, _duel)
	var effect: Dictionary = {}
	if str(_viewer._visual.active.get("mode", "")) == "destroy_effect":
		effect = _viewer._visual.active
	elif not _viewer._visual.pending.is_empty() and str(_viewer._visual.pending[0].get("mode", "")) == "destroy_effect":
		effect = _viewer._visual.pending[0]
	var presented: int = int(effect.get("card", -1))
	var tex: Texture2D = effect.get("break_texture", null)
	# A field card is the MINI art (DuelGeometry.FIELD_SIZE = 50x72, replay_viewer.gd:19), and
	# duel_basic_effects.gd:190 asks for card_texture(d["card"], not hand): mini on the field, the
	# full 200x290 art for a hand card, resized to HAND_SIZE. So the reference here is the mini.
	var his: Image = CardDB.card_texture(doomed, true).get_image()
	var other: Image = CardDB.card_texture(CARD_ID, true).get_image()
	var generated: Image = CardDB.card_texture(0, true).get_image()
	var d_his := _img_diff(tex, his)
	var d_other := _img_diff(tex, other)
	var d_generated := _img_diff(tex, generated)
	var same_as_face := d_his >= 0.0 and d_his < 2.0
	var same_as_generated := d_generated >= 0.0 and d_generated < 2.0
	print("DESTROYBROKEN doomed=%d effect_card=%d break_texture=%s size=%s his_size=%s diff_his=%.3f diff_other=%.3f diff_generated=%.3f frames=%s hide=%s" % [
		doomed, presented, str(tex != null), str(tex.get_size() if tex != null else Vector2i.ZERO),
		str(his.get_size()), d_his, d_other, d_generated,
		str(effect.get("frames", -1)), str(effect.get("hide", []))])
	var active_frames := 0
	var hidden_frames := 0
	var nowhere := 0
	var first := ""
	for n in 200:
		_frame()
		var act: Dictionary = _viewer._visual.active
		var shattering: bool = str(act.get("mode", "")) == "destroy_effect" and act.get("break_texture", null) != null
		if shattering: active_frames += 1
		var on_field := _board_id(0, zone)
		var in_grave := -1
		for c in _viewer._hit_cards:
			if int(c["p"]) == 0 and int(c["loc"]) == DuelMem.LOC_GRAVE: in_grave = int(c["id"])
		if on_field != doomed and shattering: hidden_frames += 1
		if on_field != doomed and in_grave != doomed and not shattering:
			nowhere += 1
			if first == "": first = "frame %d field=%d grave=%d active=%s" % [n + 1, on_field, in_grave, str(act.get("mode", ""))]
		if n > 5 and act.is_empty() and _viewer._visual.pending.is_empty(): break
	print("DESTROYBROKEN shatter_frames=%d field_hidden_by_shatter=%d drawn_nowhere=%d first=%s" % [
		active_frames, hidden_frames, nowhere, first])
	# A vacuous arm is worse than no arm: if the effect never ran, the numbers above prove nothing.
	_check("DESTROYBROKEN the shatter actually ran, so the two checks below measure something", active_frames > 0,
		"the destroy_effect never became active")
	_check("DESTROYBROKEN the shatter draws HIS card, not the generated frame an unresolved id falls back to",
		same_as_face and not same_as_generated,
		"effect_card=%d same_as_his_card=%s same_as_generated=%s" % [presented, str(same_as_face), str(same_as_generated)])
	_check("DESTROYBROKEN while the field card is hidden by the shatter, the card is still drawn somewhere", nowhere == 0, first)
	# WITNESS: the two checks above are only worth something if a wrong id would show up in them.
	# Presented for the sentinel id 0, which is the "resolves to nothing" row, the shatter must come
	# out as the generated frame. If this line ever goes green-by-accident the arm above is blind.
	_viewer._visual.enqueue({"kind": "destroy_effect", "p": 0, "zone": zone, "card": 0}, _duel)
	var witness: Dictionary = {}
	if str(_viewer._visual.active.get("mode", "")) == "destroy_effect":
		witness = _viewer._visual.active
	elif not _viewer._visual.pending.is_empty() and str(_viewer._visual.pending[0].get("mode", "")) == "destroy_effect":
		witness = _viewer._visual.pending[0]
	var wtex: Texture2D = witness.get("break_texture", null)
	var w_generated := _img_diff(wtex, generated) >= 0.0 and _img_diff(wtex, generated) < 2.0
	var w_his := _img_diff(wtex, his) >= 0.0 and _img_diff(wtex, his) < 2.0
	print("DESTROYBROKEN WITNESS id0 break_texture=%s diff_generated=%.3f diff_his=%.3f" % [
		str(wtex != null), _img_diff(wtex, generated), _img_diff(wtex, his)])
	_check("DESTROYBROKEN WITNESS an id that resolves to nothing shatters as the generated frame, so the face check has teeth",
		wtex != null and w_generated and not w_his, "generated=%s his=%s" % [str(w_generated), str(w_his)])


## Mean absolute byte difference between a texture and an image, or -1 when either is missing or the
## sizes differ. Used instead of exact equality because CardDB.card_texture composes the face overlay
## per call, so two calls for the same card are not guaranteed to hand back the same bytes.
func _img_diff(texture: Texture2D, image: Image) -> float:
	if texture == null or image == null: return -1.0
	var a: Image = texture.get_image()
	if a == null or a.get_size() != image.get_size(): return -1.0
	a = a.duplicate() as Image
	a.convert(Image.FORMAT_RGBA8)
	var b: Image = image.duplicate() as Image
	b.convert(Image.FORMAT_RGBA8)
	var da := a.get_data()
	var db := b.get_data()
	if da.size() != db.size() or da.is_empty(): return -1.0
	var total := 0
	for k in da.size(): total += absi(da[k] - db[k])
	return float(total) / float(da.size())


## HANDBEHIND: the table's hand LAGGING memory, which replay_viewer.gd:740 names in its own words
## ("mientras un vuelo esta en el aire la mesa va por detras"): during a flight the table is behind
## memory. :1246 bounds the draw loop with _hand_counts[p], and :786 sets that from
## DuelCardTable.memory_hand, while :1251 indexes table.hand[p][i] with it. A table that lags memory
## therefore indexes past the end of its own array, once per frame, and Godot prints a SCRIPT ERROR
## from inside _redraw. This arm holds exactly that state and counts what the row draws.
func _hand_behind_arm() -> void:
	var pl0 := DuelMem.pl(0)
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 5)
	for i in 5:
		_duel.m.set_u16(pl0 + DuelMem.P_HAND + i * 4, _duel.f401ad0(int(HAND_IDS[i % 3])) & 0xfff)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	var full := _hand_drawn()
	# The table drops two cards that memory still holds: the flight-in-the-air state.
	var lagging: Array = _viewer._visual.table.hand[0]
	lagging.resize(3)
	_viewer._visual.table.hand[0] = lagging
	_viewer._hand_counts[0] = 5
	var drawn_min := 99
	var empty_frames := 0
	var wrong_face := 0
	var sample := []
	for n in 30:
		_frame()
		var drawn := _hand_drawn()
		if drawn.size() < drawn_min: drawn_min = drawn.size()
		if drawn.is_empty(): empty_frames += 1
		for k in drawn.size():
			if k < 3 and int(drawn[k]) != int(HAND_IDS[k]): wrong_face += 1
		if n < 4: sample.append(str(drawn))
	print("HANDBEHIND table=3 memory=5 full=%s drawn_min=%d empty_frames=%d wrong_face_cards=%d sample=%s" % [
		str(full), drawn_min, empty_frames, wrong_face, " | ".join(sample)])
	_check("HANDBEHIND a table that lags memory still draws every card it holds", drawn_min >= 3 and empty_frames == 0,
		"drawn_min=%d empty_frames=%d" % [drawn_min, empty_frames])
	_check("HANDBEHIND the cards it holds are drawn with their own faces", wrong_face == 0, "%d card(s) with the wrong face" % wrong_face)


## SPECIALFACE: the special summon, which is the other path a card reaches the field by. His report for
## this class was a card showing as another card. The face here is set in two places and neither reads
## the visual table: duel_basic_effects.gd:66 builds the white row-split flash from
## CardDB.card_texture(d.get("card", 0), true) and duel_presentation.gd:2258-2264 takes the object from
## the origin pile and then OVERWRITES its card with event["card"]. So the arm drives the port's own
## dictionary (duel_port_a.gd:685) and checks both: the flash is his card's art, and the zone draws his
## card and nothing else.
func _special_face_arm() -> void:
	var pl0 := DuelMem.pl(0)
	var revived := 2620
	var zone := 2
	_duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	# Two cards in the Graveyard with the revived one on top, and the destination zone empty.
	_duel.m.set_u8(pl0 + DuelMem.P_GRAVE_N, 2)
	_duel.m.set_u16(pl0 + DuelMem.P_GRAVE, _duel.f401ad0(CARD_ID) & 0xfff)
	_duel.m.set_u16(pl0 + DuelMem.P_GRAVE + 4, _duel.f401ad0(revived) & 0xfff)
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 20: _frame()
	# duel_port_a.gd:685: a = dst<<12 | face<<8 | defense<<9 | index<<4 | source loc. Face up, from GY.
	var a: int = (zone << 12) | 0x100 | (1 << 4) | DuelMem.LOC_GRAVE
	_viewer._visual.enqueue({"kind": "special_summon", "mode": "special", "p": 0, "card": revived,
		"from": DuelMem.LOC_GRAVE, "index": 1, "zone": zone, "a": a}, _duel)
	var flash_ok := false
	var flash_seen := false
	var wrong_zone := 0
	var first_wrong := ""
	var placed_at := -1
	var wrong_flash := 0
	var flash_checked := 0
	var his: Image = CardDB.card_texture(revived, true).get_image()
	var other: Image = CardDB.card_texture(CARD_ID, true).get_image()
	var generated: Image = CardDB.card_texture(0, true).get_image()
	for n in 400:
		_frame()
		var act: Dictionary = _viewer._visual.active
		if act.get("special_texture", null) != null:
			var d_his := _img_diff(act["special_texture"], his)
			if d_his >= 0.0:
				flash_checked += 1
				if d_his < 2.0: flash_ok = true
				elif _img_diff(act["special_texture"], other) >= 0.0 or _img_diff(act["special_texture"], generated) >= 0.0:
					wrong_flash += 1
			flash_seen = true
		var drawn := _board_id(0, zone)
		if drawn == revived and placed_at < 0: placed_at = n + 1
		if drawn >= 0 and drawn != revived:
			wrong_zone += 1
			if first_wrong == "": first_wrong = "frame %d zone=%d" % [n + 1, drawn]
		if n > 8 and act.is_empty() and _viewer._visual.pending.is_empty(): break
	print("SPECIALFACE revived=%d flash_seen=%s flash_is_his_card=%s flash_frames_checked=%d wrong_flash=%d placed_at_frame=%s wrong_zone_frames=%d first=%s" % [
		revived, str(flash_seen), str(flash_ok), flash_checked, wrong_flash, str(placed_at), wrong_zone, first_wrong])
	_check("SPECIALFACE the summon flash draws HIS card's art", flash_seen and flash_ok and wrong_flash == 0,
		"seen=%s his=%s wrong=%d" % [str(flash_seen), str(flash_ok), wrong_flash])
	_check("SPECIALFACE the special summon puts his card in the zone and never another card there",
		placed_at > 0 and wrong_zone == 0, "placed_at=%s wrong_zone_frames=%d %s" % [str(placed_at), wrong_zone, first_wrong])


## TURNFRAMES: his turn-transition complaint - the text jitters and the transition feels slow.
## WHAT THIS ARM CAN AND CANNOT SAY, because the second half decides whether it is worth having:
##   it CAN count the transition. A phase change by the OTHER player queues three things in order
##   (duel_presentation.gd:674-682): PortraitEffects next_turn (duel_portrait_effects.gd:154, "460c40:
##   counter 0..383, avance de ocho" = 48 frames), a 16-frame wait ("460bb0 ... 64 ticks"), then the
##   phase plate (:147, 32 frames, 40 in battle). The presentation clock runs at NativeClock.HZ = 30,
##   so a frame is 1/30 s and the derived total is 96 ticks = 3.2 s.
##   it CANNOT judge "slow": nothing in the repo records what the transition used to take, so the
##   only honest output is the number plus the fact that there is no baseline to compare it to.
##   it CANNOT judge the jitter at all: the banner and phase-name art (yugi/bust_up/nex_*, the phase
##   name images) is not in the data root this cell runs against, so _turn_banner and the plate's
##   _asset draw nothing. A check on how the text moves would be a check on nothing, so this arm
##   does not pretend to make one; it reports the absence instead.
func _turn_frames_arm() -> void:
	for n in 5: _frame()
	var art: bool = Assets.exists("yugi/duel/phase_name/nex_?_b1.png")
	print("TURNFRAMES banner_art_present=%s (the jitter half is unmeasurable without it)" % str(art))
	_viewer._visual._phase_player = 0
	_viewer._visual.enqueue({"kind": "phase", "p": 1, "phase": 1}, _duel)
	var order: Array = []
	var current := ""
	var run := 0
	var declared := -1
	var total := 0
	var overlay_steps := 0
	for n in 600:
		_frame()
		var act: Dictionary = _viewer._visual.active
		var mode := str(act.get("mode", ""))
		if mode != current:
			if current != "": order.append("%s:%d/%d" % [current, run, declared])
			current = mode
			run = 0
			declared = int(act.get("frames", -1))
		if mode != "": run += 1
		for o in _viewer._visual.overlays:
			if str(o["event"].get("mode", "")) == "phase_native": overlay_steps += 1
		total += 1
		if n > 10 and act.is_empty() and _viewer._visual.pending.is_empty() and _viewer._visual.overlays.is_empty(): break
	if current != "": order.append("%s:%d/%d" % [current, run, declared])
	# Steps at 1/60 against a 30 Hz clock: two steps per native tick, so steps/2 is the tick count.
	# The plate does not stop when its gate opens: duel_presentation.gd:700 keeps its native lifetime
	# (32 frames, 40 in battle) as an OVERLAY while d["frames"] = 16 is only the wait. So the piece the
	# player sees lasts twice as long as the piece that blocks the queue, and counting only the active
	# window understates the transition.
	print("TURNFRAMES total_steps=%d visible_seconds=%.2f plate_overlay_steps=%d order(mode:steps/declared_frames)=%s" % [
		total, float(total) / 60.0, overlay_steps, " ".join(order)])
	_check("TURNFRAMES a phase change by the other seat runs the banner then the wait then the plate",
		order.size() >= 2 and String(order[0]).begins_with("next_turn") and String(order[1]).begins_with("wait"),
		" ".join(order))
	# 48 frames at 30 Hz is 96 steps of 1/60. The declared value is the native counter's length; the
	# step count is what the presentation actually spends, so a gate or a scale that stretches the
	# banner shows up as a step count that does not match 2 x declared.
	var banner_ok := false
	var banner_steps := 0
	for entry in order:
		var parts := String(entry).split(":")
		if parts.size() == 2 and parts[0] == "next_turn":
			var pair := parts[1].split("/")
			if pair.size() == 2:
				banner_steps = int(pair[0])
				banner_ok = int(pair[1]) == 48 and banner_steps >= 94 and banner_steps <= 97
	print("TURNFRAMES banner_steps=%d expected=%d" % [banner_steps, 96])
	_check("TURNFRAMES the banner spends two 60 Hz steps per native tick and not more", banner_ok,
		"banner_steps=%d" % banner_steps)
## TURNBANNERTEXT: does the banner's own art move the way the native counter says it should?
## The banner is a Polygon2D rebuilt every frame by _turn_banner (duel_portrait_effects.gd:513), so the
## two things a player can actually see are its trapezoid geometry and which phase-name image it carries.
## Both are exact functions of the native tick: counter = frame * 8 (duel_portrait_effects.gd:401), and
##   - for counter < 64 the width is native_cos((64 - counter) * 2) * size.x / 65536, i.e. it unfolds over
##     the first eight native ticks and then holds;
##   - from counter 64 to 320 the image cycles nex_?_b1 .. nex_?_b8, one digit every 16 counter units,
##     which is two native ticks, and the geometry stops changing.
## A digit skipped, a digit held for one tick instead of two, or a width that does not follow the cosine
## is what "the text jitters" can look like in the only form this rig can see it. The arm says nothing
## about how it looks on his device; it says whether the sequence the code describes is the sequence that
## reaches the screen.
## IDENTIFIED BY TEXTURE, not by child order: the banner is the Polygon2D whose texture is one of the eight
## phase-name digits. Nothing else in the presentation paints those, so no other polygon can be mistaken
## for it, and if the art is missing the arm says so instead of measuring a stranger.
var _digit_tex := {}
## Every texture the banner can paint: the plain nex_?_b of the unfold plus the eight digits.
var _banner_tex := {}
## The phase plate paints a DIFFERENT family: ?_<phase>_<color>, e.g. ?_st_b. It is identified the same way
## - by texture - so the arm never guesses which sprite is the plate.
var _plate_tex := {}

## Mirrors native_cos (duel_portrait_effects.gd:17) so the arm can state the expected geometry without
## depending on that script being loadable from a cell. If the native formula ever changes, this arm goes
## red and says which tick disagreed - which is the point of comparing against a re-derivation.
func _native_cos(angle: int) -> int:
	return int(cos((angle & 511) * PI / 256.0) * 65536.0)

## One walk through a phase change, sampling the banner polygon every 60 Hz frame.
## `double_advance` is the CONTROL: advancing the presentation twice per frame makes one native tick pass
## per frame instead of one per two frames, so every check below that counts frames per tick has to break.
func _banner_walk(double_advance: bool) -> Array:
	var out: Array = []
	_viewer._visual._phase_player = 0
	_viewer._visual.enqueue({"kind": "phase", "p": 1, "phase": 1}, _duel)
	var seen := false
	var quiet := 0
	for n in 400:
		_frame()
		if double_advance: _frame()
		var digit := 0
		var width := -1
		var height := -1
		var matches := 0
		var alpha := -1.0
		# The newest matching node wins: the presentation may still hold the previous frame's, and taking
		# the first child would report whichever one the tree happened to list first.
		for child in _viewer._visual.get_children():
			if child is Polygon2D:
				var poly: PackedVector2Array = child.polygon
				if poly.size() == 4 and child.texture != null and _digit_tex.has(child.texture):
					matches += 1
					digit = int(_digit_tex[child.texture])
					width = int(round(absf(poly[1].x - poly[0].x))) + 1
					height = int(round(absf(poly[2].y - poly[1].y))) + 1
			elif child is Sprite2D and child.texture != null and _plate_tex.has(child.texture):
				alpha = child.modulate.a
		out.append({"d": digit, "w": width, "h": height, "n": matches, "a": alpha})
		if digit > 0 or alpha >= 0.0:
			seen = true
			quiet = 0
		elif seen:
			quiet += 1
			if quiet > 70: break
	return out

## Runs of consecutive equal digits, as [[digit, frames], ...].
func _digit_runs(walk: Array) -> Array:
	var runs: Array = []
	for e in walk:
		var d := int(e["d"])
		if d == 0: continue
		if runs.is_empty() or int(runs[-1][0]) != d: runs.append([d, 1])
		else: runs[-1][1] = int(runs[-1][1]) + 1
	return runs

## The predicate the control has to break: digits 1..8 in order, the first seven each held for two native
## ticks (four 60 Hz frames, +/- one at the ends), and the width following the cosine for the unfold.
func _banner_predicate(walk: Array) -> Dictionary:
	var runs := _digit_runs(walk)
	var order_ok := runs.size() >= 8
	for i in range(mini(8, runs.size())):
		if int(runs[i][0]) != i + 1: order_ok = false
	var held := []
	for i in range(mini(7, runs.size())):
		held.append(int(runs[i][1]))
	var hold_ok := held.size() == 7
	for h in held:
		if int(h) < 3 or int(h) > 5: hold_ok = false
	return {"runs": runs, "order_ok": order_ok, "hold_ok": hold_ok, "held": held}

func _turn_banner_text_arm() -> void:
	var first: Texture2D = Assets.texture("yugi/duel/phase_name/nex_?_b1.png")
	if first == null:
		print("TURNBANNERTEXT banner_art_present=false, not measured")
		return
	var size: Vector2 = first.get_size()
	_digit_tex.clear()
	_banner_tex.clear()
	_plate_tex.clear()
	for ph in ["dr", "st", "m1", "ba", "m2", "en"]:
		for col in ["b", "r"]:
			var pt: Texture2D = Assets.texture("yugi/duel/phase_name/?_%s_%s.png" % [ph, col])
			if pt != null: _plate_tex[pt] = "%s_%s" % [ph, col]
	var base: Texture2D = Assets.texture("yugi/duel/phase_name/nex_?_b.png")
	if base != null: _banner_tex[base] = 0
	for d in range(1, 9):
		var t: Texture2D = Assets.texture("yugi/duel/phase_name/nex_?_b%d.png" % d)
		if t != null:
			_digit_tex[t] = d
			_banner_tex[t] = d
	print("TURNBANNERTEXT banner_art_present=true digits=%d base=%s plates=%d size=%s" % [_digit_tex.size(), str(base != null), _plate_tex.size(), str(size)])
	var walk := _banner_walk(false)
	var runs := _digit_runs(walk)
	var max_n := 0
	for e in walk: max_n = maxi(max_n, int(e.get("n", 0)))
	print("TURNBANNERTEXT frames=%d digits_seen=%d max_polygons_in_one_frame=%d runs=%s" % [walk.size(), runs.size(), max_n, str(runs)])
	# WHAT THE WALK ACTUALLY SHOWS, and it is not the unfold. The first frame that carries a banner
	# polygon is already at full width on digit 1: the frames where counter < 64 (the trapezoid opening,
	# _turn_banner's native_cos((64 - counter) * 2)) are never rendered on this path, so this arm cannot
	# judge them and does not pretend to. What it can judge is the part that is on screen for the whole
	# digit cycle: the geometry must not move while the image changes under it, because a width that
	# changed there is geometry moving under the text, which is one form the complaint could take.
	var first_banner := -1
	for f in range(walk.size()):
		if int(walk[f]["w"]) > 0:
			first_banner = f
			break
	var widths: Array = []
	for f in range(walk.size()):
		var w := int(walk[f]["w"])
		if w > 0 and int(walk[f]["d"]) > 0: widths.append(w)
	var wmin := 999999
	var wmax := -1
	for w in widths:
		wmin = mini(wmin, int(w))
		wmax = maxi(wmax, int(w))
	var hmin := 999999
	var hmax := -1
	for f in range(walk.size()):
		var h := int(walk[f]["h"])
		if h > 0 and int(walk[f]["d"]) > 0:
			hmin = mini(hmin, h)
			hmax = maxi(hmax, h)
	print("TURNBANNERTEXT first_banner_frame=%d unfold_frames_rendered=0 width_min=%d width_max=%d height_min=%d height_max=%d digit_frames=%d" % [
		first_banner, wmin, wmax, hmin, hmax, widths.size()])
	_check("TURNBANNERTEXT the banner's width does not move while the digits change under it", widths.size() > 0 and wmin == wmax,
		"width_min=%d width_max=%d" % [wmin, wmax])
	_check("TURNBANNERTEXT the banner's height stays the art's height while the digits change", hmin == hmax and hmin == int(size.y),
		"height_min=%d height_max=%d art=%d" % [hmin, hmax, int(size.y)])
	# The plate: its alpha ramps in, holds, then decays (duel_portrait_effects.gd:419-426). A correct run
	# changes it at most once per native tick, so no two consecutive 60 Hz frames may carry different alphas.
	var plate: Array = []
	for f in range(walk.size()):
		var a := float(walk[f]["a"])
		if a >= 0.0: plate.append(a)
	# THE PLATE IS REPORTED, NOT JUDGED, and the reason is in the numbers rather than in taste. Its alpha
	# ramps counter*3/255, holds at 1 and decays, and _asset marks it crossfade so _interpolate blends it
	# every frame; the sprite is rebuilt each frame, so a per-frame delta bound measures which of the
	# mirrored nodes the sampler happened to pick, not what the player sees. Measured here: it ramps from
	# 0.094 to about 0.66, steps to 1.0 when the hold branch takes over (by design, duel_portrait_effects
	# .gd:424-426), then decays to 0.049. A check on that would be a check on the sampler, so this arm
	# prints the sequence and claims nothing about it.
	var biggest := 0.0
	for i in range(1, plate.size()):
		var dd := absf(float(plate[i]) - float(plate[i - 1]))
		if dd > biggest: biggest = dd
	print("TURNBANNERTEXT plate frames=%d first=%.4f last=%.4f biggest_step=%.4f" % [
		plate.size(), float(plate[0]) if plate.size() > 0 else -1.0,
		float(plate[-1]) if plate.size() > 0 else -1.0, biggest])
	var p := _banner_predicate(walk)
	_check("TURNBANNERTEXT the digits run 1 to 8 in order, each held two native ticks", bool(p["order_ok"]) and bool(p["hold_ok"]),
		"runs=%s" % str(p["runs"]))
	# CONTROL: the same predicate on a walk that advances twice per frame has to fail, or the check above
	# is measuring nothing.
	var cw := _banner_walk(true)
	var cp := _banner_predicate(cw)
	var control_ok: bool = not (bool(cp["order_ok"]) and bool(cp["hold_ok"]))
	print("TURNBANNERTEXT CONTROL double_advance runs=%s order_ok=%s hold_ok=%s" % [str(cp["runs"]), str(cp["order_ok"]), str(cp["hold_ok"])])
	_check("TURNBANNERTEXT CONTROL the two-frames-per-tick check fails when the clock is advanced twice per frame", control_ok,
		"the same predicate held under a doubled clock")
## STUCKFLIGHT: the one shape that can keep a stale image on the board for good.
## `_resync_idle_field` returns early and RESETS `_field_mismatch_ticks` while `table.objects_busy()`
## is true (duel_presentation.gd:2103-2106), and `objects_busy()` counts every card with `moving` set
## in the field, the hand AND every pile flight (duel_card_table.gd:50-56). The cleaner that exists to
## break that state, `_clear_stuck_pile_flights` (:2036), runs before the busy return - but it only
## erases `inflight` entries for LOC_GRAVE and LOC_BANISH (:2041). A flight stuck on any other pile
## keeps `objects_busy()` true forever, the cleaner never touches it, and the field heal below the
## return never runs again. Three runs of the same removal: no stuck flight, one stuck on the
## Graveyard, one stuck on the Deck.
var _stuck_deck_board := 0


func _stuck_run(stuck_loc: int) -> int:
	var doomed := 2620
	var zone := 4
	for pl in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH, DuelMem.LOC_DECK, DuelMem.LOC_FUSION]:
		_viewer._visual.table.inflight[0].erase(pl)
	_duel.m.set_u16(DuelMem.zone(0, zone), _duel.f401ad0(doomed) & 0xfff)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0x02)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for n in 40: _frame()
	var drawn_before := _board_id(0, zone)
	if stuck_loc >= 0:
		_viewer._visual.table.place(0, stuck_loc, 0,
			{"card": doomed, "face": true, "defense": false, "owner": 0, "moving": true})
	var busy: bool = _viewer._visual.table.objects_busy()
	_duel.m.set_u16(DuelMem.zone(0, zone), 0)
	_duel.m.set_u8(DuelMem.zone(0, zone) + 6, 0)
	var healed := -1
	print("  STUCKFLIGHT begin stuck_loc=%d busy=%s" % [stuck_loc, str(busy)])
	for n in 120:
		_frame()
		if _board_id(0, zone) < 0 and healed < 0: healed = n + 1
	print("  STUCKFLIGHT stuck_loc=%d drawn_before=%d busy_after_place=%s healed_at=%s board_now=%d" % [
		stuck_loc, drawn_before, str(busy), str(healed), _board_id(0, zone)])
	if stuck_loc == DuelMem.LOC_DECK: _stuck_deck_board = _board_id(0, zone)
	return healed


func _stuck_flight_arm() -> void:
	var quiet := _stuck_run(-1)
	var grave := _stuck_run(DuelMem.LOC_GRAVE)
	var deck := _stuck_run(DuelMem.LOC_DECK)
	for pl in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH, DuelMem.LOC_DECK, DuelMem.LOC_FUSION]:
		_viewer._visual.table.inflight[0].erase(pl)
	print("STUCKFLIGHT quiet=%s grave=%s deck=%s (window 120 advances = 2s at 60fps)" % [
		str(quiet), str(grave), str(deck)])
	_check("STUCKFLIGHT a removal heals in the debounce window when nothing is stuck",
		quiet > 0 and quiet <= 95, "quiet=%s" % str(quiet))
	_check("STUCKFLIGHT a flight stuck on the Graveyard is cleared by the cleaner, so the removal still heals",
		grave > 0 and grave <= 95, "grave=%s" % str(grave))
	# RED without the fix in duel_presentation.gd: the cleaner used to cover only LOC_GRAVE and
	# LOC_BANISH, so a flight stuck on the Deck held objects_busy() true and this read -1 (never).
	_check("STUCKFLIGHT a flight stuck on the Deck no longer keeps the stale image on the board",
		deck > 0 and deck <= 95, "deck=%s (never healed in the window before the fix)" % str(deck))
	# The second half of the same fact: not only does the board heal, it is not still drawing the
	# card memory dropped when the window ends. Before the fix this printed 2620.
	_check("STUCKFLIGHT the card memory no longer holds is not still drawn at the end of the window",
		_stuck_deck_board < 0, "board still draws %d" % _stuck_deck_board)
## OVERLAYSURVIVE: every removal site for `overlays`, and whether an overlay can outlive its effect.
## An overlay that stays is a card that stays undrawn (OVERLAYHEAL), so the question is whether one
## can stay. duel_presentation.gd removes an overlay at :1576-1578 when its frame reaches
## event["native_lifetime"], and clears the list at :1247? - this arm tests the two shapes: a lifetime
## that expires, and an overlay whose event carries no lifetime at all.
func _overlay_survival_arm() -> void:
	_viewer._visual.overlays.clear()
	for n in 5: _frame()
	_viewer._visual.overlays.append({"event": {"mode": "banner", "frames": 8, "native_lifetime": 8}, "frame": 0})
	var expired_at := -1
	for n in 60:
		_frame()
		if _viewer._visual.overlays.is_empty() and expired_at < 0: expired_at = n + 1
	print("OVERLAYSURVIVE lifetime_8 removed_at=%s overlays_now=%d" % [str(expired_at), _viewer._visual.overlays.size()])
	_viewer._visual.overlays.clear()
	for n in 5: _frame()
	_viewer._visual.overlays.append({"event": {"mode": "banner", "frames": 8}, "frame": 0})
	var no_life_at := -1
	for n in 60:
		_frame()
		if _viewer._visual.overlays.is_empty() and no_life_at < 0: no_life_at = n + 1
	print("OVERLAYSURVIVE no_native_lifetime removed_at=%s overlays_now=%d (window 60 advances)" % [str(no_life_at), _viewer._visual.overlays.size()])
	_check("OVERLAYSURVIVE an overlay with a lifetime is removed when it expires", expired_at > 0, "expired_at=%s" % str(expired_at))
	_check("OVERLAYSURVIVE an overlay whose event has no native_lifetime does not stay for good", no_life_at > 0, "removed_at=%s, still held after 60 advances" % str(no_life_at))
	_viewer._visual.overlays.clear()


## CONTROLCHANGE: the sync_visuals call change_control's core arm now makes, at the level he
## experiences it - what the board DRAWS. Memory is moved the way the engine's own 0x83 moves it
## (the entry leaves p0z0 and lands in p1z0 keeping its face bit), because this cell drives the
## presentation directly and has no engine command pump: the move is written, not issued.
## LIMIT: this measures what the redraw request does to the drawn board after a control change's
## move, not change_control's own call sequence. The call sequence is measured in the harness, by
## zz_cc_sync_probe.json (event level). This arm is the pixel level of the same mechanism.
## The scene bridges duel.events into the presentation; here that bridge is done by hand, because
## nothing in this cell consumes duel.events.
func _control_change_arm() -> void:
	for face_up in [true, false]:
		var zone0 := DuelMem.zone(0, 0)
		var zone1 := DuelMem.zone(1, 0)
		_duel.m.set_u16(zone0, 0)
		_duel.m.set_u8(zone0 + 6, 0)
		_duel.m.set_u16(zone1, 0)
		_duel.m.set_u8(zone1 + 6, 0)
		_viewer._visual.table.sync_from_memory(_duel)
		_viewer._redraw()
		var entry: int = _duel.f401ad0(CARD_ID) & 0xfff
		_duel.m.set_u16(zone0, entry)
		_duel.m.set_u8(zone0 + 6, 0x02 if face_up else 0x00)
		_viewer._visual.table.sync_from_memory(_duel)
		_viewer._redraw()
		for n in 4: _frame()
		var before_ok: bool = _board_id(0, 0) == CARD_ID
		# THE MOVE: what f54d570's 0x83 does to memory, face bit carried.
		_duel.m.set_u16(zone1, entry)
		_duel.m.set_u8(zone1 + 6, 0x02 if face_up else 0x00)
		_duel.m.set_u16(zone0, 0)
		_duel.m.set_u8(zone0 + 6, 0)
		# NO REDRAW REQUEST: the board keeps drawing the side the card left. This is his symptom.
		var stale_frames := 0
		for n in 6:
			_frame()
			if _board_id(0, 0) == CARD_ID: stale_frames += 1
		var stale_shown: bool = _board_id(0, 0) == CARD_ID
		# THE REDRAW REQUEST the patch adds, delivered the way the scene delivers it.
		var from_ev: int = _duel.events.size()
		CustomDuelOps.sync_visuals(_duel)
		var delivered := 0
		for i in range(from_ev, _duel.events.size()):
			_viewer._visual.enqueue(_duel.events[i], _duel)
			delivered += 1
		for n in 10: _frame()
		var drawn_p1: int = _board_id(1, 0)
		var tz: Dictionary = _viewer._visual.table.field[1][0]
		var tface: bool = bool(tz.get("face", true)) if not tz.is_empty() else false
		var sprite_face := -1
		for card in _viewer._hit_cards:
			if int(card["p"]) == 1 and int(card["loc"]) == 0 and int(card["i"]) == 0:
				sprite_face = 1 if bool(card["known"]) else 0
		print("CONTROLCHANGE face_up=%s delivered=%d before_drawn=%s stale_frames=%d stale_after_move=%s p1 sprite=%d table=%d table_face=%s sprite_face=%d p0 sprite=%d" % [str(face_up), delivered, str(before_ok), stale_frames, str(stale_shown), drawn_p1, _table_id(1, 0), str(tface), sprite_face, _board_id(0, 0)])
		_check("CONTROLCHANGE the card is drawn on the side it was placed", before_ok, _line(0, 0))
		# stale_shown is the WITHOUT-redraw read and it is EXPECTED to be true: that is the stale image he
		# reported. The claim is about the state after the redraw request, read on the side it left.
		_check("CONTROLCHANGE after the redraw request the board stops drawing it on the side it left", _board_id(0, 0) == -1 and _table_id(0, 0) == -1, _line(0, 0))
		_check("CONTROLCHANGE after the redraw request the board draws it on the new side", drawn_p1 == CARD_ID and _table_id(1, 0) == CARD_ID, _line(1, 0))
		_check("CONTROLCHANGE the drawn face follows the face bit (face_up=%s)" % str(face_up), tface == face_up and sprite_face == (1 if face_up else 0), "table_face=%s sprite_face=%d" % [str(tface), sprite_face])
