extends Node
## Drawn-faces cell: what does the BOARD draw, against what the model holds?
##
## The pile cell compares table cells. This one compares the thing the screen shows: it drives the
## product's replay_viewer (the board) and, every frame, collects the card textures the viewer has
## actually drawn, maps each texture back to a card id, and asks whether any drawn face belongs to a
## card the model no longer holds anywhere. It also catches the "sprite is never freed" candidate: a
## sprite still holding the old card's texture after the effect ended.
##
## Two scenarios, one question:
##   gy_revive   Gravekeeper's Chief revives from the GY (move + special, native_base_visible).
##   deck_by_id  Apprentice Magician's replacement: zone 0 destroyed, B arrives in the same zone.
##
## Run: godot --headless --path game res://tests/drawn_faces/drawn_faces.tscn

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const Table := preload("res://scenes/duel/duel_card_table.gd")

const ZONE := 2
const FRAMES := 60
const VARIANTS := ["gy_revive", "deck_by_id", "place_then_detach"]

var duel: Duel
var viewer: Node2D
var pres: Node2D
var variant := ""
var _failures: Array = []
var _executed := 0
var _guards := 0


## Every arm states what it expects. A cell that only prints cannot fail.
func _assert(ok: bool, label: String) -> void:
	_guards += 1
	if not ok: _failures.append(label)

var face_ids: Array = []
var _zone_sprite_count := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		# Under --headless the viewer assigns no card textures: every frame reads "nothing drawn",
		# which is an empty green. Refuse rather than pass.
		print("REFUSED: this cell needs a renderer (run under xvfb-run); headless draws no card faces")
		get_tree().quit(2)
		return
	Assets.reindex()
	for id in range(2500, 2512): face_ids.append(id)
	face_ids.append(2855)
	for v in VARIANTS:
		variant = v
		_run(v)
	for f in _failures: print("FAIL %s" % f)
	print("CELLS declared=%d executed=%d failed=%d guards=%d" % [VARIANTS.size(), _executed, _failures.size(), _guards])
	get_tree().quit(1 if (not _failures.is_empty() or _guards == 0) else 0)


