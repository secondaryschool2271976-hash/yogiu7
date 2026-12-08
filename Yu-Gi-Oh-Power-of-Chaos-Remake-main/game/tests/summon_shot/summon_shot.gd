extends Node
## Frame-by-frame capture of a summon: runs one summon primitive on a real duel, feeds the
## events it presents into the real DuelPresentation, and measures, for every frame, how many
## pixels inside the destination zone differ from the same zone before the summon.
## Run under Xvfb (needs a renderer): godot --path game res://tests/summon_shot/summon_shot.tscn -- --data=/tmp/data --out=/tmp/shots
const Geometry = preload("res://scenes/duel/duel_geometry.gd")

const CASES := ["pile", "pile_idle", "by_id", "st", "trap_monster", "engine_ss", "token"]
const FRAMES := 70
const ZONE_P := 0
const ZONE_Z := 2

var data_dir := "/tmp/data"
var out_dir := "/tmp/shots"
var only := ""
var game := "yugi"
var duel: Duel
var pres: Node2D
var vp: SubViewport
var _ev_pos := 0
var _crop := Rect2()
var _baseline: Image
var _baselines: Array = []
var _report: Array = []
var _shot_zone := 0
var _shot_st_z := 5
var _preview: Sprite2D
var _field: Node2D
var _board: Node2D
var use_viewer := false
var _viewer: Node2D
var _preview_rect: Rect2 = Geometry.PREVIEW_RECT
var _preview_base: Image
var _view_base: Image
var _case := ""
var _dest_zone := 0
var _no_engine := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="): data_dir = a.substr(7)
		elif a.begins_with("--out="): out_dir = a.substr(6)
		elif a.begins_with("--only="): only = a.substr(7)
		elif a.begins_with("--game="): game = a.substr(7)
		elif a == "--viewer=1": use_viewer = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	Paths.data_dir = data_dir
	Assets.reindex()
	for c in CASES:
		if only != "" and c != only: continue
		await _run_case(c)
	print("SHOT DONE cases=%d" % _report.size())
	get_tree().quit(0)


func _make_world() -> void:
	if pres != null:
		pres.queue_free()
		pres = null
	if vp != null:
		vp.queue_free()
		vp = null
	duel = Duel.create(data_dir, game)
	duel.apply_scenario({"hands": [[40, 81, 2500, 2694], []], "field": [[], []], "grave": [[], []], "lp": []})
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		if p == 0:
			for id in [40, 81, 2500, 2694]:
				main.append(id)
		var fill := 2500
		while main.size() < 40:
			main.append(fill)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([2694])})
	duel.start_normal(decks, 0, 1234)
	for i in 400:
		duel.frame()
		if i > 20 and not duel.is_running() and duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and duel.m.u8(0xa16180) >= 2:
			break
	print("SHOTDEAL case_hand_p0=%d deck_p0=%d state=%d" % [duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N), duel.m.u8(DuelMem.pl(0) + DuelMem.P_DECK_N), duel.m.u8(0xa16180)])
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	_preview = Sprite2D.new()
	_preview.centered = true
	_preview.visible = false
	_preview.position = _preview_rect.position + _preview_rect.size / 2
	_preview.z_index = 90
	vp.add_child(_preview)
	_field = preload("res://scenes/duel/duel_field_visual.gd").new()
	vp.add_child(_field)
	# Resting-card layer: replay_viewer._redraw draws every card in table.field at DuelGeometry.zone(p, z) for
	# cards that are not moving (replay_viewer.gd:1096-1102). Same rule, same geometry, same textures.
	_board = Node2D.new()
	vp.add_child(_board)
	if use_viewer:
		_viewer = preload("res://scenes/duel/replay_viewer.gd").new(game, "replay")
		_viewer._duel = duel
		vp.add_child(_viewer)
		if _viewer._visual == null: _viewer._setup_presentation()
		pres = _viewer._visual
	else:
		pres = preload("res://scenes/duel/duel_presentation.gd").new(game, false)
		vp.add_child(pres)
	pres.reset(duel)
	if _field != null: _field.reset(duel, game)
	_ev_pos = 0
	duel.events.clear()
	# Let the table draw the starting board, then take the empty-zone baselines.
	await _settle(20)
	var center: Vector2 = Geometry.zone(ZONE_P, ZONE_Z, game)
	_crop = Rect2(center - Vector2(30, 42), Vector2(60, 84))
	await _grab_baselines()


