extends Node
## act_shot: draw one activation ("card_effect") on a real board and measure what the frame shows.
##  - mode=faces: save the textures the draw path can pick for a card id (card face, mini, fallback).
##  - mode=play:  a monster sits in p0 zone 2; the activation is presented once; every frame is captured.
##  - mode=twice: the same activation presented twice, to see whether the second one replays.
##  - mode=storm: the same activation presented every frame (what an engine loop looks like downstream).
##  - mode=op1e:  the engine op 0x1e (highlight_card) is issued, to see what the engine itself presents.
const Geometry = preload("res://scenes/duel/duel_geometry.gd")
const BasicEffects = preload("res://scenes/duel/duel_basic_effects.gd")

var data_dir := "/tmp/data"
var out_dir := "/tmp/act"
var game := "yugi"
var mode := "play"
var cid := 2500
var frames := 200
var present_cid := 0
var arm := "custom"
var duel: Duel
var pres: Node2D
var vp: SubViewport
var _viewer: Node2D
var _ev := 0
var _base: Image
var _crop := Rect2()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="): data_dir = a.substr(7)
		elif a.begins_with("--out="): out_dir = a.substr(6)
		elif a.begins_with("--game="): game = a.substr(7)
		elif a.begins_with("--mode="): mode = a.substr(7)
		elif a.begins_with("--cid="): cid = int(a.substr(6))
		elif a.begins_with("--frames="): frames = int(a.substr(9))
		elif a.begins_with("--present_cid="): present_cid = int(a.substr(14))
		elif a.begins_with("--arm="): arm = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Paths.data_dir = data_dir
	Assets.reindex()
	if mode == "hold":
		await _hold()
		get_tree().quit(0)
		return
	if mode == "sweep":
		_sweep()
		get_tree().quit(0)
		return
	if mode == "cpu":
		await _cpu_trace()
		get_tree().quit(0)
		return
	if mode == "faces":
		_dump_faces()
		get_tree().quit(0)
		return
	await _run()
	get_tree().quit(0)

func _save(tex: Texture2D, name: String) -> void:
	if tex == null:
		print("FACESAVE %s null" % name)
		return
	var img: Image = tex.get_image()
	if img == null:
		print("FACESAVE %s unreadable" % name)
		return
	img.save_png(out_dir.path_join(name + ".png"))
	print("FACESAVE %s %s" % [name, str(img.get_size())])

func _dump_faces() -> void:
	print("FACEDUMP cid=%d in_carddb=%s" % [cid, str(not CardDB.by_id(cid).is_empty())])
	_save(CardDB.card_texture(cid, false), "face_%d" % cid)
	_save(CardDB.card_texture(cid, true), "mini_%d" % cid)
	_save(CardDB._fallback_face_texture({}, false), "fallback_empty_full")
	_save(CardDB._fallback_face_texture({}, true), "fallback_empty_mini")
	var card: Dictionary = CardDB.by_id(cid)
	if not card.is_empty():
		_save(CardDB._fallback_face_texture(card, false), "fallback_%d_full" % cid)
	print("FACEDUMP unknown60000 in_carddb=%s" % str(not CardDB.by_id(60000).is_empty()))

func _make_world() -> void:
	duel = Duel.create(data_dir, game)
	duel.apply_scenario({
		"hands": [[40, 81, 2694, 40], []],
		"field": [[{"zone": 2, "card": cid, "c": 0}], []],
		"grave": [[], []],
		"lp": [6800, 8000],
	})
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		if p == 0:
			for id in [40, 81, 2694, 40]:
				main.append(id)
		while main.size() < 40:
			main.append(2500)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([2694])})
	duel.start_normal(decks, 0, 1234)
	for i in 500:
		duel.frame()
		if i > 20 and not duel.is_running() and duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and duel.m.u8(0xa16180) >= 2:
			break
	var zz := []
	for z in 5:
		zz.append(CustomDuelOps.zone_id(duel, 0, z))
	print("ACTZONES p0=%s hand=%d lp=%d" % [str(zz), duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N), duel.m.u16(DuelMem.pl(0))])

