extends Node
## Cell: THE GREEN MARK ON THE SUMMON PILE, and the same mark on the card row inside the pile window,
## on a route that is NOT Fusion.
##
## ASKED FOR BY THE PLAYER (2026-12-14, telegram 126703105, second time): «خلي نقطة خضرا تظهر على رزمة
## الاستدعاء والورقة المتاح استدعيها لما يكون هناك طريقة للاستدعاء الخاص وليس الدمج فقط».
##
## THE ROUTE THIS CELL STANDS ON. 2554 Egyptian God Slime is in the Extra Deck and is summoned by TRIBUTING a
## Level 10 Aqua with 0 ATK (custom_effects_monsters_1.gd:266, _find_god_slime_tribute :4048). No
## Polymerization, no Fusion Summon: it is the "not Fusion only" case in his words, and it is the card whose
## alternate route the other lane is chasing. 2588 Guardian Slime is the tribute it wants.
##
## WHAT IT READS
##   state   DuelPortF.extra_deck_summonable - the same list the pile menu offers from.
##   board   the mark sprite the board draw added: a Sprite2D with a material whose modulate is green.
##   pixels  the frame itself, sampled where the sprite is, so a mark that is created but never drawn
##           cannot pass.
##
## ARMS
##   A MARK_ON     Guardian Slime out, 2554 in the Extra Deck, Main 1, turn 0 -> mark, and the frame is green
##                 where the sprite is.
##   B MARK_OFF    the same Extra Deck with a Level 7 Dragon out -> no mark, and the frame is not green there.
##   C PHASE_GATE  the A board in the Battle Phase -> no mark: the dot must not be lit where the tap would
##                 open nothing (the pile's own offer is gated on the Main phases, duel_port_m.gd f5710d0).
##   D CARD_ROW    the real list window on the A board: the row of 2554 carries the mark, and on the B board
##                 it does not. This arm reads the window's own predicate; see its LIMIT line.
##
## RUN
##   xvfb-run -a <godot> --path game res://tests/extra_deck_mark_cell.tscn -- --data=<data root> [--out=dir]

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const LIST_WINDOW := preload("res://scenes/duel/duel_list_window.gd")
const ExtraMark := preload("res://scenes/duel/extra_mark.gd")

const SLIME := 2554
const GUARDIAN := 2588
const DRAGON := 81
const PHASE_MAIN1 := 2
const PHASE_BATTLE := 3
const VIEW := Vector2i(1050, 600)

var _fails := 0
var _duel: Duel
var _viewer: Node2D
var _vp: SubViewport
var _out := "/tmp/markshots"


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


## The board: one field card for p0, one Extra Deck card, and the turn/phase byte the port itself reads.
func _place(field_id: int, phase: int) -> void:
	var pl0 := DuelMem.pl(0)
	# Field: zone 0, face up.
	var zone := DuelMem.zone(0, 0)
	_duel.m.set_u16(zone, _duel.f401ad0(field_id) & 0xfff)
	_duel.m.set_u8(zone + 6, 0x02)
	for z in range(1, 11):
		_duel.m.set_u16(DuelMem.zone(0, z), 0)
		_duel.m.set_u8(DuelMem.zone(0, z) + 6, 0)
	# Extra Deck: exactly one card.
	_duel.m.set_u8(pl0 + DuelMem.P_FUSION_N, 1)
	_duel.m.set_u32(CustomDuelOps.pile_addr(_duel, 0, CustomDuelOps.LOC_FUSION, 0), _duel.f401ad0(SLIME) & 0xfff)
	# Turn player 0, phase as asked.
	_duel.m.set_u8(0xa133f2, (phase << 1) | 0)
	_viewer._visual.table.sync_from_memory(_duel)
	_viewer._redraw()
	for i in 6:
		_viewer._visual.advance(1.0 / 30.0)
	_viewer._redraw()


## The marks the board draw left on its own board node: the sprite the mark adds, counted the way the
## harness's frame reader counts it (a Sprite2D with a material, modulate green).
func _board_marks() -> Array:
	var out: Array = []
	for c in _viewer._board.get_children():
		if c is Sprite2D and (c as Sprite2D).material != null:
			var m: Color = (c as Sprite2D).modulate
			if m.g > 0.9 and m.r < 0.5 and m.b < 0.6:
				out.append(c)
	return out


