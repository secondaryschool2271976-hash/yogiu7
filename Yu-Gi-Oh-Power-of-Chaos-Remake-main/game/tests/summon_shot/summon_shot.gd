extends Node
## Frame-by-frame capture of a summon: runs one summon primitive on a real duel, feeds the
## events it presents into the real DuelPresentation, and measures, for every frame, how many
## pixels inside the destination zone differ from the same zone before the summon.
## Run under Xvfb (needs a renderer): godot --path game res://tests/summon_shot/summon_shot.tscn -- --data=/tmp/data --out=/tmp/shots
##
## RIG NOTES, carry these with any pixel claim made from this rig:
## 1. The headless path draws the board itself from table.field, so pile pixels exist ONLY under
##    --viewer=1. A pixel claim from the headless path is a claim about field zones and nothing else.
## 2. --viewer=1 drives replay_viewer, the product's own renderer, which draws field, piles and hand
##    (replay_viewer.gd:1127-1132 for the GY pile). It is much slower than the headless path, so a
##    case set is trimmed per run and any trimmed run has to say which cases it ran.
## 3. Every frame saves the zone crop at 4x nearest (<case>_zoom_<frame>.png) so a crop can be read
##    without an external tool.
const Geometry = preload("res://scenes/duel/duel_geometry.gd")

const CASES := ["card_2556", "destroy", "slime_panel", "slime_queued", "slime_stale", "slime", "hand", "pile", "pile_idle", "by_id", "st", "trap_monster", "engine_ss", "token", "token_nodefer", "op_aa", "op_66", "flute", "gy_revive", "ghost_zone", "ghost_repl", "badid"]
## Casos que declaran de antemano que su carta se dibuja como el lienzo 200x290 construido en tiempo
## de ejecucion y no como card_texture(id). Un caso que pasa sin que su carta coincida NUNCA con una
## textura conocida tiene que decirlo aqui, en el fixture, donde lo lee el siguiente.
## Trampa general de toda celda de invocacion: la celda TIENE que declarar la carta que mide (_expect_cid).
## Leer el id esperado de la zona de la vista antes del op devuelve zona vacia y cae al fallback 2500 justo
## en los casos cuyo op es lo que llena la zona. En el rig de joey las 15 celdas leian el fallback (los ops
## corren en el motor y la vista esta vacia en ese punto): st, trap_monster (81) y token, token_nodefer
## (1920) median una carta distinta de 2500, asi que su veredicto era falso; las otras 11 coincidian con
## 2500 por suerte. Misma clase que el centinela 0xffff anotado abajo. flute y gy_revive todavia leen la
## zona: no declaran _expect_cid y no pueden identificar nada hasta que lo hagan.
## Hoy ningun caso la usa: token y token_nodefer identifican por textura con _expect_cid, y engine_ss no
## dibuja nada (su motivo es que emite 0x71 sobre la cola de la vista, no sobre el motor).
const CANVAS_DECLARED := []
## issue() toma operandos crudos y el indice de carta viaja en un sitio distinto segun la op:
## 0x66 (duel_port_d:214 f5493e0) lo lee de a | b<<16 y la zona de c; 0xaa (:938 f54b500) de b | c<<16
## y la zona de a. Pasar un id donde va un indice NO falla: _d_entry no resuelve y la op coloca el
## marcador de vacio, asi que el caso sale gris sin decir por que. Estas dos funciones lo dicen en el
## nombre y avisan cuando index_of no resuelve.
func _entry_of(card_id: int) -> int:
	var ix: int = duel.cards.index_of(card_id)
	# index_of() devuelve 65535 cuando el id no resuelve (medido: badid id=60000 -> 65535), no 0:
	# un guardian que solo mira 0 y 0xfff deja pasar justo el caso que existe para atajar.
	if ix <= 0 or ix >= 0xfff:
		push_error("SHOTBADID id=%d index_of=%d: el id no resuelve, la op colocara el marcador de vacio" % [card_id, ix])
	return ix & 0xfff

func _issue_entry_in_a(op: int, card_id: int, c: int) -> void:
	duel.issue(op, _entry_of(card_id), 0, c)

func _issue_entry_in_b(op: int, card_id: int, a: int) -> void:
	duel.issue(op, a, _entry_of(card_id), 0)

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
## El caso declara aqui la carta que mide cuando su op coloca una carta que la vista todavia no tiene en la
## zona: leerla de la vista antes del op daba 0 y el defecto se comparaba contra la textura de 2500.
var _expect_cid := 0
var _panel_win: Node = null
var _panel_layer: CanvasLayer = null
var _panel_scene: Node = null

## Puts 2588 in p0's hand FOR THIS CASE ONLY. The shared fixture in _make_world is left as it was, because a
## fixture that changes under the cases that were already there is how a cell stops measuring what it says.
## The panel's drawn rect. It reads the window's own fields, which are private to that script, so it ASSERTS they
## are there and prints PANELRECT UNAVAILABLE instead of returning a zero rect: a silent zero would read as "the
## panel is gone" on the day the panel changes, which is the failure mode this instrument must not have.
func _panel_rect() -> Rect2:
	if _panel_win == null: return Rect2()
	for field in ["_interior_width", "_height", "position"]:
		if not field in _panel_win:
			print("PANELRECT UNAVAILABLE: duel_dialog_window no longer has %s" % field)
			return Rect2()
	if not _panel_win.has_method("_top"):
		print("PANELRECT UNAVAILABLE: duel_dialog_window no longer has _top()")
		return Rect2()
	var w: float = float(_panel_win._interior_width)
	var h: float = float(_panel_win._height)
	if w <= 0.0 or h <= 0.0:
		print("PANELRECT UNAVAILABLE: measured %fx%f" % [w, h])
		return Rect2()
	return Rect2(_panel_win.position.x + 525.0 - w * 0.5, _panel_win.position.y + float(_panel_win._top()), w, h)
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
	if OS.get_environment("SHOT_IDENT") == "1":
		print("SHOTIDENT requested=%s loaded_image=%s rules_game=%s native_version=%s" % [game, str(duel.loaded_image_path), str(duel.rules_game) if "rules_game" in duel else "?", str(duel.native_version) if "native_version" in duel else "?"])
	# THE FIXTURE IS PER CASE. Only the slime arms put 2588 in the hand; every case that was already here keeps the
	# board and the deck it always had, so a new arm cannot move the ground under an old one.
	var fixture: Array = [40, 81, 2500, 2694]
	if _case.begins_with("slime"):
		fixture.append(2588)
	if _case == "card_2556":
		fixture.append(2556)
	duel.apply_scenario({"hands": [fixture, []], "field": [[], []], "grave": [[], []], "lp": []})
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		if p == 0:
			for id in fixture:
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