func _run() -> void:
	await _make_world()
	var placed := -1
	for w in 600:
		if CustomDuelOps.zone_id(duel, 0, 2) == cid:
			placed = w
			break
		duel.frame()
	print("ACTWARM placed_at=%d zone2=%d" % [placed, CustomDuelOps.zone_id(duel, 0, 2)])
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	_viewer = preload("res://scenes/duel/replay_viewer.gd").new(game, "replay")
	_viewer._duel = duel
	vp.add_child(_viewer)
	if _viewer._visual == null: _viewer._setup_presentation()
	pres = _viewer._visual
	pres.reset(duel)
	_ev = 0
	duel.events.clear()
	for i in 20:
		pres.advance(1.0 / 30.0)
		await RenderingServer.frame_post_draw
	var whole: Image = vp.get_texture().get_image()
	var c2: Vector2 = Geometry.zone(0, 2, game)
	_crop = Rect2(c2 - Vector2(60, 84), Vector2(120, 168))
	_base = whole.get_region(Rect2i(_crop))
	_base.save_png(out_dir.path_join("base.png"))
	print("ACTBASE zone2=%s crop=%s" % [str(pres.table.field[0][2]), str(_crop)])
	var presented := 0
	for f in range(frames):
		if mode == "phantom" and f == 0:
			# THE PHANTOM CELL. arm=custom calls the REAL producer (the first statement of
			# CustomCardEffects._resolve_chain_link_inner presents the activation) and reads back what it sent;
			# arm=native sends the shape duel_port_a.gd:740 sends, which is the control. Both go through the same
			# consumer the duel scene uses, so the two lines differ only in the fields the producer chose.
			var before := duel.events.size()
			if arm == "custom":
				CustomCardEffects.resolve_chain_link(duel, 0, cid, 0, 2)
			else:
				_present_activation()
			presented += 1
			for i in range(before, duel.events.size()):
				if str(duel.events[i].get("kind", "")) == "card_effect":
					_phantom_report(arm, duel.events[i])
		if mode == "play" and f == 0:
			_present_activation()
			presented += 1
		if mode == "twice" and f in [0, 1]:
			_present_activation()
			presented += 1
		if mode == "storm":
			_present_activation()
			presented += 1
		if mode == "op1e" and f == 0:
			var ix: int = duel.cards.index_of(cid)
			duel.issue(0x1e, ix & 0xffff, 0, 0)
			print("ACTISSUE op1e index=%d" % ix)
		var new_events := []
		while _ev < duel.events.size():
			var e: Dictionary = duel.events[_ev]
			_ev += 1
			var kind := str(e.get("kind", ""))
			new_events.append(kind)
			var data: Dictionary = e.duplicate(true)
			data.erase("kind")
			pres.enqueue(data.merged({"kind": kind}, true), duel)
		if not pres.busy():
			duel.frame()
		pres.advance(1.0 / 30.0)
		await RenderingServer.frame_post_draw
		_viewer._redraw()
		await RenderingServer.frame_post_draw
		var whole2: Image = vp.get_texture().get_image()
		var img: Image = whole2.get_region(Rect2i(_crop))
		var lum := _mean(img)
		var ink := _ink(img, _base)
		print("ACT f=%d mode=%s eff_frame=%d pending=%d new=%d lum=%.1f ink=%d zone=%s" % [
			f, str(pres.active.get("mode", "none")), pres.frame, pres.pending.size(), new_events.size(),
			lum, ink, str(pres.table.field[0][2].get("card", -1))])
		if f % 3 == 0 or f > frames - 4:
			img.save_png(out_dir.path_join("act_%03d.png" % f))
		if f in [0, 8, 16, 20, 24, 32, 40, 60, 100, 140, 180]:
			whole2.save_png(out_dir.path_join("full_%03d.png" % f))
	print("ACTDONE presented=%d" % presented)

func _hold() -> void:
	duel = Duel.create(data_dir, game)
	var decks: Array[Dictionary] = []
	for p2 in 2:
		var main := PackedInt32Array()
		for id in [40, 81, 2694, 40, 474, 474]:
			main.append(id)
		while main.size() < 40:
			main.append(2500)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([2694])})
	duel.start_normal(decks, 0, 1234)
	for w in 30:
		duel.frame()
	duel.apply_scenario({
		"hands": [[40, 81, 2694, 40], [40, 81, 2694, 40]],
		"field": [[{"zone": 2, "card": cid, "c": 0}], []],
		"grave": [[474, 474], [474, 474]],
		"lp": [6800, 8000],
	})
	print("HOLDSETUP gy1=%d" % duel.m.u8(DuelMem.pl(1) + 5))
	var last_fc := -1
	var last_fe := -1
	var effs := []
	for f in range(frames):
		duel.m.set_u16(0xa16178, 1)
		var fc: int = duel.m.u8(0xa133fc)
		var fe: int = duel.m.u8(0xa133fe)
		if fc != last_fc or fe != last_fe:
			print("HOLDPHASE f=%d 0xa133fc=%d 0xa133fe=%d turn=%d" % [f, fc, fe, duel.m.u8(0xa133f2) & 1])
			last_fc = fc
			last_fe = fe
		while _ev < duel.events.size():
			var e: Dictionary = duel.events[_ev]
			_ev += 1
			if str(e.get("kind", "")) == "card_effect":
				print("HOLDEFF f=%d card=%s loc=%s c=%s" % [f, str(e.get("card", -1)), str(e.get("loc", -1)), str(e.get("c", -1))])
				effs.append(f)
		duel.frame()
	print("HOLDDONE frames=%d effects=%d ticks=%s" % [frames, effs.size(), str(effs)])

