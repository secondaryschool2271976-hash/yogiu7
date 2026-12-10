extends Node
## GY pile ghost cell: does the presentation table still hold a card the model has already moved?
##
## The report (voice 44459994, Abdo.61): Tribute Summon Gravekeeper's Chief, Special Summon a
## Gravekeeper's monster from the GY. The summon works and the GY list is empty of it, but the GY
## PILE still draws the summoned card's image, and the card looks hidden then shown.
##
## What this cell does: builds the model (a DuelMem written in the order the product writes it) and
## drives the product's own DuelPresentation with the events CustomDuelOps actually emits for that
## summon. It then compares, every frame, the two things the report is about:
##   - the GY pile cell (table) against the GY pile in memory (model), and whether the board's own
##     rule (replay_viewer._redraw: `if grave.count > 0: draw grave.top`) would draw a card the
##     model no longer has there;
##   - the destination zone (table) against the zone in memory, and whether the effect hides it.
##
## It needs no engine data: the model is written here, the presentation is res://scenes/duel.
##
## Run: godot --headless --path game res://tests/gy_pile_ghost/gy_pile_ghost.tscn

const PRES := preload("res://scenes/duel/duel_presentation.gd")
const Table := preload("res://scenes/duel/duel_card_table.gd")

const ZONE := 2
const FRAMES := 60
## gy_revive: the events special_summon_from_pile emits now ("move" then "special").
## gy_revive_no_move: the same summon with only "special" - the stream the code emitted before the
##   "move" was added, and what any route that moves memory without a move event produces.
## gy_revive_hidden: "move" then "special" without native_base_visible (the zone object is hidden).
## deck_by_id: special_summon_by_id (Apprentice Magician's replacement): "move" of the destroyed card
##   to the GY, then "special" with special_by_id for the card that arrives in the same zone.
## gy_revive_no_move_stuck: no "move" (a route that moves memory silently) AND the GY pile left with
##   an inflight entry nobody clears - the two conditions together, which is the only way this ghost
##   can still happen on the code we ship, because the follower skips a pile that is inflight.
## gy_revive_no_move_stuck_idle: the same, run past the 90-tick idle resync, to see the backstop
##   repair it. 200 frames.
const VARIANTS := ["gy_revive", "gy_revive_no_move", "gy_revive_hidden", "deck_by_id",
		"gy_revive_no_move_stuck", "gy_revive_no_move_stuck_idle"]

var duel: Duel
var pres: Node2D
var variant := ""
var _failures: Array = []
var _executed := 0
var _guards := 0


## Every arm states what it expects. A cell that only prints cannot fail.
func _assert(ok: bool, label: String) -> void:
	_guards += 1
	if not ok: _failures.append(label)



func _ready() -> void:
	for v in VARIANTS:
		variant = v
		_run(v)
	for f in _failures: print("FAIL %s" % f)
	print("CELLS declared=%d executed=%d failed=%d guards=%d" % [VARIANTS.size(), _executed, _failures.size(), _guards])
	get_tree().quit(1 if (not _failures.is_empty() or _guards == 0) else 0)


func _run(v: String) -> void:
	_executed += 1
	duel = _make_duel()
	pres = PRES.new("joey", false)
	add_child(pres)
	var pile_wrong := 0
	var zone_other := 0
	var zone_blank := 0
	var zone_hidden := 0
	var first_pile_wrong := -1
	var first_zone_wrong := -1
	if v == "deck_by_id":
		# Zone 0 holds card A (2501); it is destroyed and B (2502) is summoned into the same zone.
		_put_zone(0, 2501)
		pres.reset(duel)
		_engine_kill_zone(0, 2501)
		_enqueue_move_to_gy(0, 2501)
		pres.enqueue({"kind": "special", "p": 0, "zone": 0, "card": 2502, "flags": 2,
				"special_by_id": true, "native_base_visible": true, "cmd": 1}, duel)
	else:
		_give_gy()
		pres.reset(duel)
		_engine_take_gy(2, 2503)
		if not v.begins_with("gy_revive_no_move"):
			_enqueue_move_from_gy(2, 2503)
		var special := {"kind": "special", "p": 0, "zone": ZONE, "card": 2503, "flags": 2, "cmd": 1}
		if v != "gy_revive_hidden":
			special["native_base_visible"] = true
		pres.enqueue(special, duel)
		if v.begins_with("gy_revive_no_move_stuck"):
			# _follow_piles() skips a pile while inflight[pp][loc] is set; nothing in this cell clears it.
			pres.table.inflight[0][DuelMem.LOC_GRAVE] = {"obj": "stuck"}
	var frames := FRAMES
	if v.ends_with("_idle"):
		frames = 200
	for f in frames:
		pres.advance(1.0 / 30.0)
		if _pile_draws_missing_card():
			pile_wrong += 1
			if first_pile_wrong < 0: first_pile_wrong = f
		if _zone_other_card_here():
			zone_other += 1
			if first_zone_wrong < 0: first_zone_wrong = f
		elif _zone_blank_here():
			zone_blank += 1
		if _zone_hidden_here():
			zone_hidden += 1
		if f < 3 or f % 15 == 0:
			_frame_line(f)
	print("CELL %s frames=%d pile_draws_missing=%d first=%d zone_other_card=%d first=%d zone_blank=%d zone_hidden=%d final_pile[%s] final_zone[%s]"
			% [v, frames, pile_wrong, first_pile_wrong, zone_other, first_zone_wrong, zone_blank, zone_hidden,
			_table_pile(), _table_zone()])
	if v == "gy_revive_no_move_stuck" or v == "gy_revive_no_move_stuck_idle":
		# A known defect, asserted as it is: with no move and an orphaned inflight entry the pile keeps
		# the card until the effect ends. If this number changes, the bound changed and the row must know.
		_assert(pile_wrong == 41, "%s pile_draws_missing=%d expected 41 (the measured bound)" % [v, pile_wrong])
	else:
		_assert(pile_wrong == 0, "%s pile_draws_missing=%d expected 0" % [v, pile_wrong])
	_assert(zone_other == 0, "%s zone_other_card=%d expected 0" % [v, zone_other])
	pres.queue_free()
	pres = null