## How much of the card the effect is hiding: the share of the card rectangle that is near-white, and the
## biggest luminance step between two neighbouring rows. A veil lifts every row together; a band edge
## shows as a jump between two rows, so the two numbers separate "too bright" from "drawn in stripes".
func _veil(img: Image) -> String:
	var x0 := 5
	var y0 := 6
	var w := 50
	var h := 72
	var rows: Array[float] = []
	var white := 0
	var total := 0
	for y in h:
		var sum := 0.0
		for x in w:
			var c: Color = img.get_pixel(x0 + x, y0 + y)
			sum += (c.r + c.g + c.b) / 3.0
			total += 1
			if c.r > 0.92 and c.g > 0.92 and c.b > 0.92: white += 1
		rows.append(sum / float(w))
	var max_step := 0.0
	var mean_step := 0.0
	for i in range(1, rows.size()):
		var step := absf(rows[i] - rows[i - 1])
		max_step = maxf(max_step, step)
		mean_step += step
	mean_step /= float(maxi(1, rows.size() - 1))
	return "white_pct=%.1f rowstep_max=%.3f rowstep_mean=%.4f" % [100.0 * float(white) / float(total), max_step, mean_step]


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


var _sig_cache := {}
var _sig_face := ""
var _sig_mini := ""
var _sig_back := ""
var _sig_face_small := ""
var _sig_back_small := ""
var _row_size := Vector2i.ZERO

## A texture's identity by content, not by object: the same card can arrive as a different Texture
## instance (a per-instance ImageTexture, an atlas region), and object equality then reads "not the card".
func _sig(tex: Texture2D, want: Vector2i = Vector2i.ZERO) -> String:
	if tex == null: return "null"
	var img: Image = tex.get_image()
	if img == null: return "unreadable"
	if want != Vector2i.ZERO and Vector2i(img.get_size()) != want:
		img = img.duplicate()
		img.resize(want.x, want.y, Image.INTERPOLATE_BILINEAR)
	var parts := []
	for pt in [Vector2(0.1, 0.1), Vector2(0.5, 0.1), Vector2(0.9, 0.1), Vector2(0.5, 0.5), Vector2(0.1, 0.9), Vector2(0.9, 0.9)]:
		var c: Color = img.get_pixel(int(pt.x * (img.get_width() - 1)), int(pt.y * (img.get_height() - 1)))
		parts.append("%d.%d.%d" % [int(c.r * 8.0), int(c.g * 8.0), int(c.b * 8.0)])
	return "%dx%d:%s" % [img.get_width(), img.get_height(), ",".join(parts)]


var _scan_root: Node = null
var _face_tex: Texture2D = null
var _mini_tex: Texture2D = null
var _back_tex: Texture2D = null
var _rowmatch_done := false
var _pile_base: Image = null

func _scan(node: Node, zone_rect: Rect2, cid: int, out: Dictionary) -> void:
	for child in node.get_children():
		_scan(child, zone_rect, cid, out)
		var sprite: Sprite2D = child as Sprite2D
		var rect: TextureRect = child as TextureRect
		if sprite == null and rect == null: continue
		if not child.is_visible_in_tree(): continue
		var tex: Texture2D = child.texture
		if tex == null: continue
		var p: Vector2
		if sprite != null:
			if sprite.modulate.a <= 0.01: continue
			p = sprite.global_position
		else:
			p = rect.global_position + rect.size * 0.5
		if not zone_rect.grow(80).has_point(p): continue
		var key := "other"
		var sid: String = _sig(tex)
		if sid == _sig_face or sid == _sig_mini or sid == _sig_back_small:
			key = "face"
		elif sid == _sig_back:
			key = "back"
		elif sprite != null and sprite.region_enabled and sprite.region_rect.size.y <= 1.0:
			key = "rows"
		elif tex.get_size().x >= 100.0 and tex.get_size().y >= 140.0:
			# Carta dibujada que no es card_texture: el lienzo 200x290 construido en tiempo de ejecucion.
			# Contarla como "unknown" evita que un frame con carta dibujada se lea como vacio.
			key = "unknown"
		out[key] = int(out.get(key, 0)) + 1
		if key == "rows": out["row_tex"] = tex

## The distorted rows are drawn from either the card face or the card back; say which, once.
func _rowmatch(scan: Dictionary) -> String:
	var tex: Texture2D = scan.get("row_tex", null)
	if tex == null: return "no_rows"
	var rsig: String = _sig(tex)
	if rsig == _sig_face_small: return "face(%s)" % rsig
	if rsig == _sig_back_small: return "back(%s)" % rsig
	return "neither(rows=%s face=%s back=%s)" % [rsig, _sig_face_small, _sig_back_small]
	var img: Image = tex.get_image()
	if img == null: return "unreadable"
	if _face_tex != null:
		var f: Image = _face_tex.get_image()
		if f != null and f.get_width() == img.get_width() and f.get_height() == img.get_height():
			var same := 0
			var total := 0
			for y in range(0, img.get_height(), 4):
				for x in range(0, img.get_width(), 4):
					total += 1
					if img.get_pixel(x, y).is_equal_approx(f.get_pixel(x, y)): same += 1
			if total > 0 and same * 100 / total >= 70: return "face(%dx%d)" % [img.get_width(), img.get_height()]
	if _back_tex != null:
		var b: Image = _back_tex.get_image()
		if b != null and b.get_width() == img.get_width() and b.get_height() == img.get_height():
			var same2 := 0
			var total2 := 0
			for y in range(0, img.get_height(), 4):
				for x in range(0, img.get_width(), 4):
					total2 += 1
					if img.get_pixel(x, y).is_equal_approx(b.get_pixel(x, y)): same2 += 1
			if total2 > 0 and same2 * 100 / total2 >= 70: return "back"
	return "neither(rows=%dx%d face=%s back=%s)" % [img.get_width(), img.get_height(), str(_face_tex.get_size()) if _face_tex != null else "null", str(_back_tex.get_size()) if _back_tex != null else "null"]