func _sweep() -> void:
	var d: Duel = Duel.create(data_dir, game)
	var seen := {}
	var no_art: Array = []
	var no_row: Array = []
	var n := 0
	for ix in range(0, 0x1000):
		var id: int = d.f401a70(ix)
		if id == 0 or id == 0xffff or seen.has(id):
			continue
		seen[id] = ix
		n += 1
		var card: Dictionary = CardDB.by_id(id)
		if card.is_empty():
			no_row.append(id)
			continue
		var found := false
		for key in ["image", "arab_image"]:
			var nm := str(card.get(key, ""))
			if nm == "" or nm == "<null>":
				continue
			if Assets.exists("common/card/" + nm) or Assets.exists("common/mini/" + nm):
				found = true
		if not found:
			no_art.append(id)
	print("SWEEP game=%s engine_ids=%d no_row=%d no_art=%d no_row_list=%s" % [game, n, no_row.size(), no_art.size(), str(no_row)])
	var small := []
	for id in range(0, 41):
		var c3: Dictionary = CardDB.by_id(id)
		small.append("%d:%s" % [id, "row" if not c3.is_empty() else "NOROW"])
	print("SWEEPSMALL %s" % str(small))
	print("SWEEPNOART n=%d first60=%s" % [no_art.size(), str(no_art.slice(0, 60))])
	for id in no_art:
		var c2: Dictionary = CardDB.by_id(id)
		print("SWEEPDETAIL id=%d names=%s atk=%s def=%s image=%s" % [id, str(c2.get("names", "")), str(c2.get("atk", "")), str(c2.get("defense", "")), str(c2.get("image", ""))])

func _cpu_trace() -> void:
	await _make_world()
	var seen := {}
	var last := {}
	for f in range(frames):
		while _ev < duel.events.size():
			var e: Dictionary = duel.events[_ev]
			_ev += 1
			if str(e.get("kind", "")) == "card_effect":
				var c := int(e.get("card", -1))
				var ix: int = duel.cards.index_of(c)
				var known := not CardDB.by_id(c).is_empty()
				var gap := f - int(last.get(c, -100000))
				last[c] = f
				seen[c] = int(seen.get(c, 0)) + 1
				print("CPUEFF f=%d card=%d known=%s index=%d loc=%s c=%s gap=%d" % [f, c, str(known), ix, str(e.get("loc", "")), str(e.get("c", "")), gap])
		duel.frame()
	print("CPUDONE frames=%d events=%d running=%s queue=%d" % [frames, duel.events.size(), str(duel.is_running()), duel.m.u16(DuelMem.QUEUE_COUNT)])
	for c in seen:
		print("CPUCOUNT card=%d n=%d last_f=%d" % [c, seen[c], last[c]])

## Prints what the producer sent and what the consumer makes of it. exists is not re-derived here: it is read
## off the normalised event, where large_activation is exactly `not exists` (duel_basic_effects.gd:161).
func _phantom_report(arm_name: String, e: Dictionary) -> void:
	var sent := e.duplicate(true)
	sent.erase("kind")
	var ev: Dictionary = e.duplicate(true)
	ev["mode"] = "card_effect"
	var nd: Dictionary = BasicEffects.normalize(ev, duel)
	var hide: Array = nd.get("hide", [])
	print("PHANTOM arm=%s sent=%s" % [arm_name, str(sent)])
	print("PHANTOMNORM arm=%s exists=%s large=%s center=%s frames=%s size=%s hide=%d" % [
		arm_name, str(not bool(nd.get("large_activation", true))), str(nd.get("large_activation")),
		str(nd.get("center")), str(nd.get("frames")), str(nd.get("effect_size")), hide.size()])

func _present_activation() -> void:
	CustomDuelOps._present(duel, "card_effect", {"p": 0, "loc": 0, "c": 2, "card": (cid if present_cid == 0 else present_cid), "flags": 2})

func _mean(img: Image) -> float:
	var s := 0.0
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(x, y)
			s += (c.r + c.g + c.b) / 3.0
			n += 1
	return 100.0 * s / float(maxi(1, n))

func _ink(img: Image, base: Image) -> int:
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var a: Color = img.get_pixel(x, y)
			var b: Color = base.get_pixel(x, y)
			if absf(a.r - b.r) > 0.06 or absf(a.g - b.g) > 0.06 or absf(a.b - b.b) > 0.06:
				n += 1
	return n