## Save the frame and sample the pixels where the mark says it is. A mark that exists as a node but is not
## in the picture fails here, which is the difference between "wired" and "on screen".
func _shoot(name: String) -> Dictionary:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	if img == null or img.get_width() <= 0:
		return {"saved": false}
	var path := _out.path_join(name + ".png")
	img.save_png(path)
	var res := {"saved": true, "path": path, "size": img.get_size(), "green": 0, "sample": Color(0, 0, 0)}
	var marks := _board_marks()
	if not marks.is_empty():
		var s: Sprite2D = marks[0]
		var p := Vector2i(s.global_position)
		res["sample"] = img.get_pixel(p.x, p.y)
		res["at"] = p
		# Count the green pixels around the sprite: one antialiased dot is dozens, not one.
		var n := 0
		for y in range(maxi(0, p.y - 10), mini(img.get_height(), p.y + 11)):
			for x in range(maxi(0, p.x - 10), mini(img.get_width(), p.x + 11)):
				var c := img.get_pixel(x, y)
				if c.g > 0.55 and c.r < 0.45 and c.g - c.r > 0.25:
					n += 1
		res["green"] = n
	return res


func _greenish(c: Color) -> bool:
	return c.g > 0.55 and c.r < 0.45 and (c.g - c.r) > 0.25


## The row dot, PHOTOGRAPHED. LIMIT, and it is the reason this function exists rather than a plain shot of the
## window: the window's own frame art and layout live in the player's imported data pack (yugi/duel/list/*),
## which this box does not have, so Assets.texture() returns null and the real window draws NOTHING here - not
## the frame and not the cards. The stand-in is a flat panel of the window's own declared size (421x170,
## duel_list_window.gd:76), so that the row-dot code path EXECUTES. The rows, the card art, the slot geometry
## and the dot are the product's. Read the picture as "the row dot is painted, in the right place, on the
## right card", not as a picture of the window's frame.
func _window_shot(name: String) -> Dictionary:
	_duel.f407580(0, CustomDuelOps.LOC_FUSION, 0, 0)
	var w := LIST_WINDOW.new()
	w.setup(self, _duel, "yugi")
	var stand_in := Image.create(421, 170, false, Image.FORMAT_RGBA8)
	stand_in.fill(Color(0.13, 0.13, 0.15, 1.0))
	w.set("_window_tex", ImageTexture.create_from_image(stand_in))
	_vp.add_child(w)
	for i in 60:
		await get_tree().process_frame
		if int(w.get("t")) == 0:
			break
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = _vp.get_texture().get_image()
	var path := _out.path_join(name + ".png")
	img.save_png(path)
	var at: Vector2i = Vector2i(w.call("_slot_pos", 0)) + Vector2i(18, -28)
	var res := {"path": path, "at": at, "green": 0, "sample": Color(0, 0, 0)}
	var n := 0
	for y in range(at.y - 12, at.y + 13):
		for x in range(at.x - 12, at.x + 13):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			if _greenish(img.get_pixel(x, y)):
				n += 1
	res["green"] = n
	res["sample"] = img.get_pixel(at.x, at.y)
	w.queue_free()
	_duel.list_open = {}
	return res


## The list window's own answer for one row: the predicate its _draw calls before it paints the dot.
func _window_rows(mark_rows: bool) -> String:
	# Open the engine's own list for the Extra Deck exactly as the pile tap does when the pile does NOT offer
	# (duel_port_m.gd f571330 -> f407580(p, 12, 0, 0), view-only mode 0). The window reads duel.list_open.
	_duel.f407580(0, CustomDuelOps.LOC_FUSION, 0, 0)
	var w := LIST_WINDOW.new()
	w.setup(self, _duel, "yugi")
	add_child(w)
	for i in 40:
		await get_tree().process_frame
		if int(w.get("t")) == 0:
			break
	var rows := int(_duel.f4073e0())
	var marked: Array = []
	var unmarked: Array = []
	for i in mini(rows, 5):
		var ix: int = _duel.f4073f0(i)
		if bool(w.call("_extra_has_mark", ix)):
			marked.append(_duel.cards.id_of(ix) & 0xffff)
		else:
			unmarked.append(_duel.cards.id_of(ix) & 0xffff)
	var line := "rows=%d marked=%s unmarked=%s window_tex=%s" % [
		rows, str(marked), str(unmarked), "null" if w.get("_window_tex") == null else "loaded"]
	w.queue_free()
	_duel.list_open = {}
	return line