## Every sprite-like node over the zone with its texture identity: for deciding whether a node my
## identity test rejected is the card drawn by another path, or something else entirely.
func _dump_zone(node: Node, zone_rect: Rect2, out: Array) -> void:
	for child in node.get_children():
		_dump_zone(child, zone_rect, out)
		var sprite: Sprite2D = child as Sprite2D
		var rect: TextureRect = child as TextureRect
		if sprite == null and rect == null: continue
		var p: Vector2 = sprite.global_position if sprite != null else rect.global_position + rect.size * 0.5
		if not zone_rect.grow(80).has_point(p): continue
		var tex: Texture2D = child.texture
		out.append("%s|%s|vis=%s|tex=%s|pos=%s|mod=%s" % [
			child.name, child.get_class(), str(child.is_visible_in_tree()),
			("%s|res=%s|small=%s" % [str(tex.get_size()) if tex != null else "null", tex.resource_path if tex != null else "", _sig(tex, _row_size) if _row_size != Vector2i.ZERO else "-"]),
			str(p.round()), str(sprite.modulate if sprite != null else rect.modulate)])


## Ink that disappears when the resting-card layer is hidden: the card itself, not an effect drawn in the same zone.
func _diff_ink(a: Image, b: Image) -> int:
	if a == null or b == null: return -1
	var count := 0
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	for y in range(h):
		for x in range(w):
			var p: Color = a.get_pixel(x, y)
			var q: Color = b.get_pixel(x, y)
			if absf(p.r - q.r) > 0.03 or absf(p.g - q.g) > 0.03 or absf(p.b - q.b) > 0.03:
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