# --- model ---------------------------------------------------------------------------------

func _make_duel() -> Duel:
	var tables := CardTables.new()
	tables.ids.resize(64)
	tables.int_ids.resize(4096)
	for i in 64:
		tables.ids[i] = 2500 + i
	return Duel.new(tables)


func _give_gy() -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	m.set_u8(base + DuelMem.P_GRAVE_N, 3)
	for i in 3:
		m.set_u32(base + DuelMem.P_GRAVE + i * 4, i + 1)


func _put_zone(z: int, card: int) -> void:
	var at := DuelMem.zone(0, z)
	duel.m.set_u16(at, card - 2500)
	duel.m.set_u16(at + 6, (duel.m.u16(at + 6) & 0xfffc) | 2)


## f570790 (remove the entry from the GY list, the rest shifts down) then f568610 (into the zone).
func _engine_take_gy(slot: int, card: int) -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	var n := m.u8(base + DuelMem.P_GRAVE_N)
	var list: Array[int] = []
	for i in n:
		list.append(m.u16(base + DuelMem.P_GRAVE + i * 4) & 0xfff)
	list.remove_at(slot)
	m.set_u8(base + DuelMem.P_GRAVE_N, list.size())
	for i in list.size():
		m.set_u32(base + DuelMem.P_GRAVE + i * 4, list[i])
	_put_zone(ZONE, card)


## A destroyed monster leaves its zone and lands in the GY, then the replacement is written in.
func _engine_kill_zone(z: int, card: int) -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	m.set_u16(DuelMem.zone(0, z), 0)
	m.set_u8(base + DuelMem.P_GRAVE_N, 1)
	m.set_u32(base + DuelMem.P_GRAVE, card - 2500)
	_put_zone(z, 2502)


# --- events, with the words CustomDuelOps uses ----------------------------------------------

func _enqueue_move_from_gy(slot: int, card: int) -> void:
	pres.enqueue({"kind": "move", "p": 0, "card": card,
			"from": 0 | (DuelMem.LOC_GRAVE << 1) | (slot << 5),
			"to": 0 | (ZONE << 1) | (1 << 15), "reason": 1, "cmd": 1}, duel)


func _enqueue_move_to_gy(z: int, card: int) -> void:
	pres.enqueue({"kind": "move", "p": 0, "card": card,
			"from": 0 | (z << 1), "to": 0 | (DuelMem.LOC_GRAVE << 1), "reason": 0, "cmd": 1}, duel)


# --- reads ---------------------------------------------------------------------------------

func _table_pile() -> String:
	var p: Dictionary = pres.table.piles[0][DuelMem.LOC_GRAVE]
	return "count=%d top=%d" % [int(p["count"]), int(p["top"])]


func _model_pile() -> Dictionary:
	return Table.memory_pile(duel, 0, DuelMem.LOC_GRAVE)


## The board draws the GY pile whenever count > 0, with `top` as the image.
func _pile_draws_missing_card() -> bool:
	var t: Dictionary = pres.table.piles[0][DuelMem.LOC_GRAVE]
	if int(t["count"]) <= 0: return false
	var held := false
	var m := _model_pile()
	if int(m["top"]) == int(t["top"]) and int(m["count"]) > 0: held = true
	return not held


func _zone_of(z: int) -> int:
	var o: Dictionary = pres.table.field[0][z]
	return -1 if o.is_empty() else int(o["card"])


func _model_zone_of(z: int) -> int:
	var o := Table.memory_zone(duel, 0, z)
	return -1 if o.is_empty() else int(o["card"])


## A different card's face in a zone whose model holds something else: the one outcome the ruling
## calls a defect (a blank zone while an animation owns it is cosmetic).
func _zone_other_card_here() -> bool:
	var z := _measured_zone()
	var t := _zone_of(z)
	var m := _model_zone_of(z)
	return t >= 0 and m >= 0 and t != m


func _zone_blank_here() -> bool:
	var z := _measured_zone()
	return _zone_of(z) < 0 and _model_zone_of(z) >= 0


func _measured_zone() -> int:
	return 0 if variant == "deck_by_id" else ZONE


func _zone_hidden_here() -> bool:
	var hide: Array = pres.active.get("hide", [])
	if hide.is_empty(): return false
	var center: Vector2 = pres.zone(0, ZONE if variant != "deck_by_id" else 0)
	return center in hide


func _table_zone() -> String:
	var z := 0 if variant == "deck_by_id" else ZONE
	return "card=%d" % _zone_of(z) if _zone_of(z) >= 0 else "-"


func _frame_line(f: int) -> void:
	var m := _model_pile()
	print("FRAME %s %03d model_pile[count=%d top=%d] table_pile[%s] model_zone=%d table_zone=%d hidden=%s mode=%s pending=%d"
			% [variant, f, int(m["count"]), int(m["top"]), _table_pile(), _model_zone_of(ZONE if variant != "deck_by_id" else 0),
			_zone_of(ZONE if variant != "deck_by_id" else 0), str(_zone_hidden_here()), str(pres.active.get("mode", "")),
			pres.pending.size()])
