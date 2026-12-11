extends Node
## Dev tool (tests/ is excluded from builds): walk the real screens of the game and save screenshots.
##   godot --path game res://tests/ui_driver/ui_walk.tscn -- --data=... --storage=... --ui=/abs/steps.json --shots=/abs/dir
## steps.json: {"boot":"launcher"|"title:yugi"|"title:kaiba"|"title:joey","steps":[...]}
## steps: {"wait":frames} {"shot":"name"} {"click":[x,y]} {"rclick":[x,y]} {"move":[x,y]} {"key":"Return"}
##        {"eval":"expr over s (screen), g (Game)"} {"log":"text"} {"waitfor":"expr over s,g","max":frames}
var _steps: Array = []
var _i := 0
var _wait := 0
var _shots := "/tmp/shots"
var _started := false
var _fails := 0
var _dlg_reader_note_done := false
var _dlg_mismatch_note_done := false


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	# El driver sigue avanzando con el arbol pausado: asi se puede congelar el duelo y sacar
	# el mismo fotograma con el panel encendido y apagado.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.call_deferred()


func _start() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("ui")))
	if not parsed is Dictionary:
		printerr("WALK: cannot read steps")
		get_tree().quit(2)
		return
	if parsed.has("lang"):
		Assets.set_language(str(parsed["lang"]))
	if parsed.has("fast_play"):
		LauncherSettings.fast_play = bool(parsed["fast_play"])
	_shots = _arg("shots", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(_shots)
	_steps = parsed.get("steps", [])
	var boot: String = str(parsed.get("boot", "launcher"))
	if boot == "launcher":
		Game.open_launcher()
	elif boot.begins_with("title:"):
		Game.open_title(boot.substr(6))
	elif boot.begins_with("duel:"):
		Game.start_normal_duel(boot.substr(5))
	elif boot.begins_with("nduel:"):
		Game.open_normal_duel(boot.substr(6))
	elif boot.begins_with("janken:"):
		Game.open_janken(boot.substr(7))
	elif boot.begins_with("pack_import") or boot.begins_with("pack_replace"):
		# pack_import / pack_replace, optionally suffixed ":ar" (or another lang) to force the UI language
		# before the screen is built: his screenshots are Arabic and the desktop default is not.
		var parts := boot.split(":")
		if parts.size() > 1:
			Assets.lang = parts[1]
			print("WALK: lang forced to ", Assets.lang)
		var su: Control = load("res://scenes/launcher/android_content_setup.gd").new()
		su.replace = boot.begins_with("pack_replace")
		Game.goto(su)
	elif boot.begins_with("call:"):
		var ex := Expression.new()
		if ex.parse(boot.substr(5), ["g"]) == OK:
			print("WALK boot call -> ", str(ex.execute([Game], self)))
	print("WALK: boot ", boot)
	_started = true


func _find_button(n: Node, text: String, exact: bool) -> Button:
	if n is Button and (n as Button).is_visible_in_tree():
		var t := (n as Button).text
		if (exact and t == text) or (not exact and t.contains(text)):
			return n
	for c in n.get_children():
		var r := _find_button(c, text, exact)
		if r != null:
			return r
	return null


func _collect_buttons(n: Node, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and (n as Button).text != "":
		out.append((n as Button).text)
	for c in n.get_children():
		_collect_buttons(c, out)


func _screen() -> Node:
	return Game._screen


## --- Stable accessors -------------------------------------------------------------------
## Game._screen is not always the node that owns the duel while a modal dialog or a list
## window is up, so an eval written as s._duel goes blind at exactly the moment the thing
## under test appears. These follow the owner instead of the current screen: they search the
## tree for the node whose _duel is set. Usable from any {"eval": ...} or {"waitfor": ...}
## step as duel(), dlg(), dlg_list(); they take no arguments and never fail.

func duel_screen() -> Node:
	return _find_duel_owner(get_tree().root)


func _find_duel_owner(n: Node) -> Node:
	if n.get("_duel") != null:
		return n
	for c in n.get_children():
		var r := _find_duel_owner(c)
		if r != null:
			return r
	return null


## The live duel object, whatever is on top of it.
func duel() -> Variant:
	var scr := duel_screen()
	return null if scr == null else scr.get("_duel")


## The dialog that is up right now as the engine's own dictionary, or {} when none is up.
## Keys are the engine's: "msg", "type", "literal", "subs", "buttons", "default", ...
## THIS IS NOT THE DRAWN BOX. The engine's dialog_open reads EMPTY while a drawn box is on screen
## (measured 2026-12-10 on Polymerization: five boxes, dlg()/dlg_list() empty through all of them), so a
## cell gated on dlg() answers "nothing was asked" for a box that is plainly visible. For a drawn box read
## box_text_full().text / .lines. The two lines this prints exist so a log says which reader answered.
func dlg() -> Dictionary:
	var d = duel()
	if d == null:
		return {}
	var o = d.get("dialog_open")
	var r: Dictionary = o if o is Dictionary else {}
	if not _dlg_reader_note_done:
		_dlg_reader_note_done = true
		print("WALK dlg() reads duel.dialog_open (the engine dict), NOT the drawn box; a drawn box can be on screen with this empty - read box_text_full() for that")
	if r.is_empty() and _drawn_box() != null and not _dlg_mismatch_note_done:
		# Once, not per frame: a waitfor that calls dlg() would otherwise print this on every frame of a
		# stalled run and bury the lines the run exists for.
		_dlg_mismatch_note_done = true
		print("WALK dlg() returned {} while a drawn box IS on screen: read box_text_full().text / .lines, not dlg()")
	return r


## The list window that is up right now (duel.list_open), or {} when none is up.
func dlg_list() -> Dictionary:
	var d = duel()
	if d == null:
		return {}
	var o = d.get("list_open")
	return o if o is Dictionary else {}


## Every Control under the current screen: name, class, rect, and whether it is inside the viewport.
## For naming a stray element instead of describing it.
func controls() -> Array:
	var out: Array = []
	var vp := get_viewport().get_visible_rect()
	_collect_controls(get_tree().root, out, vp)
	return out


func _collect_controls(n: Node, out: Array, vp: Rect2) -> void:
	if n is Control and (n as Control).is_visible_in_tree():
		var c := n as Control
		var r := c.get_global_rect()
		out.append({"name": c.name, "cls": c.get_class(), "x": int(r.position.x), "y": int(r.position.y),
			"w": int(r.size.x), "h": int(r.size.y),
			"inside": vp.encloses(r), "text": (c.text if c is Button or c is Label else "")})
	for ch in n.get_children():
		_collect_controls(ch, out, vp)


## Convenience for the arrival assert and for lanes reading the board with a dialog open.
func lp() -> Array:
	var scr := duel_screen()
	if scr == null or not scr.has_method("_shown_lp"):
		return []
	return scr._shown_lp()


## Read-only board read for asserts: what the engine itself holds in each pile and zone right
## now, so a step file can say "Polymerization is in the S/T zone" instead of describing a
## screenshot. Player 0 is the human; pass 1 for the opponent. Empty when no duel is up.
func board(p := 0) -> Dictionary:
	var d = duel()
	if d == null:
		return {}
	var mon: Array = []
	var mon_fd: Array = []
	var atk: Array = []
	var dfn: Array = []
	var st: Array = []
	var st_fd: Array = []
	var hand_ids: Array = []
	var grave_ids: Array = []
	for z in range(0, 5):
		mon.append(CustomDuelOps.zone_id(d, p, z))
		mon_fd.append(CustomDuelOps.zone_id(d, p, z) != 0 and not CustomDuelOps.is_face_up(d, p, z))
		atk.append(CustomDuelOps.eff_atk(d, p, z))
		dfn.append(CustomDuelOps.eff_def(d, p, z))
	for z in range(5, 10):
		var sid: int = CustomDuelOps.zone_id(d, p, z)
		st.append(sid)
		st_fd.append(sid != 0 and not CustomDuelOps.is_face_up(d, p, z))
	for i in range(0, CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_HAND)):
		hand_ids.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_entry(d, p, CustomDuelOps.LOC_HAND, i) & 0xfff))
	for i in range(0, CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_GRAVE)):
		grave_ids.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_entry(d, p, CustomDuelOps.LOC_GRAVE, i) & 0xfff))
	return {
		"p": p,
		"hand": CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_HAND),
		"hand_ids": hand_ids,
		"grave": CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_GRAVE),
		"grave_ids": grave_ids,
		"deck": CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_DECK),
		"fusion": CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_FUSION),
		"banish": CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_BANISH),
		"mon": mon, "mon_fd": mon_fd, "atk": atk, "def": dfn,
		"st": st, "st_fd": st_fd,
		"lp": lp(),
	}