func _dump_nodes(node: Node, zone_rect: Rect2, out: Array) -> void:
	for child in node.get_children():
		_dump_nodes(child, zone_rect, out)
		var sprite: Sprite2D = child as Sprite2D
		var rect: TextureRect = child as TextureRect
		if sprite == null and rect == null: continue
		if not child.is_visible_in_tree(): continue
		var tex: Texture2D = child.texture
		if tex == null: continue
		var pos: Vector2 = sprite.global_position if sprite != null else rect.global_position + rect.size * 0.5
		if not zone_rect.grow(80).has_point(pos): continue
		out.append("%s a=%.2f region=%s sig=%s sc=%s at=%s" % [str(tex.get_size()), sprite.modulate.a if sprite != null else 1.0,
			str(sprite.region_enabled) if sprite != null else "no", _sig(tex), str(sprite.scale) if sprite != null else "-", str(pos.round())])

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
	var _t = duel.engine if (game == "joey" and OS.get_environment("SHOT_ENGINE") == "1") else duel
	var _pp: int = (1 ^ duel.local_native_player ^ 1) if (_t != duel) else 0
	print("SHOTTARGET is_joey=%s pp=%d" % [str(CustomDuelOps.is_joey(_t)), _pp])
	match name:
		"st", "trap_monster":
			# A Trap in the S/T zone: set_st_from_pile presents its own events, cleared after.
			var ti: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_DECK, 81)
			var tz: int = CustomDuelOps.set_st_from_pile(_t, _pp, CustomDuelOps.LOC_DECK, ti, _pp, false)
			print("SHOTST %s ti=%d tz=%d" % [name, ti, tz])
			print("SHOTSTDIAG st_idx_on_target=%d st_id=%d free_mz=%d view_st=[%d,%d]" % [CustomDuelOps.zone_idx(_t, _pp, tz), CustomDuelOps.zone_id(_t, _pp, tz), CustomDuelOps.free_monster_zone(_t, _pp), CustomDuelOps.zone_id(duel, 0, tz), CustomDuelOps.zone_id(duel, 1, tz)])
			_expect_cid = 81
			_shot_st_z = tz
			_drain()
			await _settle(20)
			duel.events.clear()
			_ev_pos = 0
			await _grab_baselines()
	match name:
		"pile", "pile_idle":
			if name == "pile_idle": _no_engine = true
			var pidx: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_DECK, 2500)
			var r: int = CustomDuelOps.special_summon_from_pile(_t, _pp, CustomDuelOps.LOC_DECK, pidx, _pp)
			print("SHOTRET pile idx=%d ret=%d" % [pidx, r])
		"card_2556":
			# 2556 Elemental HERO Bubbleman: the sweep recorded four blank frames at f65-68 inside a summon that then
			# draws correctly. The question is whether the card is IDENTIFIED and not drawn (a timing or layer problem)
			# or not identified yet (loading order). The ci column below is the identity read, zi the zone ink.
			_expect_cid = 2556
			_dest_zone = ZONE_P
			var hi6: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_HAND, 2556)
			duel.issue(0xc4, 2556, ((hi6 & 0xf) << 4) | ZONE_P | (1 << 8), 0)
			print("CARD2556 hand_idx=%d" % hi6)
		"destroy":
			# THE DESTROY ARM the row owes. A monster on the field is destroyed through the engine route and every
			# frame is read twice: the card LEAVING its zone (the zi column) and the card ARRIVING in the GY pile
			# (the PILEINK lines). duel_port_a.gd:594 (0x79) and :638 (0x7a, the battle route) present the removal
			# with "instant": true, which the presentation turns into frames = 1 (duel_presentation.gd:1157-1163).
			_expect_cid = 2500
			_dest_zone = ZONE_P
			CustomDuelOps.special_summon_by_id(_t, _pp, 2500)
		"slime_panel":
			# THE ORDERING QUESTION, with the REAL dialog node. The question is up, the answer is given, and the
			# panel's close animation runs while the summon's flight plays: how many frames is the card covered?
			_expect_cid = 2588
			_dest_zone = ZONE_P
			duel.dialog_open = {"type": 1}
			_panel_layer = CanvasLayer.new()
			_panel_layer.layer = 60
			vp.add_child(_panel_layer)
			_panel_win = load("res://scenes/duel/duel_dialog_window.gd").new()
			_panel_layer.add_child(_panel_win)
			_panel_scene = Node.new()
			_panel_scene.set_script(preload("res://tests/panel_answer_stub.gd"))
			_panel_scene.set("duel_ref", duel)
			add_child(_panel_scene)
			_panel_win.setup(_panel_scene, duel, game, "هل تريد استدعاء هلاميّ الحارس؟")
			print("PANELWIN up=%s rect=%s" % [str(_panel_win != null), str(_panel_rect())])
		"slime_queued":
			# "AFTER I TAKE DAMAGE" (Telegram 143159257). The summon is issued while the presentation is still busy with
			# the damage: special_summon_from_pile writes memory FIRST and marks the table object "moving", and the viewer
			# skips a moving object - so until the queued flight runs, the zone draws NOTHING even though the game already
			# has the card there. A wait of 30 frames stands in for the LP counter and the damage flash.
			_expect_cid = 2588
			_dest_zone = ZONE_P
			pres.enqueue({"kind": "wait", "mode": "wait", "frames": 30, "center": Vector2(525, 300)}, duel)
			var qidx: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_HAND, 2588)
			var qz: int = CustomDuelOps.special_summon_from_pile(_t, _pp, CustomDuelOps.LOC_HAND, qidx, _pp, true, false)
			print("SHOTRET slime_queued hand_idx=%d zone=%d mem_zone=%d table=%s" % [qidx, qz, CustomDuelOps.zone_id(duel, 0, qz), str(pres.table.field[0][qz])])
		"slime_stale":
			# HIS "SOMETIMES" (Telegram 143159257). The summon lands in a zone whose TABLE entry is still the card that
			# just left it: _still_holds (duel_basic_effects.gd:722-747) then answers "the zone has another card" and the
			# special effect STOPS DRAWING the arriving card, so the card is invisible for the whole animation.
			_expect_cid = 2588
			_dest_zone = ZONE_P
			CustomDuelOps.special_summon_by_id(_t, _pp, 2500)
		"slime":
			# HIS OWN CASE (Telegram 143159257): Guardian Slime (2588) Special Summons ITSELF from the hand when its
			# controller takes damage - custom_duel_ops.gd:1087-1105, which calls special_summon_from_pile(LOC_HAND).
			_expect_cid = 2588
			var sidx: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_HAND, 2588)
			var sz2: int = CustomDuelOps.special_summon_from_pile(_t, _pp, CustomDuelOps.LOC_HAND, sidx, _pp, true, false)
			print("SHOTRET slime hand_idx=%d zone=%d" % [sidx, sz2])
			if sz2 >= 0: _dest_zone = sz2
		"by_id":
			CustomDuelOps.special_summon_by_id(_t, _pp, 2500)
		"st":
			print("SHOTRET st ret=%d" % CustomDuelOps.special_summon_from_st(_t, _pp, _shot_st_z))
			if OS.get_environment("SHOT_FRAME") == "1": print("SHOTSTAFTER dest=%d evn=%d eng_evn=%d tbl0=%s tbl1=%s" % [_dest_zone, duel.events.size(), _t.events.size(), str(pres.table.field[0].slice(0, 5)), str(pres.table.field[1].slice(0, 5))])
			if OS.get_environment("SHOT_FRAME") == "1": print("SHOTSTAFTER2 view0=[%d,%d,%d,%d,%d] view1=[%d,%d,%d,%d,%d] eng1=[%d,%d,%d,%d,%d]" % [CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.zone_id(duel, 0, 1), CustomDuelOps.zone_id(duel, 0, 2), CustomDuelOps.zone_id(duel, 0, 3), CustomDuelOps.zone_id(duel, 0, 4), CustomDuelOps.zone_id(duel, 1, 0), CustomDuelOps.zone_id(duel, 1, 1), CustomDuelOps.zone_id(duel, 1, 2), CustomDuelOps.zone_id(duel, 1, 3), CustomDuelOps.zone_id(duel, 1, 4), CustomDuelOps.zone_id(_t, 1, 0), CustomDuelOps.zone_id(_t, 1, 1), CustomDuelOps.zone_id(_t, 1, 2), CustomDuelOps.zone_id(_t, 1, 3), CustomDuelOps.zone_id(_t, 1, 4)])
		"trap_monster":
			print("SHOTRET trap ret=%d" % CustomDuelOps.activate_trap_as_monster(_t, _pp, _shot_st_z, 1000, 1000, 15, 0, 4, false))
		"engine_ss":
			_dest_zone = ZONE_Z
			var hand_i := 0
			var hcid: int = duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND) & 0xfff)
			_expect_cid = hcid
			var a: int = (ZONE_Z << 12) | (hand_i << 4) | CustomDuelOps.LOC_HAND | (1 << 8)
			var words := []
			for i in 5: words.append(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + i * 4))
			print("SHOTDIAG hand_words=%s id_of0_5=%s index_of2500=%d index_of81=%d" % [str(words), str([duel.cards.id_of(0), duel.cards.id_of(1), duel.cards.id_of(2), duel.cards.id_of(3), duel.cards.id_of(4), duel.cards.id_of(5)]), duel.cards.index_of(2500), duel.cards.index_of(81)])
			_issue_entry_in_b(0x71, hcid, a)
			print("SHOTISSUE a=%d cid=%d q=%d" % [a, hcid, duel.m.u16(DuelMem.QUEUE_COUNT)])
			for i in 4:
				duel.frame()
			var zz := []
			for z in 5: zz.append(CustomDuelOps.zone_id(duel, 0, z))
			print("SHOTZONES after_issue=%s" % str(zz))
		"flute":
			# Flauta de Invocacion de Dragon: port_i:1421 emite hasta tres 0xaa seguidos y 0xaa escribe
			# la zona sin presentar nada. Tres cartas del mazo, tres zonas, y el ida/vuelta de la tabla
			# de cartas impreso antes de emitir: un id que index_of no resuelve no coloca nada.
			var dn: int = duel.m.u8(DuelMem.pl(0) + DuelMem.P_DECK_N)
			var picked := []
			for i in mini(3, dn):
				var did: int = duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_DECK + i * 4) & 0xfff)
				picked.append(did)
				print("FLUTECARD i=%d id=%d index_of=%d roundtrip=%d" % [i, did, duel.cards.index_of(did), duel.cards.id_of(duel.cards.index_of(did))])
			_dest_zone = ZONE_P
			# port_i:1421 emite (slot & 0xff) | (extra << 8) | 0x200, con extra = boca arriba.
			for k in picked.size():
				# issue() toma el INDICE de la carta en los 12 bits bajos de b, no el id: pasar el id
				# hace que cards.id_of(id) no resuelva y la operacion coloque el marcador de vacio.
				_issue_entry_in_b(0xaa, int(picked[k]), (k & 0xff) | (1 << 8) | 0x200)
			print("FLUTEISSUE q=%d busy_valid=%s mb_pending=%s" % [duel.m.u16(DuelMem.QUEUE_COUNT), str(duel.card_objects_busy_query.is_valid()), str(duel.animation_mailbox.pending())])
		"hand":
			# THE ROUTE THE USER NAMED FIRST: a Normal Summon from the hand (0xc4 / f405750, duel_cmds.gd:565-596).
			# step 1 presents card_motion "hand_to_monster" from the hand slot to the zone; step 4 writes memory.
			_dest_zone = ZONE_P
			var hid := 2500
			_expect_cid = hid
			var hi := -1
			var hn: int = duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N)
			for i in hn:
				if duel.cards.id_of(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND + i * 4) & 0xfff) == hid:
					hi = i
					break
			print("HANDCASE hand_n=%d slot=%d card=%d index_of=%d" % [hn, hi, hid, duel.cards.index_of(hid)])
			if hi >= 0:
				duel.issue(0xc4, hid, ((hi & 0xf) << 4) | ZONE_P | (1 << 8), 0)
				for i in 4: duel.frame()
				print("SHOTISSUE hand q=%d zone0=%d" % [duel.m.u16(DuelMem.QUEUE_COUNT), CustomDuelOps.zone_id(duel, 0, ZONE_P)])
		"badid":
			# El guardian de _issue_entry_in_b se mide aqui, no se supone: un id que index_of no resuelve
			# tiene que salir como SHOTBADID en el log. Si este caso no imprime SHOTBADID, el guardian no
			# cubre el fallo que existe para atajar.
			var probe_id := 60000
			print("SHOTBADIDPROBE id=%d index_of=%d" % [probe_id, duel.cards.index_of(probe_id)])
			_issue_entry_in_b(0xaa, probe_id, ZONE_P | (1 << 8))
			for i in 4: duel.frame()
			print("SHOTISSUE badid q=%d zone0=%d" % [duel.m.u16(DuelMem.QUEUE_COUNT), CustomDuelOps.zone_id(duel, 0, ZONE_P)])
		"op_aa":
			# 0xaa f54b500: places a card straight into a monster zone from the card entry (no present() at all).
			var aid := 2500
			# op_aa pasaba el id 2500 donde 0xaa lee un indice (b|c<<16): colocaba el marcador de vacio y el
			# caso se leia como "nada dibujado". El indice va por _issue_entry_in_b.
			_issue_entry_in_b(0xaa, aid, ZONE_P | (1 << 8))
			for i in 4: duel.frame()
			print("SHOTISSUE op_aa q=%d zone0=%d" % [duel.m.u16(DuelMem.QUEUE_COUNT), CustomDuelOps.zone_id(duel, 0, ZONE_P)])
		"op_66":
			# 0x66 f5493e0: from the deck to monster zone c, presented as a "move" only.
			var cid66 := 2500
			# op_66 lee el indice de a|b<<16 y la zona de c; pasaba el id 2500 en a, que no resuelve.
			_issue_entry_in_a(0x66, cid66, ZONE_P)
			for i in 4: duel.frame()
			print("SHOTISSUE op_66 q=%d zone0=%d" % [duel.m.u16(DuelMem.QUEUE_COUNT), CustomDuelOps.zone_id(duel, 0, ZONE_P)])
		"token_nodefer":
			# Same token, but with the presentation's busy query cleared: defer_object false is the branch row 3
			# fails in, and no existing case reaches it because the presentation always wires the callable.
			_dest_zone = ZONE_P
			_expect_cid = 1920
			duel.card_objects_busy_query = Callable()
			CustomDuelOps.spawn_token(_t, _pp, 0, false)
			print("SHOTNODEFER busy_valid=%s" % str(duel.card_objects_busy_query.is_valid()))
		"gy_revive":
			# Gravekeeper Chief shape: a card reaches the GY, then is Special Summoned out of it.
			_dest_zone = ZONE_P
			CustomDuelOps.move_pile_card(duel, 0, DuelMem.LOC_DECK, 0, 0, CustomDuelOps.LOC_GRAVE, false, false)
		"ghost_repl":
			# Apprentice Magician shape: card A animates into zone 0, A is destroyed while that animation
			# owns the zone, and A's replacement B arrives in the same zone in the same frame.
			_dest_zone = ZONE_P
			CustomDuelOps.special_summon_by_id(duel, 0, 2500)
		"ghost_zone":
			# Apprentice Magician shape: a card is drawn in a zone, then the destroyed card leaves the field.
			_dest_zone = ZONE_P
			CustomDuelOps.special_summon_by_id(duel, 0, 2500)
		"token":
			# El token aparece en la zona 0 (spawn_token(duel, 0, 0, ...)); medir la zona 2 era medir otro sitio.
			_dest_zone = ZONE_P
			_expect_cid = 1920
			var _tk := CustomDuelOps.spawn_token(_t, _pp, 0, false)
			print("SHOTTKDIAG ret=%d eng_z0=%d view_z0_p0=%d view_z0_p1=%d" % [_tk, CustomDuelOps.zone_id(_t, _pp, 0), CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.zone_id(duel, 1, 0)])
	var c2: Vector2 = Geometry.zone(0, _dest_zone, game)
	_crop = Rect2(c2 - Vector2(30, 42), Vector2(60, 84))
	# Card-identity read: which card should be in this zone, and the textures that mean "this card".
	var cid_shot := int(CustomDuelOps.zone_id(duel, 0, _dest_zone))
	if _expect_cid > 0: cid_shot = _expect_cid
	# 0xffff es el centinela de zona vacia, no un id: un caso cuyo op corre DESPUES de este punto
	# (el flute encola tres 0xaa) leia 65535 y comparaba las firmas contra una textura nula, con lo
	# que todo lo dibujado salia UNCLASSIFIED y la celda parecia un fallo del producto.
	if cid_shot <= 0 or cid_shot == 0xffff: cid_shot = 2500
	var zrect := Rect2(c2 - Vector2(60, 84), Vector2(120, 168))
	_scan_root = vp
	_face_tex = CardDB.card_texture(cid_shot, false)
	_mini_tex = CardDB.card_texture(cid_shot, true)
	_back_tex = Assets.texture("common/card/card_ura.png")
	_rowmatch_done = false
	_sig_cache = {}
	_sig_face = _sig(_face_tex)
	_sig_mini = _sig(_mini_tex)
	_sig_back = _sig(_back_tex)
	_row_size = Vector2i.ZERO
	_sig_face_small = ""
	_sig_back_small = ""
	print("SHOTID case=%s cid=%d face_tex=%s back_tex=%s" % [name, cid, str(_face_tex != null), str(_back_tex != null)])
	print("SHOTTEX expect=%d cid_shot=%d tex=%s size=%s" % [_expect_cid, cid_shot, str(_face_tex != null), str(_face_tex.get_size()) if _face_tex != null else "null"])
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
	var unclassified_frames: Array = []
	var identified_frames: Array = []
	var tail_states := []
	var frame_total := FRAMES
	# El resync inactivo del presentador tiene un contador de 90 ticks (4 en net_fast) antes de
	# tocar la mesa: un caso que espera a que la mesa siga a la memoria necesita mas ventana.
	if name == "flute": frame_total = 160
	for f in range(frame_total):
		if name == "gy_revive" and f == 20:
			var gz := CustomDuelOps.special_summon_from_pile(duel, 0, CustomDuelOps.LOC_GRAVE, 0, 0)
			print("GYSUMMON at f=20 zone=%d model_gy=%d" % [gz, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)])
		if name == "card_2556" and f <= 30:
			print("C2556 f=%d mode=%s kids=%d table0=%s mem0=%d rev=%d dst=%s to=%s from=%s frames=%d placed=%s" % [f, str(pres.active.get("mode", "none")), pres.get_child_count(), str(pres.table.field[0][ZONE_P]), CustomDuelOps.zone_id(duel, 0, ZONE_P), int(pres.table.revision), str(pres.active.get("dst", "?")), str(pres.active.get("to_pos", "?")), str(pres.active.get("from_pos", "?")), int(pres.active.get("frames", -1)), str(not pres.active.get("placed", {}).is_empty())])
		if name == "destroy" and f == 40:
			var dk: bool = CustomDuelOps.destroy_zone(duel, 0, ZONE_P)
			print("DESTROYKILL f=40 ok=%s zone_mem=%d gy=%d" % [str(dk), CustomDuelOps.zone_id(duel, 0, ZONE_P), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)])
		if name == "destroy" and f >= 36:
			var pc2: Vector2 = Geometry.GRAVE[0]
			var whole2: Image = vp.get_texture().get_image()
			if f in [46, 47, 48, 49, 52]:
				var wide: Image = whole2.get_region(Rect2i(Rect2(300, 260, 540, 240)))
				wide.save_png("%s/destroy_wide_%d.png" % [out_dir, f])
			var pimg2: Image = whole2.get_region(Rect2i(Rect2(pc2 - Vector2(40, 55), Vector2(80, 110))))
			if _pile_base == null:
				_pile_base = pimg2
				print("PILEINK f=%d base model_gy=%d" % [f, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)])
			else:
				print("PILEINK f=%d ink=%d model_gy=%d zone_mem=%d mode=%s" % [f, _ink_full(pimg2, _pile_base), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), CustomDuelOps.zone_id(duel, 0, ZONE_P), str(pres.active.get("mode", "none"))])
		if name == "slime_panel" and f == 4:
			print("PANELANSWER f=4 dialog_open=%s" % str(not duel.dialog_open.is_empty()))
			_panel_win._request_answer(0)
			# the answer the stub was asked to run, fired here so the flight and the closing panel share a run
			var pidx2: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_HAND, 2588)
			var pz2: int = CustomDuelOps.special_summon_from_pile(_t, _pp, CustomDuelOps.LOC_HAND, pidx2, _pp, true, false)
			print("PANELSUMMON f=4 hand_idx=%d zone=%d" % [pidx2, pz2])
		if name == "slime_panel":
			var pr := _panel_rect()
			var zr2 := Rect2(Geometry.zone(0, _dest_zone, game) - Geometry.FIELD_SIZE * 0.5, Geometry.FIELD_SIZE)
			print("PANELFRAME f=%d panel=%s rect_over_zone=%s zone=%d mem=%d" % [f, str(pr), str(pr.intersects(zr2)), CustomDuelOps.zone_id(duel, 0, _dest_zone), _dest_zone])
		if name == "slime_stale" and f == 20:
			var kd2: bool = CustomDuelOps.send_zone_to_gy(duel, 0, ZONE_P)
			var sidx3: int = CustomDuelOps.find_pile_index_by_id(_t, _pp, CustomDuelOps.LOC_HAND, 2588)
			var sz3: int = CustomDuelOps.special_summon_from_pile(_t, _pp, CustomDuelOps.LOC_HAND, sidx3, _pp, true, false)
			print("STALEKILL f=20 destroyed=%s hand_idx=%d new_zone=%d mem0=%d table0=%s" % [str(kd2), sidx3, sz3, CustomDuelOps.zone_id(duel, 0, ZONE_P), str(pres.table.field[0][ZONE_P])])
		if name == "ghost_repl" and f == 12:
			var kd: bool = CustomDuelOps.send_zone_to_gy(duel, 0, 0)
			var kz: int = CustomDuelOps.special_summon_by_id(duel, 0, 81)
			print("REPLKILL f=12 destroyed=%s replacement_zone=%d model_zone=%d table_zone=%s" % [str(kd), kz, CustomDuelOps.zone_id(duel, 0, ZONE_P), str(pres.table.field[0][ZONE_P])])
		if name == "ghost_zone" and f == 10:
			print("GHOSTKILL ok=%s" % str(CustomDuelOps.send_zone_to_gy(duel, 0, 0)))
		if not pres.busy() and not _no_engine:
			duel.frame()
		_drain()
		var pre_tok := -1
		if name == "token" and f >= 37 and f <= 42:
			pre_tok = int(pres.table.field[0][0].get("card", -1))
		pres.advance(1.0 / 30.0)
		if name == "token" and f >= 37 and f <= 42:
			print("SHOTTOK2 f=%d before_advance=%d after_advance=%d mode=%s eff_frame=%d" % [f, pre_tok, int(pres.table.field[0][0].get("card", -1)), str(pres.active.get("mode", "none")), pres.frame])
		if name == "flute" and f in [0, 5, 60, 120]:
			var fd := []
			_dump_nodes(_scan_root, zrect, fd)
			print("FLUTEDUMP f=%d cid=%d face_tex=%s sig_face=%s table=%s nodes=%s" % [f, cid_shot, str(_face_tex.get_size()) if _face_tex != null else "null", _sig_face, str(pres.table.field[0][0]), str(fd)])
		if name == "flute":
			print("FLUTEPROBE f=%d q=%d busy_valid=%s req=%s mb=%s phase=%d pres_busy=%s z=[%d,%d,%d]" % [f, duel.m.u16(DuelMem.QUEUE_COUNT), str(duel.card_objects_busy_query.is_valid()), str(duel.animation_request_pending()), str(duel.animation_mailbox.pending()), duel.m.u8(0xa13412), str(pres.busy()), CustomDuelOps.zone_id(duel, 0, 0), CustomDuelOps.zone_id(duel, 0, 1), CustomDuelOps.zone_id(duel, 0, 2)])
		if name == "gy_revive" and f >= 18 and f <= 50:
			var ad := []
			_dump_nodes(_scan_root, zrect, ad)
			print("GYDUMP f=%d mode=%s kind=%s card=%s frames=%s t=%s from=%s to=%s hide=%s defer=%s objpl=%s face=%s/%s placed=%s kids=%d nodes=%s" % [f, str(pres.active.get("mode", "none")), str(pres.active.get("kind", "-")), str(pres.active.get("card", -1)), str(pres.active.get("frames", -1)), str(pres.active.get("t", "-")), str(pres.active.get("from", "-")), str(pres.active.get("to", "-")), str(pres.active.get("hide", [])), str(pres.active.get("defer_object", "-")), str(pres.active.get("object_placed", "-")), str(pres.active.get("face_from", "-")), str(pres.active.get("face_to", "-")), str(pres.active.get("placed", {})), pres.get_child_count(), str(ad)])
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
		# Ink alone is a false green: the summon sparkle is drawn at the zone centre and fills this crop by itself.
		# So the card is counted by identity - visible nodes over the zone whose texture is this card.
		var scan := {}
		if _scan_root != null:
			_scan(_scan_root, zrect, cid_shot, scan)
		var card_ink := int(scan.get("face", 0)) + int(scan.get("rows", 0))
		var unknown_ink := int(scan.get("unknown", 0))
		var drawn_any: bool = card_ink > 0 or unknown_ink > 0
		if unknown_ink > 0 and card_ink == 0: unclassified_frames.append(f)
		if card_ink > 0: identified_frames.append(f)
		if OS.get_environment("SHOT_FRAME") == "1" and f in [1, 20, 69]:
			print("FRAME %s f=%d tbl0=%s scan=%s ink=%d" % [name, f, str(pres.table.field[0][_dest_zone]), str(scan), ink])
		if scan.has("row_tex") and _row_size == Vector2i.ZERO:
			var rt: Texture2D = scan["row_tex"]
			if rt != null and rt.get_image() != null:
				_row_size = Vector2i(rt.get_image().get_size())
				_sig_face_small = _sig(_face_tex, _row_size)
				_sig_back_small = _sig(_back_tex, _row_size)
		if card_ink > 0 and not _rowmatch_done:
			_rowmatch_done = true
			print("ROWMATCH %s %s" % [name, _rowmatch(scan)])
		if name == "token" and f >= 36 and f <= 46:
			var dump := []
			_dump_nodes(_scan_root, zrect, dump)
			print("ZONEDUMP f=%d table=%s nodes=%s" % [f, str(pres.table.field[0][_shot_zone]), str(dump)])
		if name == "engine_ss" and f <= 3:
			print("SHOTINK f=%d zone_ink=%d view_ink=%d hides=%s obj=%s" % [f, ink, _ink_full(whole, _view_base), str(pres.hides(Geometry.zone(0, _shot_zone, game))), str(pres.table.field[0][_shot_zone])])
		if name == "ghost_repl" and f >= 10:
			var other := 81 if cid_shot == 2500 else 2500
			var scanB := {}
			var sf := _sig_face
			var sm := _sig_mini
			var sfs := _sig_face_small
			var sbs := _sig_back_small
			_face_tex = CardDB.card_texture(other, false)
			_mini_tex = CardDB.card_texture(other, true)
			_sig_face = _sig(_face_tex)
			_sig_mini = _sig(_mini_tex)
			_sig_face_small = ""
			_scan(_scan_root, zrect, other, scanB)
			_sig_face = sf
			_sig_mini = sm
			_sig_face_small = sfs
			_sig_back_small = sbs
			_face_tex = CardDB.card_texture(cid_shot, false)
			_mini_tex = CardDB.card_texture(cid_shot, true)
			print("GHOSTR f=%d busy=%s mode=%s eff=%d memzone=%d table=%s det_tab=%s det_pres=%s hides=%s inkA(card%d)=%s inkB(card%d)=%s zone_ink=%d" % [
				f, str(pres.busy()), str(pres.active.get("mode", "none")), pres.frame,
				CustomDuelOps.zone_id(duel, 0, ZONE_P), str(pres.table.field[0][ZONE_P]),
				str(pres.table.detached.has("0:0")), str(pres._field_detached.has("0:0")),
				str(pres.hides(Geometry.zone(0, ZONE_P, game))), cid_shot, str(scan), other, str(scanB), ink])
		var view_ink := _ink_full(whole, _view_base)
		var prev_ink := _ink_full(whole.get_region(Rect2i(_preview_rect)), _preview_base)
		if name == "gy_revive":
			print("VEIL f=%d %s" % [f, _veil(img)])
		img.save_png(out_dir.path_join("%s_%03d.png" % [name, f]))
		var small: Image = whole.duplicate()
		var zoom: Image = img.duplicate()
		zoom.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_NEAREST)
		zoom.save_png(out_dir.path_join("%s_zoom_%03d.png" % [name, f]))
		small.resize(525, 300, Image.INTERPOLATE_BILINEAR)
		small.save_png(out_dir.path_join("%s_full_%03d.png" % [name, f]))
		if (name == "gy_revive" or name == "ghost_zone") and f in [0, 10, 11, 20, 26, 36, 41, 60]:
			var pil: Variant = pres.table.piles[0].get(CustomDuelOps.LOC_GRAVE, null)
			var pstr := str(pil)
			if pstr.length() > 260: pstr = pstr.substr(0, 260) + "..."
			print("GHOST %s f=%d busy=%s mode=%s eff=%d model_gy=%d model_top=%d model_zone=%d table_zone=%s detached_0_0=%s detached=%s gy_pile=%s" % [
				name, f, str(pres.busy()), str(pres.active.get("mode", "none")), pres.frame, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE),
				int(DuelCardTable.memory_pile(duel, 0, CustomDuelOps.LOC_GRAVE).get("top", -1)),
				CustomDuelOps.zone_id(duel, 0, ZONE_P), str(pres.table.field[0][ZONE_P]),
				str(pres.table.detached.has("0:0")), str(pres.table.detached), pstr])
		if name == "gy_revive" and f in [0, 19, 20, 21, 25, 30]:
			# The drawn GY pile itself, compared against the same crop on the first frame when the pile was empty.
			var pc: Vector2 = Geometry.GRAVE[0]
			var pimg: Image = whole.get_region(Rect2i(Rect2(pc - Vector2(40, 55), Vector2(80, 110))))
			if _pile_base == null:
				_pile_base = pimg
				print("PILEINK f=%d base_taken model_gy=%d table_pile=%s" % [f, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), str(pres.table.piles[0][CustomDuelOps.LOC_GRAVE])])
			else:
				print("PILEINK f=%d ink_vs_empty=%d model_gy=%d table_pile=%s" % [f, _ink_full(pimg, _pile_base), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), str(pres.table.piles[0][CustomDuelOps.LOC_GRAVE])])
		var zc: Vector2 = Geometry.zone(0, _shot_zone, game)
		var zh: bool = pres.hides(zc)
		var vis := card_ink > 0
		if vis and first_visible < 0: first_visible = f
		if not vis: hidden_run += 1
		if f >= 40: tail_states.append(str(pres.table.field[0][_dest_zone]))
		var mem_now := CustomDuelOps.zone_id(duel, 0, _dest_zone)
		if not drawn_any:
			if f in [3, 45, 50, 69]:
				var zone_nodes := []
				_dump_zone(vp, zrect, zone_nodes)
				print("ZONEDUMP %s f=%d nodes=%d %s" % [name, f, zone_nodes.size(), str(zone_nodes)])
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
		if zh and card_ink > 0: hidden_while_present += 1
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
		print("SHOTFRAME %s f=%d zh=%d ci=%d zi=%d vi=%d pi=%d vis=%d mode=%s mem=%d memzone_empty=%d table_empty=%d detached=%d kids=%d vpkids=%d" % [name, f, 1 if zh else 0, card_ink, ink, view_ink, prev_ink, 1 if vis else 0, mode, mem, 1 if mz_empty else 0, 1 if tz_empty else 0, 1 if det else 0, pres.get_child_count(), vp.get_child_count()])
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
	var canvas_only: bool = identified_frames.is_empty() and not unclassified_frames.is_empty()
	var declared: bool = name in CANVAS_DECLARED
	var verdict := "identified" if not identified_frames.is_empty() else ("canvas_declared" if canvas_only and declared else ("canvas_undeclared" if canvas_only else "nothing_drawn"))
	# invisible_frames == 0 es imposible para cualquier caso con vuelo (los frames previos a la llegada son
	# legitimos), asi que un pass basado en eso leia como fallo sin medir nada. Lo que se mide es el hueco
	# DESPUES de que la carta aparece (post_list) y las cartas presentes que no se dibujan.
	var cell_pass: bool = post_list.is_empty() and hidden_while_present == 0 and copies == 1 and distinct.size() == 1
	if cell_pass and canvas_only and not declared: cell_pass = false
	print("SHOTUNIQ %s dest_zone=%d card=%d copies=%d end_variants=%d last=%s" % [name, _dest_zone, dest_card, copies, distinct.size(), str(pres.table.field[0][_dest_zone])])
	print("CELL %s pass=%d blank=%d blank_frames=%s blank_pre_land=%s blank_post_sync=%s hidden_while_present=%d first_zone_ink=%d unclassified=%d identified=%d verdict=%s" % [name, 1 if cell_pass else 0, invisible_frames, str(blank_list), str(pre_list), str(post_list), hidden_while_present, first_visible, unclassified_frames.size(), identified_frames.size(), verdict])
	_report.append({"case": name, "first": first_visible, "hidden": hidden_run})