func _run(v: String) -> void:
	_executed += 1
	duel = _make_duel()
	viewer = VIEWER.new("joey", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	var missing := 0
	var first := -1
	var leftover := 0
	var zone_bad := 0
	var first_zone_bad := -1
	var drawn_seen := {}
	if v == "place_then_detach":
		# The row's own candidate: the replacement is placed in zone 0, then the DESTROY's detach for
		# the same zone arrives after it, so the zone stays marked. 120 frames.
		_put_zone(0, 2501)
		pres.reset(duel)
		_engine_kill_zone(0, 2501)          # model: A gone to the GY, B in zone 0
		pres.enqueue({"kind": "special", "p": 0, "zone": 0, "card": 2502, "flags": 2,
				"special_by_id": true, "native_base_visible": true, "cmd": 1}, duel)
		pres.enqueue({"kind": "field_detach", "p": 0, "zone": 0, "card": 2501}, duel)
	if v == "deck_by_id":
		_put_zone(0, 2501)
		pres.reset(duel)
		_engine_kill_zone(0, 2501)
		pres.enqueue({"kind": "move", "p": 0, "card": 2501, "from": 0 | (0 << 1), "to": 0 | (DuelMem.LOC_GRAVE << 1), "reason": 0}, duel)
		pres.enqueue({"kind": "special", "p": 0, "zone": 0, "card": 2502, "flags": 2,
				"special_by_id": true, "native_base_visible": true, "cmd": 1}, duel)
	elif v == "gy_revive":
		_give_gy()
		pres.reset(duel)
		_engine_take_gy(2, 2503)
		pres.enqueue({"kind": "move", "p": 0, "card": 2503,
				"from": 0 | (DuelMem.LOC_GRAVE << 1) | (2 << 5), "to": 0 | (ZONE << 1) | (1 << 15), "reason": 1, "cmd": 1}, duel)
		pres.enqueue({"kind": "special", "p": 0, "zone": ZONE, "card": 2503, "flags": 2,
				"native_base_visible": true, "cmd": 1}, duel)
	var frames := 120 if v == "place_then_detach" else FRAMES
	var max_ticks := 0
	for f in frames:
		pres.advance(1.0 / 30.0)
		max_ticks = maxi(max_ticks, int(pres._field_mismatch_ticks))
		viewer._redraw()
		var drawn: Array = []
		for tex in _drawn_textures():
			var cid := _texture_card(tex)
			if cid >= 0 and not drawn.has(cid): drawn.append(cid)
		_zone_sprite_count = 0
		_count_over(viewer, pres.zone(0, _zone()), func(v): return v)
		var zone_sprites := _zone_sprite_count
		var want := 1 if _model_zone_card() >= 0 else 0
		if f < 14 or zone_sprites != want:
			print("ZONE %s %03d sprites=%d want=%d drawn=%s" % [v, f, zone_sprites, want, str(drawn)])
		if zone_sprites != want:
			zone_bad += 1
			if first_zone_bad < 0: first_zone_bad = f
		for id in drawn:
			drawn_seen[id] = true
			if not _model_has(id):
				missing += 1
				if first < 0: first = f
				if f < 3 or f % 10 == 0:
					print("DRAWN %s %03d MISSING card=%d model=%s" % [v, f, id, _model_state()])
		if pres.active.is_empty() and pres.pending.is_empty() and drawn.size() > 0:
			for id in drawn:
				if not _model_has(id): leftover += 1
	print("DIAG %s sprites=%d textured=%d sample=%s" % [v, _count_nodes(viewer, true), _count_nodes(viewer, false), str(_sample(viewer))])
	print("CELL %s frames=%d drawn_missing=%d first=%d leftover_after_effect=%d zone_sprite_bad=%d first=%d drawn_cards=%s model=%s"
			% [v, frames, missing, first, leftover, zone_bad, first_zone_bad, str(drawn_seen.keys()), _model_state()])
	_assert(missing == 0, "%s drawn_missing=%d expected 0" % [v, missing])
	_assert(leftover == 0, "%s leftover_after_effect=%d expected 0" % [v, leftover])
	_assert(drawn_seen.size() > 0, "%s drew no card face at all (an empty green)" % v)
	if v == "place_then_detach":
		print("FINAL %s zone_sprite_holds_model=%s detached_has_zone=%s resync_max_ticks=%d zone=%d model=%d drawn=%s" % [v, str(_zone_holds_model()), str(pres.table.detached.has("0:0")), max_ticks, _zone_of_drawn(), _model_zone_card(), str(drawn_seen.keys())])
	viewer.queue_free()
	viewer = null
	pres = null


# --- what the board actually drew ---------------------------------------------------------

func _drawn_textures() -> Array:
	var out: Array = []
	_collect(viewer, out)
	return out


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if (c is Sprite2D or c is TextureRect) and c.texture != null:
			out.append(c.texture)
		_collect(c, out)


## Which card's face is this texture? Identity against the product's own lookup, not a hash.
func _texture_card(tex: Texture2D) -> int:
	for id in face_ids:
		if CardDB.card_texture(id) == tex: return id
	return -1


## Sprites over the measured zone that carry a known card face.
func _sprites_over_zone() -> int:
	var center: Vector2 = pres.zone(0, _zone())
	var n := 0
	_count_over(viewer, center, func(v): return v)
	return n


func _count_over(node: Node, center: Vector2, _f) -> int:
	for c in node.get_children():
		if (c is Sprite2D or c is TextureRect) and c.texture != null:
			if c is Node2D and (c as Node2D).global_position.distance_to(center) < 60.0 and _texture_card(c.texture) >= 0:
				_zone_sprite_count += 1
		_count_over(c, center, _f)
	return _zone_sprite_count


# --- what the model holds ----------------------------------------------------------------

func _model_has(id: int) -> bool:
	for p in 2:
		for z in 11:
			var o := Table.memory_zone(duel, p, z)
			if not o.is_empty() and int(o["card"]) == id: return true
		for loc in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH, DuelMem.LOC_DECK]:
			var pile := Table.memory_pile(duel, p, loc)
			if int(pile["count"]) > 0 and int(pile["top"]) == id: return true
	return false