## Punto del lienzo (800x600) -> pixeles de la ventana. El proyecto estira el lienzo al tamaño de la
## ventana (stretch canvas_items, aspect keep) y Input.parse_input_event trabaja en pixeles de
## ventana: un punto del lienzo usado tal cual cae corto en cualquier ventana que no sea 800x600, y
## el clic no llega a su objetivo.
func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _process(_dt: float) -> void:
	if not _started:
		return
	if _wait > 0:
		_wait -= 1
		return
	if _i >= _steps.size():
		print("WALK: done, %d failed" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	var st: Dictionary = _steps[_i]
	_i += 1
	if st.has("wait"):
		_wait = int(st["wait"])
	elif st.has("shot"):
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s.png" % [_shots, str(st["shot"])]
		img.save_png(path)
		print("WALK: shot ", path)
	elif st.has("pause"):
		get_tree().paused = bool(st["pause"])
		print("WALK: paused ", get_tree().paused)
	elif st.has("log"):
		print("WALK: ", st["log"])
	elif st.has("setprop"):
		# {"setprop":["card_test_scenario", {...}]}: set a Game property before entering a screen.
		# DEV ONLY, same contract as the rest of this driver: it lets a real duel start from a
		# scenario (DuelScenario.from_dict reads Game.card_test_scenario) instead of a drawn hand.
		var pair: Array = st["setprop"]
		Game.set(str(pair[0]), pair[1])
		print("WALK: setprop ", str(pair[0]))
	elif st.has("click") or st.has("rclick") or st.has("move"):
		var which := "click" if st.has("click") else ("rclick" if st.has("rclick") else "move")
		var pos := Vector2(float(st[which][0]), float(st[which][1]))
		var at := _to_window(pos)
		print("CLICK canvas=", pos, " window=", at, " button=", which)
		var mm := InputEventMouseMotion.new()
		mm.position = at
		mm.global_position = at
		Input.parse_input_event(mm)
		if which != "move":
			var b := InputEventMouseButton.new()
			b.position = at
			b.global_position = at
			b.button_index = MOUSE_BUTTON_LEFT if which == "click" else MOUSE_BUTTON_RIGHT
			b.pressed = true
			Input.parse_input_event(b.duplicate())
			var b_up: InputEventMouseButton = b.duplicate()
			b_up.pressed = false
			get_tree().create_timer(0.12).timeout.connect(func() -> void: Input.parse_input_event(b_up))
	elif st.has("press_at") or st.has("release_at") or st.has("move_to"):
		# {"press_at":[x,y]} / {"release_at":[x,y]} / {"move_to":[x,y]}: the press and the release as SEPARATE steps, so
		# the pointer can move between them. The click step below cannot express that - it sends a motion, a press, and then
		# schedules the release 0.12s later AT THE SAME POINT - so a row read at press and a row read at release produce the
		# same run, and a clean run from it would only show that a same-point click works. Whether the picker takes the row
		# at press or at release is the live theory about the reported wrong-card bug (press row N, move to row M, release:
		# M's card arriving means release-read, N's means press-read), and a driver that cannot move between the two cannot
		# test it. No timer and no restructuring: each step is one event, the step file decides the order and the gap.
		var pkey := "press_at" if st.has("press_at") else ("release_at" if st.has("release_at") else "move_to")
		var ppos := Vector2(float(st[pkey][0]), float(st[pkey][1]))
		var pat := _to_window(ppos)
		print("WALK ", pkey, " canvas=", ppos, " window=", pat)
		var pmm := InputEventMouseMotion.new()
		pmm.position = pat
		pmm.global_position = pat
		Input.parse_input_event(pmm)
		if pkey != "move_to":
			var pb := InputEventMouseButton.new()
			pb.position = pat
			pb.global_position = pat
			pb.button_index = MOUSE_BUTTON_LEFT
			pb.pressed = (pkey == "press_at")
			Input.parse_input_event(pb)
	elif st.has("key"):
		var k := InputEventKey.new()
		k.keycode = OS.find_keycode_from_string(str(st["key"]))
		if k.keycode == 0:
			_fails += 1
			print("WALK FAIL unknown key ", str(st["key"]))
		k.physical_keycode = k.keycode
		k.pressed = true
		Input.parse_input_event(k)
		var k2 := k.duplicate()
		k2.pressed = false
		get_tree().create_timer(0.12).timeout.connect(func() -> void: Input.parse_input_event(k2))
	elif st.has("press") or st.has("press_contains"):
		var want := str(st.get("press", st.get("press_contains", "")))
		var exact := st.has("press")
		var hit := _find_button(get_tree().root, want, exact)
		print("WALK press ", want, " -> ", "found" if hit != null else "NOT FOUND")
		if hit != null:
			hit.emit_signal("pressed")
		else:
			_fails += 1
	elif st.has("buttons"):
		var names: Array = []
		_collect_buttons(get_tree().root, names)
		print("WALK buttons: ", str(names))
	elif st.has("waitfor"):
		var ex2 := Expression.new()
		var ok2 := false
		if ex2.parse(str(st["waitfor"]), ["s", "g"]) == OK:
			var r2 = ex2.execute([_screen(), Game], self)
			ok2 = (not ex2.has_execute_failed()) and bool(r2)
		var left: int = int(st.get("_left", st.get("max", 600)))
		if not ok2 and left > 0:
			st["_left"] = left - 1
			_i -= 1
		else:
			print("WALK: waitfor ", "ok" if ok2 else "TIMEOUT", " ", str(st["waitfor"]))
			if not ok2:
				_fails += 1
	elif st.has("eval"):
		var ex := Expression.new()
		if ex.parse(str(st["eval"]), ["s", "g"]) == OK:
			var r = ex.execute([_screen(), Game], self)
			print("WALK eval: ", str(st["eval"]), " -> ", str(r).substr(0, 400))
			if ex.has_execute_failed():
				_fails += 1
				print("WALK FAIL eval ", str(st["eval"]))
		else:
			_fails += 1
			print("WALK FAIL parse ", ex.get_error_text())


## --- Drawn-window accessors ---------------------------------------------------------------
## The engine's message/selection boxes and its list window are DRAWN, not Controls: they never
## appear in controls(), and the engine's own dialog_open / list_open dictionaries read EMPTY
## while one is on screen. An eval or waitfor gated on dlg() therefore reads "nothing happened"
## while a box is plainly visible - measured on the Polymerization row, where dlg(), dlg_text()
## and dlg_list() all read empty through five boxes. These read the drawn nodes themselves.
## Read-only: they never press anything.

## The drawn box's own text and its children as {text, nodes}. {} when no box is up.
## Gate a step on the box's own words, not on a sleep:
##   {"waitfor": "\"Fusion material\" in str(box_rects())"}
func box_rects() -> Dictionary:
	var box: Variant = _var_value("_dialog_box")
	if box == null or not is_instance_valid(box):
		return {}
	var out: Array = []
	_walk_rects(box, out, 0)
	return {"text": str(box.get("_text")) if box.get("_text") != null else "", "nodes": out}


func _walk_rects(n: Node, out: Array, depth: int) -> void:
	if depth > 3:
		return
	for c in n.get_children():
		var e := {"name": str(c.name), "cls": c.get_class()}
		if c is Control:
			e["rect"] = (c as Control).get_global_rect()
		elif c is Node2D:
			e["pos"] = (c as Node2D).global_position
		if c is Label:
			e["text"] = (c as Label).text
		out.append(e)
		_walk_rects(c, out, depth + 1)


## The drawn box's FULL text and the lines it was built from, in one call, or present=false when no box is up.
## box_rects() returns the box's own _text plus one entry per Label child, so a caller that reads the first
## Label answers with the FIRST LINE of a multi-line box - measured 2026-12-10 on a two-line box ("Your
## opponent has declared battle." / "Do you wish to activate a Quick-play Spell or Trap card?"), where a
## first-line read said the card never asked and the trap was reported as never offered. It was offered.
## .text is the box's own text; .lines splits it; .labels are the Label children in draw order.
## .reader NAMES the reader that answered (2026-12-11): "drawn:_dialog_box._text" here, "none" when no box is up.
## The harness has the same field on its own accessor (engine:dialog_open.literal, pack:dlg_<lang>.json[i]), so a log
## line from either side can say which of the three objects the sentence it quotes came from. They are not
## interchangeable and a cell that quotes one as if it were another is the "box text" failure this row exists for.
func box_text_full() -> Dictionary:
	var box := _drawn_box()
	if box == null:
		return {"text": "", "lines": [], "labels": [], "present": false, "reader": "none"}
	var out: Array = []
	_walk_rects(box, out, 0)
	var labels: Array = []
	for e in out:
		if (e as Dictionary).has("text"):
			labels.append(str((e as Dictionary)["text"]))
	var full: String = str(box.get("_text")) if box.get("_text") != null else ""
	var lines: Array = Array(full.split("\n")) if full != "" else []
	if lines.is_empty() and not labels.is_empty():
		lines = labels.duplicate()
	return {"text": full, "lines": lines, "labels": labels, "present": true, "reader": "drawn:_dialog_box._text"}


## The drawn box node itself, or null. The screen that owns it is not always _screen(): the margins host
## also carries _duel, which is why this goes through _var_value().
func _drawn_box() -> Node:
	var b: Variant = _var_value("_dialog_box")
	return b if b != null and is_instance_valid(b) else null

## The drawn list window's slots as [{i, id, pos}], pos = canvas centre of the slot.
## Ids come from the duel's own pile calls, so a click lands on the card by ID rather than on a
## fixed point: the hand row and the list row both shift with how many cards are in them.
func list_slots() -> Array:
	var out: Array = []
	var w := _list_window()
	var d = duel()
	if w == null or d == null:
		return out
	var n: int = int(d.call("f4073e0"))
	var row := int(w.get("row"))
	for i in 8:
		if row + i >= n:
			break
		var id: int = int(d.call("f4073f0", row + i))
		if id == 0:
			continue
		out.append({"i": i, "id": id, "pos": Vector2(w.call("_slot_pos", i))})
	return out


## Canvas centre of the list window slot holding this card id, or (-1,-1) when it is not listed.
func list_slot_for(id: int) -> Vector2:
	for e in list_slots():
		if int(e["id"]) == int(id):
			return e["pos"]
	return Vector2(-1, -1)


func _list_window() -> Node:
	var w: Variant = _var_value("_list_window")
	return w if w != null and is_instance_valid(w) else null


## The value of a property on whichever node owns it: the current screen first, then a tree search.
## The screen that owns a box or a list window is not always the one _screen() returns, because the
## margins host also carries _duel.
func _var_value(v: String) -> Variant:
	var scr := _screen()
	if scr != null and is_instance_valid(scr) and scr.get(v) != null:
		return scr.get(v)
	var owner := _find_var_owner(get_tree().root, v)
	return null if owner == null else owner.get(v)


func _find_var_owner(n: Node, v: String) -> Node:
	if n.get(v) != null:
		return n
	for c in n.get_children():
		var r := _find_var_owner(c, v)
		if r != null:
			return r
	return null


## PROBE (FLIP/2660 lane, tests only): board placement + the damage-calculation hook the harness
## drives as act kind "damage_calc", called on the REAL duel so the real scene draws whatever box
## the custom layer opens. Plus a per-frame tick that reads box_text_full().present - the only
## witness for a drawn box (dialog_open reads 0 through a whole battle).
var _zz_n := 0
var _zz_first := -1

func zz_place(p: int, z: int, cid: int, faceup: bool) -> String:
	var d = duel()
	if d == null:
		return "ZZ no duel"
	var idx: int = d.cards.index_of(cid)
	if idx <= 0:
		return "ZZ no index for %d" % cid
	d.m.set_u16(DuelMem.zone(p, z), idx)
	d.m.set_u16(DuelMem.zone(p, z) + PublicView.ZONE_FLAGS, 2 if faceup else 0)
	return "ZZ place p%d z%d id=%d idx=%d zone_now=%d" % [p, z, cid, idx, CustomDuelOps.zone_id(d, p, z)]

func zz_dmg(ap: int, az: int, dp: int, dz: int) -> String:
	var d = duel()
	if d == null:
		return "ZZ no duel"
	CustomCardEffects.on_damage_calc(d, ap, az, dp, dz)
	return "ZZ dmg ap=%d az=%d dp=%d dz=%d dialog=%s" % [ap, az, dp, dz, str(d.dialog_open).substr(0, 160)]

func zz_tick() -> String:
	_zz_n += 1
	var b := box_text_full()
	var d = duel()
	var atk := -1
	var lp0 := -1
	if d != null:
		atk = CustomDuelOps.eff_atk(d, 0, 0)
		lp0 = CustomDuelOps.get_lp(d, 0)
	var pr := bool(b.get("present", false))
	if pr and _zz_first < 0:
		_zz_first = _zz_n
	return "TICK n=%d present=%s first=%d atk0=%d lp0=%d text=%s" % [_zz_n, str(pr), _zz_first, atk, lp0, str(b.get("text", "")).substr(0, 50)]

func zz_box() -> String:
	var r := box_rects()
	var nodes: Array = r.get("nodes", [])
	var out: Array = []
	for e in nodes:
		var d: Dictionary = e
		var bits: String = "%s/%s" % [str(d.get("name", "")), str(d.get("cls", ""))]
		if d.has("rect"):
			bits += " rect=%s" % str(d["rect"])
		if d.has("pos"):
			bits += " pos=%s" % str(d["pos"])
		if d.has("text"):
			bits += " text=%s" % str(d["text"]).substr(0, 24)
		out.append(bits)
	return "BOX n=%d :: %s" % [nodes.size(), " | ".join(out)]

func zz_flip(p: int, z: int) -> String:
	var d = duel()
	if d == null:
		return "ZZ no duel"
	var before := CustomDuelOps.zone_id(d, p, z)
	d.f54d420(p, z, 1, 1, 0)
	return "ZZ flip p%d z%d before=%d after=%d dialog=%s" % [p, z, before, CustomDuelOps.zone_id(d, p, z), str(d.dialog_open).substr(0, 180)]

func zz_state() -> String:
	var d = duel()
	if d == null:
		return "ZZ no duel"
	var f0: Array = []
	var f1: Array = []
	for z in 5:
		var a := CustomDuelOps.zone_id(d, 0, z)
		if a != 0:
			f0.append("%d:%d" % [z, a])
		var b := CustomDuelOps.zone_id(d, 1, z)
		if b != 0:
			f1.append("%d:%d" % [z, b])
	return "STATE p0 hand=%d field=%s | p1 hand=%d field=%s" % [
		CustomDuelOps.pile_count(d, 0, CustomDuelOps.LOC_HAND), str(f0),
		CustomDuelOps.pile_count(d, 1, CustomDuelOps.LOC_HAND), str(f1)]

func zz_tick2() -> String:
	_zz_n += 1
	var b := box_text_full()
	var d = duel()
	var sc := duel_screen()
	var dp = sc.get("_declare_picker") if sc != null else null
	var db = sc.get("_dialog_box") if sc != null else null
	var dlg := "no-duel"
	if d != null:
		dlg = "open" if not d.dialog_open.is_empty() else "closed"
	var pr := bool(b.get("present", false))
	if pr and _zz_first < 0:
		_zz_first = _zz_n
	var btn := 0
	if sc != null:
		var out: Array = []
		_collect_buttons(sc, out)
		btn = out.size()
	return "T2 n=%d dialog=%s box=%s picker=%s buttons=%d text=%s" % [_zz_n, dlg, str(db != null), str(dp != null), btn, str(b.get("text", "")).substr(0, 40)]

func zz_state2() -> String:
	var d = duel()
	if d == null:
		return "ZZ no duel"
	var f0: Array = []
	var f1: Array = []
	for z in 5:
		var a := CustomDuelOps.zone_id(d, 0, z)
		if a != 0:
			f0.append("%d:%d flags=0x%x up=%s" % [z, a, d.m.u8(DuelMem.zone(0, z) + 6), str(CustomDuelOps.is_face_up(d, 0, z))])
		var b := CustomDuelOps.zone_id(d, 1, z)
		if b != 0:
			f1.append("%d:%d flags=0x%x up=%s" % [z, b, d.m.u8(DuelMem.zone(1, z) + 6), str(CustomDuelOps.is_face_up(d, 1, z))])
	return "S2 p0 hand=%d %s | p1 hand=%d %s" % [
		CustomDuelOps.pile_count(d, 0, CustomDuelOps.LOC_HAND), str(f0),
		CustomDuelOps.pile_count(d, 1, CustomDuelOps.LOC_HAND), str(f1)]

func zz_where2() -> String:
	var d = duel()
	var sc := duel_screen()
	if d == null:
		return "ZZW2 no duel"
	var turn_p: int = d.m.u16(0xa133f2) & 1
	var phase_bits: int = (d.m.u16(0xa133f2) >> 1) & 7
	var waiting := false
	if sc != null and sc.has_method("_waiting_for_player"):
		waiting = bool(sc.call("_waiting_for_player"))
	return "ZZW2 turn_p=%d phase_bits=%d state=%d waiting=%s mask=0x%x z0=%d" % [
		turn_p, phase_bits, d.m.u8(0xa133f4), str(waiting), d.m.u32(0xa13408), CustomDuelOps.zone_id(d, 0, 0)]
