extends Node
## detach_gate: does a `field_detach` clear the zone BY INDEX, or only the card it names?
##
## The branch at duel_presentation.gd:643 clears the zone when no queued move claims the detached
## object. It wrote `table.field[p][zone] = {}` without looking at which card was standing there, so a
## detach that arrives AFTER a replacement was placed in the same zone deletes the replacement, and
## the zone draws nothing until the replacement's own land.
##
## A  the defect order: a special summon places 2502, the detach for the old 2501 arrives behind it.
##    On 78cd8414: table empty from the enqueue, first drawn face at sample 39 of 45.
##    With the gate: table holds 2502 from the enqueue, first drawn face at sample 0.
## B  the control order (detach, then special): green on both trees.
## C  a detach whose card IS in the zone with no move behind it must still clear the zone, which is
##    the branch's whole purpose. Green on both trees, and it keeps the gate honest.
##
## Run: xvfb-run -a <godot> --path game res://tests/drawn_faces/detach_gate.tscn -- --data=<data root>
const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const SAMPLES := 45
const ZONE := 0
const OLD := 2501
const NEW := 2502

var duel: Duel
var viewer: Node2D
var pres: Node2D
var _fails := 0
var _guards := 0


func _assert(ok: bool, label: String) -> void:
	_guards += 1
	if not ok:
		_fails += 1
		print("FAIL %s" % label)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("REFUSED: needs a renderer (headless draws no card faces)")
		get_tree().quit(2)
		return
	Assets.reindex()
	var tables := CardTables.new()
	tables.ids.resize(64)
	tables.int_ids.resize(4096)
	for i in 64: tables.ids[i] = 2500 + i
	duel = Duel.new(tables)
	viewer = VIEWER.new("joey", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	_arm_a()
	_arm_b()
	_arm_c()
	print("DETACH GATE guards=%d failed=%d" % [_guards, _fails])
	# Read the printed `failed=` count, not the process exit code: an autoload's update probe quits
	# after this scene and the process exits 0 even when this cell is red (measured, twice).
	get_tree().quit(1 if _fails > 0 else 0)


## Memory: the zone holds `card`, and OLD sits in the graveyard (a detach names a card that left).
func _memory_zone(card: int) -> void:
	var at := DuelMem.zone(0, ZONE)
	duel.m.set_u16(at, 0 if card < 0 else card - 2500)
	duel.m.set_u16(at + 6, (duel.m.u16(at + 6) & 0xfffc) | (2 if card >= 0 else 0))
	var base := DuelMem.pl(0)
	duel.m.set_u8(base + DuelMem.P_GRAVE_N, 1)
	duel.m.set_u32(base + DuelMem.P_GRAVE, OLD - 2500)


func _special() -> Dictionary:
	return {"kind": "special", "p": 0, "zone": ZONE, "card": NEW, "flags": 2,
		"special_by_id": true, "native_base_visible": true, "cmd": 1}


func _detach() -> Dictionary:
	return {"kind": "field_detach", "p": 0, "zone": ZONE, "card": OLD}


func _table_card() -> int:
	var obj: Dictionary = pres.table.field[0][ZONE]
	return -1 if obj.is_empty() else int(obj.get("card", -1))


func _run(name: String) -> Array:
	var first_face := -1
	var empty := 0
	var zc: Vector2 = pres.zone(0, ZONE)
	for f in SAMPLES:
		pres.advance(1.0 / 30.0)
		viewer._redraw()
		var faces: Array = []
		_faces(viewer, zc, faces)
		if not faces.is_empty() and first_face < 0: first_face = f
		if _table_card() < 0: empty += 1
	print("ARM %s first_face=%d empty_table=%d/%d key_left=%s" % [name, first_face, empty, SAMPLES,
		str(pres._field_detached.has("0:0"))])
	return [first_face, empty]


func _arm_a() -> void:
	_memory_zone(NEW)
	pres.reset(duel)
	pres.enqueue(_special(), duel)
	pres.enqueue(_detach(), duel)
	var kept := _table_card()
	print("A after enqueue: table card %d (want %d)" % [kept, NEW])
	var r := _run("A_special_then_detach")
	_assert(kept == NEW, "A the detach wiped the replacement the summon had placed (table card %d)" % kept)
	_assert(int(r[0]) == 0, "A the card is drawn from the first sample (first_face %d)" % int(r[0]))


func _arm_b() -> void:
	_memory_zone(NEW)
	pres.reset(duel)
	pres.enqueue(_detach(), duel)
	pres.enqueue(_special(), duel)
	var kept := _table_card()
	var r := _run("B_detach_then_special")
	_assert(kept == NEW, "B control: table card %d" % kept)
	_assert(int(r[0]) == 0, "B control: first_face %d" % int(r[0]))


func _arm_c() -> void:
	_memory_zone(-1)          # the card already left memory; only the board still shows it
	pres.reset(duel)
	pres.table.place(0, ZONE, 0, {"card": OLD, "face": true, "defense": false, "owner": 0})
	var placed := _table_card()
	pres.enqueue(_detach(), duel)
	var kept := _table_card()
	var r := _run("C_detach_only_zone_holds_it")
	_assert(placed == OLD, "C fixture: the zone holds %d before the detach (got %d)" % [OLD, placed])
	_assert(kept < 0, "C a detach whose card IS in the zone still clears it (table card %d)" % kept)
	_assert(int(r[0]) < 0, "C nothing is drawn after that clear (first_face %d)" % int(r[0]))


func _faces(n: Node, c: Vector2, out: Array) -> void:
	for ch in n.get_children():
		if (ch is Sprite2D or ch is TextureRect) and ch is Node2D and ch.texture != null:
			if (ch as Node2D).global_position.distance_to(c) < 60.0:
				for cid in [OLD, NEW]:
					if CardDB.card_texture(cid) == ch.texture or CardDB.card_texture(cid, true) == ch.texture:
						out.append(cid)
		_faces(ch, c, out)
