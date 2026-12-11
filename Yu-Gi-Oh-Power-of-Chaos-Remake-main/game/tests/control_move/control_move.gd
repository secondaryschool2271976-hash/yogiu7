extends Node
## Stolen-monster cell: does the presentation table keep a card on the side the model moved it off?
##
## The report (telegram 52891283 + video 52891284, live online duel): the theft card destroys a
## monster; when it returns to the opponent the monster comes back FACE-DOWN and its image detaches
## and stays on the reporter's own field.
##
## What this cell does: builds the model (DuelMem) the way CustomDuelOps.change_control writes it -
## the source index retired, the destination zone written with the face and position bits - and drives
## the product's DuelPresentation with the words change_control and the Joey adapter emit for that
## move. It then compares, every frame, both zones against memory:
##   - stuck: a zone still holding a card the model has moved off it (his image left on the field),
##   - key: whether table.detached (the 0x78 gate) still holds the zone after the effect ended,
##   - face: the table object's face flag against the model's (his "comes back face-down").
##
## Run: godot --headless --path game res://tests/control_move/control_move.tscn

const PRES := preload("res://scenes/duel/duel_presentation.gd")
const Table := preload("res://scenes/duel/duel_card_table.gd")

const ZONE := 2
const FRAMES := 90
const A := 2501

## steal_return: both legs of the theft - p0 zone 2 to p1 zone 2, then back at the end phase.
## steal_return_detached: the same with the 0x78 shape in front of each leg (the source index
##   retired before its object moves), which is what plants table.detached.
const VARIANTS := ["steal_return", "steal_return_detached", "detach_no_move", "detach_then_late_move", "detach_key_other_side"]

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

var _returned := false


func _ready() -> void:
	for v in VARIANTS:
		variant = v
		_run(v)
	for f in _failures: print("FAIL %s" % f)
	print("CELLS declared=%d executed=%d failed=%d guards=%d" % [VARIANTS.size(), _executed, _failures.size(), _guards])
	get_tree().quit(1 if (not _failures.is_empty() or _guards == 0) else 0)


