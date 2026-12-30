extends Node
## zz_special_arrival_cell: A BY-ID SPECIAL SUMMON MUST ARRIVE, NOT STAND IN ITS ZONE UNDER THE EFFECT.
##
## THE DEFECT (305e796e): a special summon through CustomDuelOps.special_summon_by_id drew the card standing in its
## zone from the first frame, with the summon effect playing over an already-placed card. The producer passed
## native_base_visible: true; the fix drops it there and stops the presentation clearing the zone hide for the
## special_by_id block, so the card arrives out of the effect - hidden for the first frames, visible from frame 7
## (the commit's own numbers: before first_visible_frame=0 hidden_frames=0, after first_visible_frame=7
## hidden_frames=7).
##
## WHY IT EXISTS: that evidence came from the animation lane's own rig and names no cell in this tree, so the
## property has never been re-runnable here.
##
## WHAT IT PRINTS:
##   ARM A native_base_visible=false first_visible_frame=7 hidden_frames=7 event_frames=N
##   ARM B native_base_visible=true  first_visible_frame=1  (the PRE-FIX shape, kept as the cell's own control)
## Red on a tree with 305e796e reverted: arm A shows the resting card drawn from frame 1.
##
## WHAT THIS CELL DOES NOT MEASURE: the commit's "first_visible_frame=7, hidden_frames=7" is the EFFECT's own
## drawing of the card (duel_basic_effects), not the standing zone object this cell reads. So the arm below proves
## the half the fix's comment states - no resting card under the effect - and says nothing about when the effect
## itself starts drawing the card. That half has no re-runnable arm here yet and is not claimed.
##
## Run:
##   xvfb-run -a <godot> --path game res://tests/zz_special_arrival_cell.tscn -- --data=<shipped_data>

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const DuelGeometry := preload("res://scenes/duel/duel_geometry.gd")

var data_dir := "/tmp/shipped_data"
var game := "yugi"
var duel: Duel
var viewer: Node2D
var pres: Node2D
var vp: SubViewport
var _fails := 0
var _checks := 0

var monster_id := 0
var other_id := 0


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _check(label: String, ok: bool, extra := "") -> void:
	_checks += 1
	if not ok: _fails += 1
	print("  %s %s%s" % ["OK  " if ok else "FAIL", label, ("" if extra == "" else "  [" + extra + "]")])


func _name(id: int) -> String:
	var row: Dictionary = CardDB.by_id(id)
	if row.is_empty(): return "?"
	return str((row.get("names", {}) as Dictionary).get("eng", "?"))


func _ready() -> void:
	_run.call_deferred()


## Cards come from the loaded table, never from a hardcoded guess.
func _pick_cards() -> void:
	var monsters: Array[int] = []
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id <= 0: continue
		var row: Dictionary = CardDB.by_id(id)
		if row.is_empty(): continue
		if str(row.get("category", "")) == "monster": monsters.append(id)
		if monsters.size() >= 4: break
	if monsters.is_empty():
		print("REFUSED: no monster row in the table")
		get_tree().quit(2)
		return
	monster_id = monsters[0]
	other_id = monsters[1] if monsters.size() > 1 else monsters[0]
	print("PICK monster=%d(%s) other=%d(%s)" % [monster_id, _name(monster_id), other_id, _name(other_id)])
	_check("two distinct monster rows are in the table", monster_id > 0 and other_id > 0 and monster_id != other_id)


func _build_board() -> void:
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		for id in [monster_id, other_id, monster_id, other_id, monster_id]:
			main.append(id)
		while main.size() < 40:
			main.append(other_id)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_normal(decks, 0, 1234)
	var warnings := duel.apply_scenario({
		"hands": [[], []],
		"field": [[{"zone": 0, "card": monster_id, "c": 0}], []],
		"grave": [[], []],
		"lp": [8000, 8000],
	})
	for w in warnings: print("SCENARIO WARNING %s" % w)
	var placed_at := -1
	for i in 400:
		duel.frame()
		if i > 10 and not duel.is_running() and duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and CustomDuelOps.zone_id(duel, 0, 0) == monster_id:
			placed_at = i
			break
	print("BOARD placed_at=%d zone0=%d grave_n=%d" % [placed_at, CustomDuelOps.zone_id(duel, 0, 0), _grave_count(0)])
	_check("zone 0 holds the monster", CustomDuelOps.zone_id(duel, 0, 0) == monster_id)
	_check("the grave starts empty", _grave_count(0) == 0)