func _draw_board() -> void:
	for c in _board.get_children():
		c.free()
	if pres == null: return
	var table = pres.table
	for p in 2:
		for z in 11:
			var obj: Dictionary = table.field[p][z]
			if obj.is_empty() or obj.has("moving") or int(obj.get("card", -1)) < 0: continue
			var tex: Texture2D = CardDB.card_texture(int(obj["card"])) if bool(obj.get("face", true)) else Assets.texture("common/card/card_ura.png")
			if tex == null: continue
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.centered = true
			spr.position = Geometry.zone(p, z, game)
			spr.scale = Geometry.FIELD_SIZE / tex.get_size()
			_board.add_child(spr)


func _settle(n: int) -> void:
	for i in n:
		pres.advance(1.0 / 30.0)
		await RenderingServer.frame_post_draw


func _grab_baselines() -> void:
	var full: Image = vp.get_texture().get_image()
	_baselines = []
	for z in 5:
		var c3: Vector2 = Geometry.zone(ZONE_P, z, game)
		_baselines.append(full.get_region(Rect2i(Rect2(c3 - Vector2(30, 42), Vector2(60, 84)))))
	_baseline = _baselines[ZONE_Z]
	_view_base = full.duplicate()
	_preview_base = full.get_region(Rect2i(_preview_rect))


func _drain() -> void:
	while _ev_pos < duel.events.size():
		var e: Dictionary = duel.events[_ev_pos]
		_ev_pos += 1
		var data: Dictionary = e.duplicate(true)
		var kind := str(data.get("kind", ""))
		print("SHOTEV %s kind=%s card=%s" % [_case, kind, str(data.get("card", -1))])
		if kind == "detail":
			var cid_d: int = int(data.get("card", 0))
			var tex: Texture2D = CardDB.card_texture(cid_d) if cid_d > 0 else Assets.texture("common/card/card_ura.png")
			if tex != null and _preview != null:
				_preview.texture = tex
				_preview.scale = _preview_rect.size / tex.get_size()
				pass
			continue
		data.erase("kind")
		pres.enqueue(data.merged({"kind": kind}, true), duel)


func _ink_full(img: Image, base: Image) -> int:
	if img == null or base == null: return -1
	var a_img := img.duplicate()
	var b_img := base.duplicate()
	var w := mini(a_img.get_width(), b_img.get_width())
	var h := mini(a_img.get_height(), b_img.get_height())
	a_img.resize(w / 4, h / 4, Image.INTERPOLATE_NEAREST)
	b_img.resize(w / 4, h / 4, Image.INTERPOLATE_NEAREST)
	var count := 0
	for y in range(a_img.get_height()):
		for x in range(a_img.get_width()):
			var a: Color = a_img.get_pixel(x, y)
			var b: Color = b_img.get_pixel(x, y)
			if absf(a.r - b.r) > 0.06 or absf(a.g - b.g) > 0.06 or absf(a.b - b.b) > 0.06:
				count += 1
	return count


func _ink(img: Image) -> int:
	var count := 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var a: Color = img.get_pixel(x, y)
			var b: Color = _baseline.get_pixel(x, y)
			if absf(a.r - b.r) > 0.09 or absf(a.g - b.g) > 0.09 or absf(a.b - b.b) > 0.09:
				count += 1
	return count


