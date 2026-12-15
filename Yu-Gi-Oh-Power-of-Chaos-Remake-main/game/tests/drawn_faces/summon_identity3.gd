extends Node
const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const DT := 1.0 / 60.0
var duel: Duel
var viewer: Node2D
var pres: Node2D
var cands: Array = []


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _filler() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in 40: out.append(1255)
	return out


func _card_of(tex) -> int:
	if tex == null: return -1
	for cid in cands:
		if CardDB.card_texture(cid) == tex or CardDB.card_texture(cid, true) == tex: return cid
	return -2


func _sprites(z: int) -> Array:
	var c: Vector2 = pres.zone(0, z)
	var out: Array = []
	for ch in viewer._board.get_children():
		if ch is Sprite2D and ch.position.distance_to(c) < 60.0:
			out.append(ch)
	return out


func _drawn(z: int) -> int:
	var found := -1
	for ch in _sprites(z):
		if ch.visible and ch.texture != null:
			var id := _card_of(ch.texture)
			if id >= 0: found = id
	return found


func _sprite_state(z: int) -> String:
	var ss := _sprites(z)
	if ss.is_empty(): return "none"
	var ch = ss[0]
	return "n=%d vis=%s tex=%s" % [ss.size(), str(ch.visible), str(_card_of(ch.texture))]


func _mem(z: int) -> int:
	var o: Dictionary = DuelCardTable.memory_zone(duel, 0, z)
	return -1 if o.is_empty() else int(o.get("card", -1))


func _count_tex(n: Node, cid: int) -> int:
	var n2 := 0
	if n is Sprite2D and n.visible and n.texture != null and _card_of(n.texture) == cid:
		n2 += 1
	for ch in n.get_children():
		n2 += _count_tex(ch, cid)
	return n2


func _all_drawn(n: Node, out: Array) -> void:
	if n is Sprite2D and n.visible and n.texture != null:
		var id := _card_of(n.texture)
		if id == -2:
			out.append("UNK:%s@%s" % [str(n.texture.resource_path).get_file(), str(n.position.round())])
		else:
			out.append("%s@%s" % [str(id), str(n.position.round())])
	for ch in n.get_children():
		_all_drawn(ch, out)


func _tabkeys(z: int) -> String:
	var t: Dictionary = pres.table.field[0][z]
	if t.is_empty(): return "empty"
	var ks := []
	for k in t.keys(): ks.append(str(k))
	ks.sort()
	return "keys=%s moving=%s" % [",".join(ks), str(t.has("moving"))]


func _tab(z: int) -> int:
	var t: Dictionary = pres.table.field[0][z]
	return -1 if t.is_empty() else int(t.get("card", -1))


func _pump() -> void:
	viewer._collect_visual_events()
	pres.advance(DT)
	viewer._redraw()


func _line(tag: String, f: int, z: int) -> void:
	var anywhere := _count_tex(viewer, 1504)
	var hidden: bool = pres.hides(pres.zone(0, z))
	var av: Dictionary = pres.active
	var ainfo := "mode=%s frame=%s frames=%s hide=%d center=%s" % [str(av.get("mode", "-")), str(av.get("frame", "-")),
		str(av.get("frames", "-")), (av.get("hide", []) as Array).size(), str(av.get("center", "-"))]
	var ov := []
	for o in pres.overlays:
		var e: Dictionary = o.get("event", {})
		ov.append("%s/hide=%s" % [str(e.get("mode", "?")), str(e.get("hide", []))])
	var allv: Array = []
	_all_drawn(viewer, allv)
	print("%s f=%02d zone%d mem=%d tab=%d drawn=%d sprite[%s] hides=%s %s tex_1504_in_viewer=%d pending=%d\n    ONSCREEN %s" % [
		tag, f, z, _mem(z), _tab(z), _drawn(z), _sprite_state(z), str(hidden), ainfo, anywhere,
		pres.pending.size(), str(allv)])
	print("    OVERLAYS n=%d %s" % [pres.overlays.size(), str(ov)])


func _watch(tag: String, z: int, frames: int) -> void:
	var blank := 0
	var first_blank := -1
	var wrong := 0
	var ghost := 0
	for f in frames:
		_pump()
		var m := _mem(z)
		var d := _drawn(z)
		if m >= 0 and d < 0:
			blank += 1
			if first_blank < 0: first_blank = f
		if m >= 0 and d >= 0 and d != m: wrong += 1
		if m < 0 and d >= 0: ghost += 1
		if f < 30: _line(tag, f, z)
	print("%s TALLY blank=%d first_blank=%d wrong=%d ghost=%d of %d frames, zone%d final mem=%d tab=%d drawn=%d" % [
		tag, blank, first_blank, wrong, ghost, frames, z, _mem(z), _tab(z), _drawn(z)])


func _ready() -> void:
	var data := _arg("data")
	duel = Duel.create(data, "yugi")
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	viewer = VIEWER.new("yugi", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	pres.reset(duel)
	for cid in [1255, 1254, 1256, 2521, 2522, 1504]:
		cands.append(cid)
	for i in 3: _pump()
	var arm := _arg("arm", "a")
	# ONE ARM PER RUN, fresh duel each time: ARM A's special summon leaves the presentation active with a
	# pending event, and ARM B run after it in the same duel never drained (drained x60, zone still full).
	# Cross-arm contamination, not a product result.
	if arm == "a":
		var za: int = CustomDuelOps.special_summon_by_id(duel, 0, 1254)
		print("ARM A summon 1254 -> zone=%d (control: empty zone)" % za)
		_watch("ARM A", za, 40)
		get_tree().quit(0)
		return
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, int(duel.cards.index_of(1255)) & 0xfff)
	duel.f5422b0(0, 0, tmp, 0, 1)
	duel.m.set_u32(tmp, int(duel.cards.index_of(1256)) & 0xfff)
	duel.f5422b0(0, 1, tmp, 0, 1)
	for i in 3: _pump()
	print("ARM B setup zone0 mem=%d tab=%d | zone1 mem=%d tab=%d drawn=%d" % [_mem(0), _tab(0), _mem(1), _tab(1), _drawn(1)])
	var ok: bool = CustomDuelOps.destroy_zone(duel, 0, 1)
	var drained := 0
	while drained < 60 and (_mem(1) >= 0 or _tab(1) >= 0 or duel.m.u16(DuelMem.QUEUE_COUNT) != 0 or duel.is_running()):
		duel.exec_commands()
		_pump()
		drained += 1
	for i in 3: _pump()
	print("ARM B destroyed (returned %s) drained x%d: zone1 mem=%d tab=%d drawn=%d sprite[%s]" % [
		str(ok), drained, _mem(1), _tab(1), _drawn(1), _sprite_state(1)])
	if _mem(1) >= 0:
		print("ARM B INVALID: zone 1 still holds %d" % _mem(1))
		get_tree().quit(2)
		return
	var zb: int = CustomDuelOps.special_summon_by_id(duel, 0, 1504)
	print("ARM B summon 1504 -> zone=%d (must be 1)" % zb)
	if zb != 1:
		print("ARM B INVALID: refill landed in zone %d" % zb)
		get_tree().quit(2)
		return
	_watch("ARM B", zb, 60)
	get_tree().quit(0)