## The pile-arrival list and its reader were added BY the fix: on a tree without it neither exists, and the cell
## must report that as the property failing rather than crash on the missing member.
func _arrivals() -> int:
	if pres != null and pres.has_method("pile_arrivals"):
		return int(pres.pile_arrivals(0, DuelMem.LOC_GRAVE))
	return 0


func _clear_arrivals() -> void:
	if pres != null and pres.get("_pending_arrivals") != null:
		pres._pending_arrivals.clear()


func _grave_count(p: int) -> int:
	return int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_GRAVE_N))


func _build_presentation() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	viewer = VIEWER.new(game, "replay")
	viewer._duel = duel
	vp.add_child(viewer)
	viewer._setup_presentation(true)
	pres = viewer._visual
	pres.reset(duel)
	duel.events.clear()



func _run() -> void:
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
	await _arm_special("A", false)
	await _arm_special("B", true)
	print("== SPECIAL ARRIVAL %s checks=%d failed=%d" % [game, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)

## ARM: the by-id special summon (305e796e). Before the fix the producer passed native_base_visible: true, so the
## card was drawn standing in its zone from the first frame while the summon effect played over it. The fix drops
## the flag and the presentation no longer clears the zone hide for the special_by_id block, so the card arrives
## OUT of the effect: hidden for the first frames, visible from frame 7 (the commit's own numbers).
## Producer shape, from custom_duel_ops.gd special_summon_by_id: _present(duel, "special", {"p":..,"zone":..,
## "card":..,"flags":..,"special_by_id": true}) - with native_base_visible absent in the fixed shape.
func _zone_pos(z: int) -> Vector2:
	return DuelGeometry.zone(0, z, game)


func _zone_drawn(card: int, z: int) -> bool:
	if pres.hides(_zone_pos(z)): return false
	var row: Array = pres.table.field[0]
	if z < row.size() and row[z] is Dictionary and int((row[z] as Dictionary).get("card", -1)) == card:
		return true
	if not pres.active.is_empty() and str(pres.active.get("kind", "")) == "special" and int(pres.active.get("card", -1)) == card:
		return true
	return false


func _arm_special(tag: String, native_base_visible: bool) -> void:
	pres.active = {}
	pres.pending.clear()
	pres.overlays.clear()
	_clear_arrivals()
	var ev := {"kind": "special", "p": 0, "zone": 0, "card": monster_id, "flags": 0, "special_by_id": true}
	if native_base_visible: ev["native_base_visible"] = true
	pres.enqueue(ev, duel)
	var first_visible := -1
	var hidden := 0
	var seen := 0
	for f in 60:
		duel.frame()
		viewer._advance_visual(1.0 / 60.0)
		await get_tree().process_frame
		var drawn := _zone_drawn(monster_id, 0)
		if drawn and first_visible < 0: first_visible = f + 1
		if not drawn: hidden += 1
		if not pres.active.is_empty() or not pres.pending.is_empty(): seen += 1
		if pres.active.is_empty() and pres.pending.is_empty() and f > 4: break
	print("ARM %s native_base_visible=%s first_visible_frame=%d hidden_frames=%d event_frames=%d" % [
		tag, str(native_base_visible), first_visible, hidden, seen])
	if tag == "A":
		# What the fix states, in its own words at duel_presentation.gd:2626-2638: the object is placed so the zone
		# has something to hand over to, but the hide is NOT cleared - "the resting card must not be drawn
		# underneath it". So the standing zone object must be drawn on NO frame while the effect runs.
		_check("A the resting card is never drawn under the special effect", first_visible < 0, str(first_visible))
	elif tag == "B":
		_check("B the PRE-FIX shape (native_base_visible) draws the card from frame 0 - the arm can see the defect", first_visible == 1, str(first_visible))