func _run(v: String) -> void:
	_executed += 1
	_returned = false
	duel = _make_duel()
	pres = PRES.new("joey", false)
	add_child(pres)
	# The monster is on p0's field, face up, attack.
	_put_zone(0, ZONE, A, true)
	pres.reset(duel)
	var stuck := 0
	var first_stuck := -1
	var face_bad := 0
	var key_frames := 0
	var key0 := 0
	var key1 := 0
	var stuck_after_effect := 0
	if v == "detach_key_other_side":
		# The adapter builds the detach key from the DESTINATION player and the move key from the
		# SOURCE player. Here they differ: the detach names p1 zone 2, the object is in p0 zone 2.
		pres.enqueue({"kind": "field_detach", "p": 1, "zone": ZONE, "card": A}, duel)
		_engine_move_zone(0, ZONE, 1, ZONE, A, true)
		_enqueue_move(0, ZONE, 1, ZONE, A, true)
		for f in FRAMES:
			pres.advance(1.0 / 30.0)
			if _stuck_here(): stuck += 1
			if first_stuck < 0 and _stuck_here(): first_stuck = f
			if pres.table.detached.has("%d:%d" % [0, ZONE]): key0 += 1
			if pres.table.detached.has("%d:%d" % [1, ZONE]): key1 += 1
			if pres.active.is_empty() and pres.pending.is_empty() and _stuck_here(): stuck_after_effect += 1
		print("CELL %s frames=%d stuck=%d first=%d stuck_after_effect=%d key_p0=%d key_p1=%d final[p0=%d p1=%d key0=%s key1=%s]" % [v, FRAMES, stuck, first_stuck, stuck_after_effect, key0, key1, _zone_of(0, ZONE), _zone_of(1, ZONE), str(pres.table.detached.has("0:2")), str(pres.table.detached.has("1:2"))])
		# The negative this arm exists for: a detach key built from the destination player does NOT
		# survive, because place() erases the destination zone the detach named.
		_assert(stuck == 0, "%s stuck=%d expected 0" % [v, stuck])
		_assert(key0 == 0 and key1 == 0, "%s stale keys p0=%d p1=%d expected 0/0" % [v, key0, key1])
		pres.queue_free()
		pres = null
		return
	if v == "detach_no_move" or v == "detach_then_late_move":
		# The online shape: his client gets the index retired (0x78) and the model moved, but no
		# move event ever arrives for the object that is still drawn in the zone.
		pres.enqueue({"kind": "field_detach", "p": 0, "zone": ZONE, "card": A}, duel)
		_engine_move_zone(0, ZONE, 1, ZONE, A, true)
		for f in FRAMES * 8:
			if v == "detach_then_late_move" and f == 0:
				# The product's order: change_control queues the move in the same call that writes the
				# 0x78 detach (custom_duel_ops.gd:4429 then :4431), so the move is already in the queue
				# when the detach is handled. The old arm queued it at frame 10, which is a sequence
				# the product cannot make; what takes time here is the flight, not the gate.
				_enqueue_move(0, ZONE, 1, ZONE, A, true)
			pres.advance(1.0 / 30.0)
			if _stuck_here(): stuck += 1
			if first_stuck < 0 and _stuck_here(): first_stuck = f
			if _face_bad_here(): face_bad += 1
			if pres.table.detached.has("%d:%d" % [0, ZONE]): key_frames += 1
			if pres.active.is_empty() and pres.pending.is_empty() and _stuck_here(): stuck_after_effect += 1
			if f < 3 or f % 60 == 0:
				print("FRAME %s %03d p0=%d/%d p1=%d/%d key0=%s mode=%s ticks=%d"
						% [v, f, _zone_of(0, ZONE), _model_zone_of(0, ZONE), _zone_of(1, ZONE), _model_zone_of(1, ZONE),
						str(pres.table.detached.has("%d:%d" % [0, ZONE])), str(pres.active.get("mode", "")),
						int(pres._field_mismatch_ticks)])
		print("CELL %s frames=%d stuck=%d first=%d stuck_after_effect=%d face_bad=%d key0_frames=%d final[p0=%d p1=%d key0=%s]"
				% [v, FRAMES * 8, stuck, first_stuck, stuck_after_effect, face_bad, key_frames,
				_zone_of(0, ZONE), _zone_of(1, ZONE), str(pres.table.detached.has("%d:%d" % [0, ZONE]))])
		# Both detach arms asserted here, before the return: below it the block that used to hold
		# these assertions is unreachable, so the two arms that carry the row measured and never
		# failed. MEASURED BEFORE the detach gate learned to look at the queue: 89 of 720 for
		# detach_no_move and 10 of 720 for the late arm, which enqueued its move ten frames after the
		# detach - a sequence the product cannot make, since change_control queues both together.
		# MEASURED NOW: 0 and 0. Asserted at 0, so keeping the gate when nothing is queued for the
		# object fails this arm (verified: 89 against 0 on that tree).
		_assert(stuck == 0, "%s stuck=%d expected 0 (was 89 before the queue check)" % [v, stuck])
		_assert(face_bad == 0, "%s face_bad=%d expected 0" % [v, face_bad])
		pres.queue_free()
		pres = null
		return
	# Leg 1: the steal. p0 zone 2 -> p1 zone 2.
	if v == "steal_return_detached":
		pres.enqueue({"kind": "field_detach", "p": 0, "zone": ZONE, "card": A}, duel)
	_engine_move_zone(0, ZONE, 1, ZONE, A, true)
	_enqueue_move(0, ZONE, 1, ZONE, A, true)
	for f in FRAMES:
		pres.advance(1.0 / 30.0)
		if _stuck_here():
			stuck += 1
			if first_stuck < 0: first_stuck = f
		if _face_bad_here(): face_bad += 1
		if pres.table.detached.has("%d:%d" % [0, ZONE]): key_frames += 1
		if pres.active.is_empty() and pres.pending.is_empty() and _stuck_here():
			stuck_after_effect += 1
		if f < 3 or f % 15 == 0:
			print("FRAME %s %03d p0=%d/%d p1=%d/%d key0=%s key1=%s mode=%s"
					% [v, f, _zone_of(0, ZONE), _model_zone_of(0, ZONE), _zone_of(1, ZONE), _model_zone_of(1, ZONE),
					str(pres.table.detached.has("%d:%d" % [0, ZONE])), str(pres.table.detached.has("%d:%d" % [1, ZONE])),
					str(pres.active.get("mode", ""))])
		# The return leg starts once the steal's animation is done.
		if f == 40 and not _returned:
			_returned = true
			if v == "steal_return_detached":
				pres.enqueue({"kind": "field_detach", "p": 1, "zone": ZONE, "card": A}, duel)
			_engine_move_zone(1, ZONE, 0, ZONE, A, true)
			_enqueue_move(1, ZONE, 0, ZONE, A, true)
	print("CELL %s frames=%d stuck=%d first=%d stuck_after_effect=%d face_bad=%d key0_frames=%d final[p0=%d p1=%d key0=%s]"
			% [v, FRAMES, stuck, first_stuck, stuck_after_effect, face_bad, key_frames,
			_zone_of(0, ZONE), _zone_of(1, ZONE), str(pres.table.detached.has("%d:%d" % [0, ZONE]))])
	_assert(stuck <= 10, "%s stuck=%d expected <=10" % [v, stuck])
	_assert(face_bad == 0, "%s face_bad=%d expected 0" % [v, face_bad])
	pres.queue_free()
	pres = null