func _count_nodes(n: Node, any_sprite: bool) -> int:
	var c := 0
	for ch in n.get_children():
		if any_sprite and (ch is Sprite2D or ch is TextureRect): c += 1
		c += _count_nodes(ch, any_sprite)
	return c


func _sample(n: Node) -> Array:
	var out: Array = []
	_walk_sample(n, out)
	return out


func _walk_sample(n: Node, out: Array) -> void:
	for ch in n.get_children():
		if out.size() < 8 and (ch is Sprite2D or ch is TextureRect):
			var t = ch.texture
			out.append("%s:%s" % [ch.get_class(), "null" if t == null else t.get_class()])
		_walk_sample(ch, out)


## Card ids whose face is drawn over the measured zone (no lambdas: GDScript captures by value).
func _zone_faces() -> Array:
	var out: Array = []
	_walk_zone(viewer, pres.zone(0, _zone()), out)
	return out


func _walk_zone(n: Node, center: Vector2, out: Array) -> void:
	for c in n.get_children():
		if (c is Sprite2D or c is TextureRect) and c.texture != null and c is Node2D:
			if (c as Node2D).global_position.distance_to(center) < 60.0:
				var id := _texture_card(c.texture)
				if id >= 0 and not out.has(id): out.append(id)
		_walk_zone(c, center, out)


func _zone_holds_model() -> bool:
	var want := _model_zone_card()
	return want >= 0 and _zone_faces().has(want)


func _zone_of_drawn() -> int:
	var f := _zone_faces()
	return -1 if f.is_empty() else int(f[0])


func _zone() -> int:
	return 0 if variant in ["deck_by_id", "place_then_detach"] else ZONE


func _model_zone_card() -> int:
	var o := Table.memory_zone(duel, 0, _zone())
	return -1 if o.is_empty() else int(o["card"])


func _model_state() -> String:
	var z: int = _zone()
	var o := Table.memory_zone(duel, 0, z)
	var pile := Table.memory_pile(duel, 0, DuelMem.LOC_GRAVE)
	return "zone=%d grave[count=%d top=%d]" % [-1 if o.is_empty() else int(o["card"]), int(pile["count"]), int(pile["top"])]


# --- model -------------------------------------------------------------------------------

func _make_duel() -> Duel:
	var tables := CardTables.new()
	tables.ids.resize(64)
	tables.int_ids.resize(4096)
	for i in 64: tables.ids[i] = 2500 + i
	return Duel.new(tables)


func _give_gy() -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	m.set_u8(base + DuelMem.P_GRAVE_N, 3)
	for i in 3: m.set_u32(base + DuelMem.P_GRAVE + i * 4, i + 1)


func _put_zone(z: int, card: int) -> void:
	var at := DuelMem.zone(0, z)
	duel.m.set_u16(at, card - 2500)
	duel.m.set_u16(at + 6, (duel.m.u16(at + 6) & 0xfffc) | 2)


func _engine_take_gy(slot: int, card: int) -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	var n := m.u8(base + DuelMem.P_GRAVE_N)
	var list: Array[int] = []
	for i in n: list.append(m.u16(base + DuelMem.P_GRAVE + i * 4) & 0xfff)
	list.remove_at(slot)
	m.set_u8(base + DuelMem.P_GRAVE_N, list.size())
	for i in list.size(): m.set_u32(base + DuelMem.P_GRAVE + i * 4, list[i])
	_put_zone(ZONE, card)


func _engine_kill_zone(z: int, card: int) -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	m.set_u16(DuelMem.zone(0, z), 0)
	m.set_u8(base + DuelMem.P_GRAVE_N, 1)
	m.set_u32(base + DuelMem.P_GRAVE, card - 2500)
	_put_zone(z, 2502)