func _run() -> void:
	var data := _arg("data")
	_out = _arg("out", _out)
	DirAccess.make_dir_recursive_absolute(_out)
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/bin and common/duel>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	_duel = Duel.create(data, "yugi")
	if _duel == null:
		print("!! Duel.create failed on %s" % data)
		get_tree().quit(2)
		return
	_vp = SubViewport.new()
	_vp.size = VIEW
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_viewer = VIEWER.new("yugi", "replay")
	_viewer._duel = _duel
	_vp.add_child(_viewer)
	if _viewer._visual == null:
		_viewer._setup_presentation()
	_viewer._visual.reset(_duel)
	print("== MARK stood up on %s" % data)

	# ---- A: the route exists (Tribute, not Fusion).
	_place(GUARDIAN, PHASE_MAIN1)
	var pile_n: int = CustomDuelOps.pile_count(_duel, 0, CustomDuelOps.LOC_FUSION)
	var pile_id: int = _duel.cards.id_of(CustomDuelOps.pile_idx(_duel, 0, CustomDuelOps.LOC_FUSION, 0)) & 0xffff
	print("A PRE extra_deck=%d top=%d summonable=%s feasible=%s" % [
		pile_n, pile_id, str(_duel.extra_deck_summonable(0)), str(_duel.extra_deck_feasible(0))])
	_check("A the Extra Deck holds 2554 and the resolver names it summonable",
		pile_n == 1 and pile_id == SLIME and bool(_duel.extra_deck_summonable(0)),
		"pile=%d top=%d summonable=%s" % [pile_n, pile_id, str(_duel.extra_deck_summonable(0))])
	var a_marks := _board_marks()
	var a_shot: Dictionary = await _shoot("A_mark_on")
	print("A SHOT %s marks=%d green_px=%d sample=%s at=%s" % [
		str(a_shot.get("path", "none")), a_marks.size(), int(a_shot.get("green", 0)),
		str(a_shot.get("sample", Color(0, 0, 0))), str(a_shot.get("at", Vector2i.ZERO))])
	_check("A the mark is on the pile", a_marks.size() == 1, "marks=%d" % a_marks.size())
	_check("A the mark is in the frame, green, where the sprite says it is",
		bool(a_shot.get("saved", false)) and _greenish(a_shot.get("sample", Color(0, 0, 0))) and int(a_shot.get("green", 0)) >= 40,
		"green_px=%d sample=%s" % [int(a_shot.get("green", 0)), str(a_shot.get("sample", Color(0, 0, 0)))])

	# ---- D: the same board, the real list window, the row of 2554.
	print("D WINDOW_ROWS %s" % await _window_rows(true))
	var e_shot: Dictionary = await _window_shot("E_card_mark_on")
	print("E SHOT %s at=%s green_px=%d sample=%s" % [str(e_shot.get("path")), str(e_shot.get("at")),
		int(e_shot.get("green", 0)), str(e_shot.get("sample"))])
	_check("E the row of the summonable card carries the dot, in the frame",
		int(e_shot.get("green", 0)) >= 40 and _greenish(e_shot.get("sample", Color(0, 0, 0))),
		"green_px=%d sample=%s" % [int(e_shot.get("green", 0)), str(e_shot.get("sample", Color(0, 0, 0)))])

	# ---- B: the same pile, no material on the field.
	_place(DRAGON, PHASE_MAIN1)
	print("B PRE summonable=%s feasible=%s" % [str(_duel.extra_deck_summonable(0)), str(_duel.extra_deck_feasible(0))])
	var b_marks := _board_marks()
	var b_shot: Dictionary = await _shoot("B_mark_off")
	print("B SHOT %s marks=%d green_px=%d sample=%s at=%s" % [
		str(b_shot.get("path", "none")), b_marks.size(), int(b_shot.get("green", 0)),
		str(b_shot.get("sample", Color(0, 0, 0))), str(b_shot.get("at", Vector2i.ZERO))])
	_check("B nothing in the pile is summonable and no mark is drawn", b_marks.size() == 0 and not bool(_duel.extra_deck_summonable(0)),
		"marks=%d summonable=%s" % [b_marks.size(), str(_duel.extra_deck_summonable(0))])
	_check("B the frame carries no green dot where A had one",
		int(b_shot.get("green", 0)) < 5, "green_px=%d" % int(b_shot.get("green", 0)))
	print("D WINDOW_ROWS_CONTROL %s" % await _window_rows(false))
	var f_shot: Dictionary = await _window_shot("F_card_mark_off")
	print("F SHOT %s at=%s green_px=%d sample=%s" % [str(f_shot.get("path")), str(f_shot.get("at")),
		int(f_shot.get("green", 0)), str(f_shot.get("sample"))])
	_check("F the same row carries no dot when the route is gone",
		int(f_shot.get("green", 0)) < 5, "green_px=%d" % int(f_shot.get("green", 0)))

	# ---- C: the route exists but the phase does not offer it.
	_place(GUARDIAN, PHASE_BATTLE)
	var c_marks := _board_marks()
	print("C PRE summonable=%s phase=%d marks=%d" % [
		str(_duel.extra_deck_summonable(0)), (_duel.m.u8(0xa133f2) >> 1) & 7, c_marks.size()])
	_check("C the state is still summonable in the Battle Phase", bool(_duel.extra_deck_summonable(0)),
		"summonable=%s" % str(_duel.extra_deck_summonable(0)))
	_check("C the mark stays dark where the pile offers nothing", c_marks.size() == 0, "marks=%d" % c_marks.size())

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