# --- model, written the way change_control writes it ---------------------------------------

func _make_duel() -> Duel:
	var tables := CardTables.new()
	tables.ids.resize(64)
	tables.int_ids.resize(4096)
	for i in 64:
		tables.ids[i] = 2500 + i
	return Duel.new(tables)


func _put_zone(p: int, z: int, card: int, face: bool) -> void:
	var at := DuelMem.zone(p, z)
	duel.m.set_u16(at, card - 2500)
	duel.m.set_u16(at + 6, (duel.m.u16(at + 6) & 0xfffc) | 2)
	if face: duel.m.set_u16(at + 6, duel.m.u16(at + 6) | 0x1)


## f570790 (retire the source) then f568610 (write the destination), as change_control does.
func _engine_move_zone(fp: int, fz: int, tp: int, tz: int, card: int, face: bool) -> void:
	duel.m.set_u16(DuelMem.zone(fp, fz), 0)
	_put_zone(tp, tz, card, face)


func _enqueue_move(fp: int, fz: int, tp: int, tz: int, card: int, face: bool) -> void:
	pres.enqueue({"kind": "move", "p": fp, "card": card,
			"from": (fp & 1) | ((fz & 0xf) << 1),
			"to": (tp & 1) | ((tz & 0xf) << 1) | ((1 if face else 0) << 15),
			"reason": 0}, duel)


# --- reads ---------------------------------------------------------------------------------

func _zone_of(p: int, z: int) -> int:
	var o: Dictionary = pres.table.field[p][z]
	return -1 if o.is_empty() else int(o["card"])


func _model_zone_of(p: int, z: int) -> int:
	var o := Table.memory_zone(duel, p, z)
	return -1 if o.is_empty() else int(o["card"])


## A zone drawing a card the model has moved off it: his image left behind on his own field.
func _stuck_here() -> bool:
	for p in 2:
		var t := _zone_of(p, ZONE)
		if t < 0: continue
		if _model_zone_of(p, ZONE) != t: return true
	return false


## The table object's face flag against the model's: his "comes back face-down".
func _face_bad_here() -> bool:
	for p in 2:
		var o: Dictionary = pres.table.field[p][ZONE]
		if o.is_empty(): continue
		var mem := Table.memory_zone(duel, p, ZONE)
		if mem.is_empty(): continue
		if bool(o.get("face", false)) != bool(mem.get("face", false)): return true
	return false