func _run_case(name: String) -> void:
	_case = name
	_no_engine = false
	await _make_world()
	var hand_ids := []
	for hi in duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N):
		hand_ids.append(duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + hi * 4) & 0xfff))
	print("SHOTHAND %s" % str(hand_ids))
	var idx: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, 40)
	var cid: int = 40
	match name:
		"st", "trap_monster":
			# A Trap in the S/T zone: set_st_from_pile presents its own events, cleared after.
			var ti: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, 81)
			var tz: int = CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_DECK, ti, 0, false)
			print("SHOTST %s ti=%d tz=%d" % [name, ti, tz])
			_shot_st_z = tz
			_drain()
			await _settle(20)
			duel.events.clear()
			_ev_pos = 0
			await _grab_baselines()
	match name:
		"pile", "pile_idle":
			if name == "pile_idle": _no_engine = true
			var pidx: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, 2500)
			var r: int = CustomDuelOps.special_summon_from_pile(duel, 0, CustomDuelOps.LOC_DECK, pidx, 0)
			print("SHOTRET pile idx=%d ret=%d" % [pidx, r])
		"by_id":
			CustomDuelOps.special_summon_by_id(duel, 0, 2500)
		"st":
			print("SHOTRET st ret=%d" % CustomDuelOps.special_summon_from_st(duel, 0, _shot_st_z))
		"trap_monster":
			print("SHOTRET trap ret=%d" % CustomDuelOps.activate_trap_as_monster(duel, 0, _shot_st_z, 1000, 1000, 15, 0, 4, false))
		"engine_ss":
			_dest_zone = ZONE_Z
			var hand_i := 0
			var hcid: int = duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND) & 0xfff)
			var a: int = (ZONE_Z << 12) | (hand_i << 4) | CustomDuelOps.LOC_HAND | (1 << 8)
			var words := []
			for i in 5: words.append(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + i * 4))
			print("SHOTDIAG hand_words=%s id_of0_5=%s index_of2500=%d index_of81=%d" % [str(words), str([duel.cards.id_of(0), duel.cards.id_of(1), duel.cards.id_of(2), duel.cards.id_of(3), duel.cards.id_of(4), duel.cards.id_of(5)]), duel.cards.index_of(2500), duel.cards.index_of(81)])
			duel.issue(0x71, a, duel.cards.index_of(hcid), 0)
			print("SHOTISSUE a=%d cid=%d q=%d" % [a, hcid, duel.m.u16(DuelMem.QUEUE_COUNT)])
			for i in 4:
				duel.frame()
			var zz := []
			for z in 5: zz.append(CustomDuelOps.zone_id(duel, 0, z))
			print("SHOTZONES after_issue=%s" % str(zz))
		"token":
			# El token aparece en la zona 0 (spawn_token(duel, 0, 0, ...)); medir la zona 2 era medir otro sitio.
			_dest_zone = ZONE_P
			CustomDuelOps.spawn_token(duel, 0, 0, false)
	var c2: Vector2 = Geometry.zone(0, _dest_zone, game)
	_crop = Rect2(c2 - Vector2(30, 42), Vector2(60, 84))
	_baseline = _baselines[_dest_zone]
	_shot_zone = _dest_zone
	print("SHOTCROP case=%s zone=%d card=%d" % [name, _dest_zone, CustomDuelOps.zone_id(duel, 0, _dest_zone)])
	_drain()
	var first_visible := -1
	var hidden_run := 0
	var invisible_frames := 0
	var blank_list := []
	var pre_list := []
	var post_list := []
	var hidden_while_present := 0
	var tail_states := []
	for f in range(FRAMES):
		if not pres.busy() and not _no_engine:
			duel.frame()
		_drain()
		var pre_tok := -1
		if name == "token" and f >= 37 and f <= 42:
			pre_tok = int(pres.table.field[0][0].get("card", -1))
		pres.advance(1.0 / 30.0)
		if name == "token" and f >= 37 and f <= 42:
			print("SHOTTOK2 f=%d before_advance=%d after_advance=%d mode=%s eff_frame=%d active=%s" % [f, pre_tok, int(pres.table.field[0][0].get("card", -1)), str(pres.active.get("mode", "none")), pres.frame, str(pres.active)])
		if name == "engine_ss":
			var _zc: Vector2 = Geometry.zone(0, _shot_zone, game)
			print("SHOTESS f=%d mode=%s kind=%s frames=%s card=%s hide=%s hides=%s obj=%s kids=%d eff_frame=%d" % [f, str(pres.active.get("mode", "none")), str(pres.active.get("kind", "-")), str(pres.active.get("frames", -1)), str(pres.active.get("card", -1)), str(pres.active.get("hide", [])), str(pres.hides(_zc)), str(pres.table.field[0][_shot_zone]), pres.get_child_count(), pres.frame])
		await RenderingServer.frame_post_draw
		if _field != null and not use_viewer: _field.refresh(duel, game, pres.visual_tick)
		if use_viewer:
			_viewer._redraw()
		else:
			_draw_board()
		await RenderingServer.frame_post_draw
		var whole: Image = vp.get_texture().get_image()
		var img: Image = whole.get_region(Rect2i(_crop))
		var ink := _ink(img)
		if name == "engine_ss" and f <= 3:
			print("SHOTINK f=%d zone_ink=%d view_ink=%d hides=%s obj=%s" % [f, ink, _ink_full(whole, _view_base), str(pres.hides(Geometry.zone(0, _shot_zone, game))), str(pres.table.field[0][_shot_zone])])
		var view_ink := _ink_full(whole, _view_base)
		var prev_ink := _ink_full(whole.get_region(Rect2i(_preview_rect)), _preview_base)
		img.save_png(out_dir.path_join("%s_%03d.png" % [name, f]))
		var small: Image = whole.duplicate()
		small.resize(525, 300, Image.INTERPOLATE_BILINEAR)
		small.save_png(out_dir.path_join("%s_full_%03d.png" % [name, f]))
		var zc: Vector2 = Geometry.zone(0, _shot_zone, game)
		var zh: bool = pres.hides(zc)
		var vis := ink > 40
		if vis and first_visible < 0: first_visible = f
		if not vis: hidden_run += 1
		if f >= 40: tail_states.append(str(pres.table.field[0][_dest_zone]))
		var mem_now := CustomDuelOps.zone_id(duel, 0, _dest_zone)
		if view_ink <= 0 and ink <= 40:
			invisible_frames += 1
			blank_list.append(f)
			var names := []
			for ci in vp.get_child_count():
				var ch: Node = vp.get_child(ci)
				names.append("%s:%s:%s" % [ch.name, ch.get_class(), str(ch.visible) if ch is CanvasItem else "-"])
			print("SHOTVP %s f=%d children=%s" % [name, f, str(names)])
			var inner := []
			for ci in pres.get_child_count(true):
				var ch: Node = pres.get_child(ci, true)
				inner.append("%s:%s" % [ch.name, ch.get_class()])
			print("SHOTKIDS %s f=%d internal_children=%d list=%s" % [name, f, pres.get_child_count(true), str(inner)])
			pass
		if zh and ink > 40: hidden_while_present += 1
		if name == "pile" and f == 51:
			pres.visible = false
			await RenderingServer.frame_post_draw
			var hidden_img: Image = vp.get_texture().get_image()
			hidden_img.resize(525, 300, Image.INTERPOLATE_BILINEAR)
			hidden_img.save_png(out_dir.path_join("retained_check.png"))
			pres.visible = true
			print("SHOTRETAIN wrote retained_check.png ink_vs_base=%d" % _ink_full(vp.get_texture().get_image(), _view_base))
		if name == "by_id" and f in [0,1,2,5,10,20,30,40,41,44]:
			var ob: Dictionary = pres.table.field[0][0]
			print("SHOTBYID f=%d kids=%d mode=%s eff_frame=%d frames=%s card=%s table0=%s zi_prev=-" % [f, pres.get_child_count(), str(pres.active.get("mode", "none")), pres.frame, str(pres.active.get("frames", -1)), str(pres.active.get("card", -1)), str(ob.get("card", -1))])
		if name == "token" and (f <= 3 or (f >= 37 and f <= 44)):
			var o: Dictionary = pres.table.field[0][0]
			print("SHOTTOK f=%d kids=%d table0=%s moving=%s mem=%d mode=%s defer=%s hide=%s" % [f, pres.get_child_count(), str(o.get("card", -1)), str(o.has("moving")), CustomDuelOps.zone_id(duel, 0, 0), str(pres.active.get("mode", "none")), str(pres.active.get("defer_object", "none")), str(pres.active.get("hide", []))])
		if f <= 2 and name in ["pile", "by_id", "st", "trap_monster"]:
			var cd := []
			for ci in pres.get_child_count():
				var ch: Node = pres.get_child(ci)
				if ch is Sprite2D:
					var sp := ch as Sprite2D
					cd.append("pos=%s scale=%s a=%.2f tex=%s" % [str(sp.position), str(sp.scale), sp.modulate.a, str(sp.texture.get_size()) if sp.texture != null else "null"])
				else:
					cd.append(ch.get_class())
			print("SHOTACT %s f=%d eff_frame=%d card=%s face_from=%s face_to=%s src=%s dst=%s scale_x=%s" % [name, f, pres.frame, str(pres.active.get("card", -1)), str(pres.active.get("face_from", "none")), str(pres.active.get("face_to", "none")), str(pres.active.get("src", "none")), str(pres.active.get("dst", "none")), str((pres.get_child(0) as Sprite2D).scale.x) if pres.get_child_count() > 0 and pres.get_child(0) is Sprite2D else "-"])
		if f in [0, 8, 52, 57]:
			var desc := []
			for ci in pres.get_child_count():
				var ch: Node = pres.get_child(ci)
				var extra := ""
				if ch is Sprite2D:
					var tx: Texture2D = (ch as Sprite2D).texture
					extra = str(tx.resource_path) if tx != null else "null"
				desc.append("%s:%s:%s" % [ch.name, ch.get_class(), extra])
			print("SHOTCHILD pile f=%d n=%d %s" % [f, pres.get_child_count(), str(desc)])
		var mode := str(pres.active.get("mode", "")) if pres.active is Dictionary else ""
		var mem := mem_now
		var mz_empty: bool = pres.table.memory_zone(duel, 0, _dest_zone).is_empty()
		var det: bool = pres._field_detached.has("0:%d" % _dest_zone)
		var tz_empty: bool = pres.table.field[0][_dest_zone].is_empty()
		print("SHOTFRAME %s f=%d zh=%d zi=%d vi=%d pi=%d vis=%d mode=%s mem=%d memzone_empty=%d table_empty=%d detached=%d kids=%d vpkids=%d" % [name, f, 1 if zh else 0, ink, view_ink, prev_ink, 1 if vis else 0, mode, mem, 1 if mz_empty else 0, 1 if tz_empty else 0, 1 if det else 0, pres.get_child_count(), vp.get_child_count()])
	var zones := {}
	for z in 5:
		zones[z] = CustomDuelOps.zone_id(duel, 0, z)
	print("SHOT case=%s first_visible_frame=%d hidden_frames=%d zones=%s" % [name, first_visible, hidden_run, str(zones)])
	# Two different failures share the blank symptom: before the card first reaches its zone (the flight is not drawn)
	# and after the table re-syncs (the redraw does not paint the zone). Split them so one fix cannot hide the other.
	for bf in blank_list:
		if first_visible < 0 or int(bf) < first_visible: pre_list.append(bf)
		else: post_list.append(bf)
	var dest_card := int(pres.table.field[0][_dest_zone].get("card", -1))
	var copies := 0
	for pp in 2:
		for zz in 11:
			var oo: Dictionary = pres.table.field[pp][zz]
			if not oo.is_empty() and int(oo.get("card", -1)) == dest_card: copies += 1
	var distinct := {}
	for st in tail_states: distinct[st] = true
	var cell_pass: bool = invisible_frames == 0 and hidden_while_present == 0 and copies == 1 and distinct.size() == 1
	print("SHOTUNIQ %s dest_zone=%d card=%d copies=%d end_variants=%d last=%s" % [name, _dest_zone, dest_card, copies, distinct.size(), str(pres.table.field[0][_dest_zone])])
	print("CELL %s pass=%d blank=%d blank_frames=%s blank_pre_land=%s blank_post_sync=%s hidden_while_present=%d first_zone_ink=%d" % [name, 1 if cell_pass else 0, invisible_frames, str(blank_list), str(pre_list), str(post_list), hidden_while_present, first_visible])
	_report.append({"case": name, "first": first_visible, "hidden": hidden_run})
