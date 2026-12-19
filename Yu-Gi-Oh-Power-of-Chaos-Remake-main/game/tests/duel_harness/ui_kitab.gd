extends Node
## Real duel-scene driver (test only): opens the real normal_duel scene through Game.open_card_effect_test,
## then taps a hand card with REAL mouse events (warp + InputEventMouseButton), logs the engine dialog and
## screenshots each stage. Run under xvfb-run (never --headless).
##  godot --path game --rendering-driver opengl3 res://tests/duel_harness/ui_kitab.tscn -- --data=DIR --game=yugi
##    --card=2520 --field_o=2907:0:0 --grave_p=2842 --grave_o=2907 --out=/tmp/shots --tag=2520_yugi [--lang=a]
var scene: Node
## The pick the effect's callback actually received, -1 when it received none. The cancel cell asserts on it.
var _open_pick_result := -1
var tag := ""
var out := "/tmp/shots"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _list(s: String, kind: int) -> Array:
	var r := []
	if s == "": return r
	for part in s.split(","):
		if kind == 0:
			r.append(int(part))
		else:
			var f := part.split(":")
			r.append({"card": int(f[0]), "zone": int(f[1]), "c": int(f[2])})
	return r

func _mode_stamp() -> String:
	var img_path: String = Paths.data_dir.path_join("common/duel/%s_image.bin" % Game.current_game)
	var md5 := FileAccess.get_md5(img_path).substr(0, 8) if FileAccess.file_exists(img_path) else "noimg"
	return "%s-%s" % [Game.current_game, md5]


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out)
	var p := "%s/%s_%s__%s.png" % [out, tag, name, _mode_stamp()]
	img.save_png(p)
	print("SHOT ", p)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _state() -> String:
	var d = scene._duel
	var m = scene._duel.m
	return "turn_bits=%d phase_a16180=%d a133f2=%x dialog=%s list=%s ui_pending=%s executed=%d wait=%s" % [m.u16(0xa133f2) & 1, m.u8(0xa16180), m.u16(0xa133f2), str(d.dialog_open.get("literal", d.dialog_open.get("type", ""))) if not d.dialog_open.is_empty() else "-", str(not d.list_open.is_empty()), str(d.ui_pending), d.executed, str(scene._waiting_for_player())]

func _jdiag(tag2: String) -> void:
	var d = scene._duel
	if not (d is JoeyPresentationAdapter):
		print("JDIAG ", tag2, " duel is not JoeyPresentationAdapter: ", d)
		return
	var e = d.engine
	print("JDIAG ", tag2, " TURN=", e.m.u8(JoeyMem.TURN), " local_native=", d.local_native_player, " running=", d.is_running(), " queue=", e.m.u16(JoeyMem.QUEUE_COUNT), " a577fd=", e.m.u8(0xa577fd), " a577ff=", e.m.u8(0xa577ff), " adapter_wait=", d.waiting_for_player(), " scene_wait=", scene._waiting_for_player(), " ph_phase=", scene._ph_phase, " ph_fade=", scene._ph_fade, " visual_busy=", (scene._visual != null and scene._visual.busy()), " backlog=", scene._presentation_backlog(), " menu_open=", scene._is_action_menu_open(), " dialog=", d.dialog_open, " list=", not d.list_open.is_empty())

## Punto del lienzo (800x600) -> pixeles de la ventana. El proyecto estira el lienzo al tamaño de la
## ventana (stretch canvas_items, aspect keep). Input.parse_input_event toma pixeles de ventana: un
## punto del lienzo usado tal cual cae corto en cualquier ventana que no sea 800x600 y el clic no llega
## a su objetivo. warp_mouse es lo contrario, espera el punto del lienzo (el motor aplica la
## transformacion), asi que ese se queda sin convertir.
func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _mouse(pos: Vector2, pressed = null) -> void:
	var vp := get_viewport()
	var at := _to_window(pos)
	print("CLICK canvas=", pos, " window=", at, " button=", ("move" if pressed == null else ("press" if pressed else "release")))
	if pressed == null:
		vp.warp_mouse(pos)  # warp_mouse espera el punto del lienzo: aplica la transformacion el mismo
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
	else:
		var b := InputEventMouseButton.new()
		b.position = at
		b.global_position = at
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(b)


## THE PHONE'S PRESS (2026-12-19). On a device Input.emulate_mouse_from_touch is switched OFF by mobile_pointer and a
## tap arrives as InputEventScreenTouch, which mobile_pointer turns into the click the windows see. A rig that only
## feeds InputEventMouseButton drives the path AFTER that translation, so it cannot see a defect inside it - which is
## where "the row highlights and delivers nothing" would live. --touch=1 sends the touch instead.
func _touch(pos: Vector2, pressed: bool) -> void:
	var at := _to_window(pos)
	var t := InputEventScreenTouch.new()
	t.position = at
	t.index = 0
	t.pressed = pressed
	Input.parse_input_event(t)
func _click(pos: Vector2) -> void:
	_mouse(pos)
	await _frames(6)
	_mouse(pos, true)
	await _frames(3)
	_mouse(pos, false)
	await _frames(3)

func _hand_pos(p: int, card: int) -> Vector2:
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == 11 and int(h.get("id", -1)) == card:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5 + Vector2(0, -r.size.y * 0.2)
	return Vector2(-1, -1)

func _hand_pos_index(p: int, card: int, hi: int) -> Vector2:
	# The hand entry is selected by PILE POSITION, not by card id: that is what a player's finger picks.
	# The id is checked against the entry so a fixture that disagrees with the deal fails by name.
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == 11 and int(h.get("i", -1)) == hi:
			if int(h.get("id", -1)) != card:
				print("!! HAND INDEX %d holds %d, not %d: the fixture and the deal disagree" % [hi, int(h.get("id", -1)), card])
				return Vector2(-1, -1)
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5 + Vector2(0, -r.size.y * 0.2)
	return Vector2(-1, -1)

func _rclick(pos: Vector2) -> void:
	# Right button = 0x100 in normal_duel._input, which f53a1a0 step 1 reads as "next available action".
	_mouse(pos)
	await _frames(6)
	var rat := _to_window(pos)
	print("CLICK canvas=", pos, " window=", rat, " button=right_press")
	var b := InputEventMouseButton.new()
	b.position = rat
	b.global_position = rat
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(b)
	await _frames(4)
	var b2 := InputEventMouseButton.new()
	b2.position = pos
	b2.global_position = pos
	b2.button_index = MOUSE_BUTTON_RIGHT
	b2.pressed = false
	Input.parse_input_event(b2)
	await _frames(6)

func _cur_action() -> int:
	# Bits 2-5 of 0xa13408 hold the action the cursor is showing (f53a1a0 step 0); 3 = activate, 4 = set.
	if scene._duel == null:
		return -1
	return int((scene._duel.m.u32(0xa13408) >> 2) & 0xf)

func _dlg_text() -> String:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b): return ""
	return str(b.get("_text")) if b.get("_text") != null else ""

func _dlg_click(answer: int, label: String) -> bool:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b): return false
	var w := 0
	while b._t != 0 and w < 600:
		await get_tree().process_frame; w += 1
	print("DLG state _t=", b._t, " waited=", w, " feedback=", b._feedback, " root_active=", Game.has_active_root_dialog(), " pos=", b.position, " items=", b._items.size())
	print("DLG xform canvas=", b.get_global_transform_with_canvas(), " vp_visible=", get_viewport().get_visible_rect(), " win=", get_window().size, " cs=", get_window().content_scale_size, " mode=", get_window().content_scale_mode, " parent=", b.get_parent(), " parent_pos=", (b.get_parent().position if b.get_parent() is Node2D else "n/a"), " scene_pos=", scene.position, " scene_xf=", scene.get_global_transform_with_canvas())
	for it: Dictionary in b._items:
		if int(it["answer"]) == answer:
			var r: Rect2 = it["rect"]
			var pos: Vector2 = b.position + r.get_center()
			print("DLG click answer=", answer, " at ", pos, " dialog=", scene._duel.dialog_open)
			await _shot(label + "_before")
			if _arg("dlg_direct") == "1":
				print("DLG direct answer via scene._answer_dialog")
				scene._answer_dialog(answer)
			else:
				if _arg("dlg_win") == "1":
					pos = pos * (800.0 / 600.0) + Vector2((1280.0 - 800.0 * 800.0 / 600.0) / 2.0, 0)
					print("DLG window-coords click at ", pos)
				await _click(pos)
				print("DLG after click: hover=", b._hover, " pressed=", b._pressed, " feedback=", b._feedback, " valid=", is_instance_valid(b), " dialog_open=", scene._duel.dialog_open)
			await _frames(30)
			return true
	return false

## Hover probe (test only, --hover_probe=1). For each card the scene hit-tests, move the real mouse onto it
## (warp + InputEventMouseMotion, the path ui_kitab already uses for taps), wait for the scene to process it,
## then in ONE frame (no await between) record: the scene's own _hover_input(), the engine fields after the
## scene's set_frame_input(), and the same fields after the hand-written writes duel_harness.gd makes for the
## same target. Every difference is printed as HOVERDIFF. Also probes a transparent pixel inside a card rect
## and a point off every card.
func _hv_snap(eng) -> Dictionary:
	return {"obj": eng.ui_hover_object, "card": eng.ui_hover_card, "p": eng.m.u32(0xa161a4), "loc": eng.m.u32(0xa161a8), "i": eng.m.u32(0xa161ac), "pressed": eng.m.u32(0xa114a8)}

func _hv_hand_written(eng, p: int, loc: int, i: int) -> void:
	# the writes duel_harness.gd makes for a zone pick (lines ~4568-4572): raw p/loc/idx, card = zone_idx
	eng.m.set_u32(0xa161a4, p)
	eng.m.set_u32(0xa161a8, loc)
	eng.m.set_u32(0xa161ac, i)
	eng.ui_hover_object = true
	if loc == 0:
		eng.ui_hover_card = CustomDuelOps.zone_idx(eng, p, i)
	elif loc == 5:
		eng.ui_hover_card = CustomDuelOps.zone_idx(eng, p, 5 + i)
	elif loc == 11:
		# flute_probe formula (line 3042): address of the hand entry, not the card index
		eng.ui_hover_card = 0xa11fb8 + (p & 1) * 0xd54 + i * 4
	eng.m.set_u32(0xa114a8, 0)

func _hv_cmp(label: String, a: Dictionary, b: Dictionary) -> int:
	var n := 0
	for k in a.keys():
		if a[k] != b[k]:
			print("HOVERDIFF ", label, " field=", k, " real=", a[k], " hand_written=", b[k])
			n += 1
	if n == 0:
		print("HOVERSAME ", label, " ", a)
	return n

func _hover_probe() -> void:
	var eng = scene._duel
	var diffs := 0
	var tested := 0
	print("HOVERPROBE hit_cards=", scene._hit_cards.size(), " game=", Game.current_game, " pointer_glide_active=", PointerGlide.active)
	var targets: Array = []
	for h: Dictionary in scene._hit_cards:
		var loc := int(h.get("loc", -1))
		if loc == 0 or loc == 5 or loc == 11 or loc == 13:
			targets.append(h)
	for h: Dictionary in targets:
		var r: Rect2 = h["rect"]
		var mask: Image = h.get("mask")
		var pos := Vector2(-1, -1)
		# a pixel the scene's own mask calls opaque, nearest the rect centre
		var best := 1e9
		for yy in range(0, int(r.size.y), 2):
			for xx in range(0, int(r.size.x), 2):
				if mask == null or mask.get_pixelv(Vector2i(xx, yy)).a > 0:
					var d := Vector2(xx, yy).distance_to(r.size * 0.5)
					if d < best:
						best = d
						pos = r.position + Vector2(xx, yy)
		if pos.x < 0:
			print("HOVERSKIP no opaque pixel ", h.get("loc"), " ", h.get("i"))
			continue
		_mouse(pos)
		await _frames(3)
		var label := "p%d loc%d i%d id%d" % [int(h["p"]), int(h["loc"]), int(h["i"]), int(h["id"])]
		var hi: Dictionary = scene._hover_input()
		var scene_hover: Dictionary = scene._hover_card
		eng.set_frame_input(0, 0, hi, -1)
		var real := _hv_snap(eng)
		var want_card: int = eng.m.u16(eng.f5419b0(int(h["p"]), int(h["loc"]), int(h["i"]))) & 0xfff
		_hv_hand_written(eng, int(h["p"]), int(h["loc"]), int(h["i"]))
		if int(h["loc"]) == 13:
			print("HOVERPILE ", label, " real=", real, " hand_written=NONE (duel_harness.gd writes no loc 13 hover); engine card field would be 0 by _hover_input")
			tested += 1
			eng.set_frame_input(0, 0, hi, -1)
			continue
		var hw := _hv_snap(eng)
		print("HOVERREAL ", label, " pos=", pos, " scene_hover_card=", scene_hover.get("p", "-"), "/", scene_hover.get("loc", "-"), "/", scene_hover.get("i", "-"), " hover_input=", hi, " engine_card_via_f5419b0=", want_card)
		diffs += _hv_cmp(label, real, hw)
		tested += 1
		# put the engine back as the scene would have it
		eng.set_frame_input(0, 0, hi, -1)
	# empty-zone selection branch: needs a selection mask (as a target prompt sets it), then a cursor over an empty zone
	eng.ui_target_selection_mask = 1
	var ez := 0
	for pp in 2:
		for zz in 5:
			if CustomDuelOps.zone_idx(eng, pp, zz) != 0: continue
			_mouse(DuelGeometry.zone(pp, zz, Game.current_game))
			await _frames(3)
			eng.ui_target_selection_mask = 1
			print("HOVERZONEDBG mask_before_call=", eng.ui_target_selection_mask, " pointer=", scene._pointer_pos, " glide_hover=", PointerGlide.hover(scene._pointer_pos), " hit_zone=", scene._hit_zone(PointerGlide.hover(scene._pointer_pos)), " hover_card=", scene._hover_card)
			var hz: Dictionary = scene._hover_input()
			var rz := {"obj": not hz.is_empty(), "card": int(hz.get("card", -1)), "p": int(hz.get("p", -1)), "loc": int(hz.get("loc", -1)), "i": int(hz.get("i", -1))}
			eng.set_frame_input(0, 0, hz, -1)
			var rs := _hv_snap(eng)
			if hz.is_empty():
				rs["i"] = -1; rs["p"] = -1; rs["loc"] = -1  # engine fields are not written when there is no object: mark, do not report stale values
			_hv_hand_written(eng, pp, 0, zz)
			var hs := _hv_snap(eng)
			diffs += _hv_cmp("EMPTY-ZONE p%d z%d hover_input=%s" % [pp, zz, str(hz)], rs, hs)
			ez += 1
			eng.set_frame_input(0, 0, hz, -1)
	eng.ui_target_selection_mask = 0
	print("HOVEREMPTY empty_zones_probed=", ez)
	# transparent corner inside a rect, and off-card
	var masked := 0
	var corner_done := false
	for h: Dictionary in targets:
		var r2: Rect2 = h["rect"]
		var mask2: Image = h.get("mask")
		if mask2 == null: continue
		masked += 1
		if corner_done: continue
		for corner in [Vector2i(0, 0), Vector2i(int(r2.size.x) - 1, 0), Vector2i(0, int(r2.size.y) - 1), Vector2i(int(r2.size.x) - 1, int(r2.size.y) - 1)]:
			if mask2.get_pixelv(corner).a <= 0:
				var cp := r2.position + Vector2(corner)
				_mouse(cp)
				await _frames(3)
				var hi2: Dictionary = scene._hover_input()
				var lbl := "transparent-corner p%d loc%d i%d at %s" % [int(h["p"]), int(h["loc"]), int(h["i"]), str(cp)]
				print("HOVERCORNER ", lbl, " scene_hover_input=", hi2, " (a hand-written pick on this card would still say hovered)")
				corner_done = true
				break
	print("HOVERMASK targets_with_mask=", masked, " of ", targets.size(), " transparent_corner_probed=", corner_done)
	_mouse(Vector2(2, 2))
	await _frames(3)
	print("HOVEROFF scene_hover_input=", scene._hover_input(), " scene._hover_card=", scene._hover_card)
	print("HOVERPROBE tested=", tested, " fields_differing=", diffs)



## A fixture deck in the shape normal_duel reads. Passing the raw Array here is what produced
## "Trying to assign value of type 'Array' to a variable of type 'Dictionary'" and then "needs two decks",
## so a cell that needed a chosen deck could not run at all (measured 2026-12-18).
func _deck_arg(ids: Array) -> Variant:
	if ids.is_empty():
		return null
	return {"main": PackedInt32Array(ids), "side": PackedInt32Array([]), "fusion": PackedInt32Array([])}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	tag = _arg("tag", "t")
	out = _arg("out", "/tmp/shots")
	Paths.data_dir = _arg("data")
	# THE CONTROL SCHEME (2026-12-19). With LauncherSettings.control_scheme = "mobile", mobile_pointer swallows every
	# left press and re-feeds it as a ScreenTouch, and swallows every ScreenTouch before the interface sees it - the
	# modal door it opens for is not the picker. That is the configuration a phone is in, and the rig could not reach
	# it until now. --scheme=mobile sets it; empty leaves the launcher's own value.
	if _arg("scheme") != "":
		LauncherSettings.control_scheme = _arg("scheme")
	# HIS DEVICE'S TRANSLATION (2026-12-19). Under xvfb Input.emulate_mouse_from_touch is ON, so an injected
	# InputEventScreenTouch is turned into mouse events by the engine and takes mobile_pointer's MOUSE swallow
	# (:442-453) - a different door from a finger's. mobile_pointer turns it OFF on a device (:348). --touch=1 now
	# turns it off here too, so the arm takes the branch his phone takes.
	if _arg("touch") == "1":
		Input.emulate_mouse_from_touch = false
	print("EMULATE emulate_mouse_from_touch=%s" % str(Input.emulate_mouse_from_touch))
	print("SCHEME control_scheme=%s" % str(LauncherSettings.control_scheme))
	if _arg("lang") != "":
		Assets.lang = _arg("lang")
	SaveData.load_or_create()   # a fresh box has no save; choose_rival_deck reads data["collection"] (save_data.gd:104)
	var card := int(_arg("card"))
	var deck_p_ids := _list(_arg("deck_p"), 0)
	# --deck_o: the same fixture deck for P1. Without it this branch passed decks=[<p0>, null] and normal_duel
	# refused with "La partida necesita dos mazos", so any cell that needed a chosen P0 deck could not run at all.
	var deck_o_ids := _list(_arg("deck_o"), 0)
	var opts := {"game": _arg("game", "yugi"), "hand_p": _list(_arg("hand_p", str(card)), 0), "hand_o": _list(_arg("hand_o"), 0),
		"field_p": _list(_arg("field_p"), 1), "field_o": _list(_arg("field_o"), 1),
		"grave_p": _list(_arg("grave_p"), 0), "grave_o": _list(_arg("grave_o"), 0)}
	if not deck_p_ids.is_empty():
		# A fixture deck for P0: some cards need specific contents (3237 Hero Mask needs an "Elemental HERO" in the
		# Deck to be activatable at all). Without this the starter deck decides and the cell measures the deck.
		opts["deck_p"] = {"main": PackedInt32Array(deck_p_ids), "side": PackedInt32Array([]), "fusion": PackedInt32Array([])}
	var joey_inj := []   # Joey ignores field/grave in the scenario: put those cards in hand, then place them after the deal (test-only fixture, as the harness does)
	if opts["game"] == "joey":
		for p in 2:
			for e in opts["field_p" if p == 0 else "field_o"]:
				opts["hand_p" if p == 0 else "hand_o"].append(e["card"]); joey_inj.append({"p": p, "card": e["card"], "c": e["c"], "gy": false})
			for g in opts["grave_p" if p == 0 else "grave_o"]:
				opts["hand_p" if p == 0 else "hand_o"].append(g); joey_inj.append({"p": p, "card": g, "c": 0, "gy": true})
			opts["field_p" if p == 0 else "field_o"] = []
			opts["grave_p" if p == 0 else "grave_o"] = []
	if _arg("first") != "" or (opts["game"] == "joey" and _arg("joey_native", "1") == "1"):
		# same body as Game.open_card_effect_test but with a chosen first player (0 = human, 1 = CPU)
		var g: String = opts["game"]
		Game.card_test_scenario = {"description": "ui_kitab", "first": int(_arg("first", "0")), "hands": [opts["hand_p"], opts["hand_o"]],
			"field": [opts["field_p"], opts["field_o"]], "grave": [opts["grave_p"], opts["grave_o"]], "lp": [], "fusion": [[], []],
			# --deck_p was reaching the HAND through open_card_effect_test (measured: hand grew by exactly the deck list),
			# so a deck-search cell measured a starter deck it never chose. In this branch it is the real P0 deck.
			"decks": [_deck_arg(deck_p_ids), _deck_arg(deck_o_ids)], "hot_seat": false}
		DuelResume.clear()
		Game.duel_mode = 0; Game.match_duel = 1; Game.match_results = [0, 0, 0]; Game.match_outcome = 0; Game.joey_demo = false
		Game.rival_deck = Game.choose_rival_deck(g); Game.current_game = g
		if g == "joey" and _arg("joey_native", "1") == "1":
			Game.goto(load("res://scenes/duel/joey_native_normal.gd").new())   # the scene real Joey play uses (boot.gd), not normal_duel
		else:
			Game.goto(load("res://scenes/duel/normal_duel.gd").new(g, 0))
	else:
		Game.open_card_effect_test(opts)
	await _frames(5)
	if Game.current_game != str(opts.get("game", "yugi")):
		printerr("!! MODE MISMATCH: requested %s but Game.current_game=%s; every screenshot from this run would be mislabelled" % [str(opts.get("game", "yugi")), Game.current_game])
		get_tree().quit(5)
		return
	scene = Game._screen
	# --open_pick=1: OPEN A REAL PICK LIST and leave it up, so the window's own press path can be driven.
	# choose_pile_then (custom_duel_ops.gd:8402) is what a search card calls: it puts the filtered pile in a
	# mode-1 window and hands the pick to a callback. Nothing here calls f4073a0 or list_close - the tap below
	# is the only thing that closes it, which is the whole point of the cell.
	# HIS WINDOW (2026-12-19): --open_pick=ask opens ask_pick -> card_name_picker, the «اختر بطاقة» list with the
	# «- اليد (4)» group header his screenshot shows. ask_pick does NOT read a pile: its rows are the labels passed in,
	# so the board's hand is irrelevant and the window is scene._declare_picker, not scene._list_window. The patch
	# notice is a root modal that makes the picker's _input return on its first line, so it is hidden first - an arm
	# that skips this measures the notice, not the picker.
	if _arg("open_pick") in ["ask", "ask_cancel"]:
		if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
			PatchBoot._dialog.visible = false
			print("ASK_PICK patch notice hidden (root modal was up)")
		var ak_pick := [-1]
		var ak_labels := ["Red-Eyes Black Dragon", "Summoned Skull", "Dark Magician", "Kuriboh"]
		var ak_tokens := [0, 1, 2, 3]
		var ak_groups := ["hand", "hand", "hand", "hand"]
		var ak_cb := func(tok: Variant): ak_pick[0] = int(tok); print("ASK_PICK callback token=", tok)
		CustomDuelOps.ask_pick(scene._duel, 0, "اختر بطاقة", ak_labels, ak_tokens, ak_cb, 0, true, ak_groups)
		var pk = null
		for _pw in 400:
			pk = scene.get("_declare_picker")
			if pk != null and is_instance_valid(pk): break
			await get_tree().process_frame
		if pk == null or not is_instance_valid(pk):
			print("!! ASK_PICK: the picker never opened (declare_picker null)")
			print("ASK PICK VERDICT RED: no window")
			get_tree().quit(7)
			return
		print("ASK_PICK picker=%s rows_before=%d" % [str(pk), (pk.get("_list").get_child_count() if pk.get("_list") != null else -1)])
		var ak_rows: Array = []
		for c in pk.get("_list").get_children():
			if c is Button: ak_rows.append(c)
		# grouped lists start closed: the first button is the «- اليد (4)» header. Tap it, then the first card row.
		if not ak_rows.is_empty():
			var hp: Vector2 = (ak_rows[0] as Button).get_global_rect().get_center()
			if _arg("touch") == "1":
				_touch(hp, true); await _frames(2); _touch(hp, false)
			else:
				_mouse(hp); await _frames(2); _mouse(hp, true); await _frames(2); _mouse(hp, false)
			await _frames(30)
		var ak_rows2: Array = []
		for c in pk.get("_list").get_children():
			if c is Button: ak_rows2.append(c)
		print("ASK_PICK rows_after_header=%d" % ak_rows2.size())
		if _arg("open_pick") == "ask_cancel":
			# HIS SECOND SYMPTOM, the bottom button («إلغاء»). Press it for real and require three facts:
			# the callback answers with a negative token, the window is gone, and the same screen builds a
			# fresh one afterwards (his «بتعمل كراش» would end the process right here).
			var bottoms: Array = []
			var st: Array = [pk]
			while not st.is_empty():
				var n: Node = st.pop_back()
				for c in n.get_children():
					st.append(c)
				if n is Button and n.get_parent() != pk.get("_list"):
					bottoms.append(n)
			var btexts := []
			for b: Button in bottoms:
				btexts.append(b.text)
			print("ASK_CANCEL bottom_buttons=", str(btexts))
			if bottoms.is_empty():
				print("ASK CANCEL VERDICT RED: the picker has no bottom button")
				get_tree().quit(7)
				return
			var cp: Vector2 = (bottoms[0] as Button).get_global_rect().get_center()
			print("ASK_CANCEL pressing ", btexts[0], " at ", cp)
			if _arg("touch") == "1":
				_touch(cp, true); await _frames(2); _touch(cp, false)
			else:
				_mouse(cp); await _frames(2); _mouse(cp, true); await _frames(2); _mouse(cp, false)
			for _cw in 180:
				await get_tree().process_frame
				if ak_pick[0] != -1: break
			var closed_c: bool = not is_instance_valid(pk) or not bool(pk.call("is_open"))
			print("ASK_CANCEL callback=", ak_pick[0], " closed=", closed_c, " still_valid=", str(is_instance_valid(pk)))
			var ak2 := func(tok: Variant): print("ASK_CANCEL fresh callback token=", tok)
			CustomDuelOps.ask_pick(scene._duel, 0, "اختر بطاقة", ak_labels, ak_tokens, ak2, 0, true, ak_groups)
			var fresh = null
			for _fw in 400:
				fresh = scene.get("_declare_picker")
				if fresh != null and is_instance_valid(fresh) and fresh != pk: break
				await get_tree().process_frame
			var fresh_ok: bool = fresh != null and is_instance_valid(fresh)
			print("ASK_CANCEL fresh window=", str(fresh_ok))
			if ak_pick[0] >= 0 or not closed_c or not fresh_ok:
				print("!! PICK DEFECT (ask cancel): callback=%d closed=%s fresh=%s" % [ak_pick[0], str(closed_c), str(fresh_ok)])
				print("ASK CANCEL VERDICT RED")
				get_tree().quit(7)
				return
			print("ASK CANCEL VERDICT GREEN: the bottom button answered %d, the window closed, a fresh one built" % ak_pick[0])
			get_tree().quit(0)
			return
		if ak_rows2.size() < 2:
			print("!! ASK_PICK: no card row after the header (rows=%d)" % ak_rows2.size())
			print("ASK PICK VERDICT RED: no row to press")
			get_tree().quit(7)
			return
		var tp: Vector2 = (ak_rows2[1] as Button).get_global_rect().get_center()
		print("ASK_PICK pressing row at ", tp)
		if _arg("touch") == "1":
			_touch(tp, true); await _frames(2); _touch(tp, false)
		else:
			_mouse(tp); await _frames(2); _mouse(tp, true); await _frames(2); _mouse(tp, false)
		for _aw in 180:
			await get_tree().process_frame
			if ak_pick[0] >= 0: break
		if ak_pick[0] < 0:
			print("!! PICK DEFECT (ask_pick): the row was pressed and the picker delivered NO pick")
			print("ASK PICK VERDICT RED: no pick")
			get_tree().quit(7)
			return
		print("ASK PICK VERDICT GREEN: the picker delivered token %d" % ak_pick[0])
		get_tree().quit(0)
		return
	if _arg("open_pick") == "1":
		var op_loc := int(_arg("open_pick_loc", str(CustomDuelOps.LOC_DECK)))
		var op_slot0 := int(_arg("list_slot", "0"))
		var op_rep := int(_arg("open_pick_repeat", "1"))
		var op_results := []
		for _rep in op_rep:
			_open_pick_result = -1
			var op_filt := func(_d, idx, _i): return CustomDuelOps.is_monster(_d, idx)
			CustomDuelOps.choose_pile_then(scene._duel, 0, op_loc, op_filt, false, func(pi: int): _open_pick_result = pi; print("PICK RESULT idx=", pi))
			var op_w = null
			for _ow in 300:
				op_w = scene.get("_list_window")
				if op_w != null and is_instance_valid(op_w):
					break
				await get_tree().process_frame
			print("OPEN_PICK #%d loc=%d window=%s open=%s" % [_rep, op_loc, str(op_w), str(not scene._duel.list_open.is_empty())])
			await _frames(2)
			# --back=1: press the phone's back button instead of tapping a row. Game._notification routes
			# NOTIFICATION_WM_GO_BACK_REQUEST to _handle_go_back(), which is the whole point of the cell:
			# with a pick list open, back must close the list and apply nothing.
			if _arg("back") == "1":
				print("BACK cell: calling Game._handle_go_back() with list_open=", not scene._duel.list_open.is_empty())
				Game._handle_go_back()
				await _frames(40)
				var op_done_back: bool = (not is_instance_valid(op_w)) or scene._duel.list_open.is_empty()
				op_results.append(_open_pick_result)
				print("OPEN_PICK #%d back_done=%s list_open_after=%s pick_result=%d leave_dialog=%s" % [_rep, str(op_done_back), str(not scene._duel.list_open.is_empty()), _open_pick_result, str(Game._leave_duel_dialog != null and is_instance_valid(Game._leave_duel_dialog) and Game._leave_duel_dialog.visible)])
				await _frames(10)
				continue
			# --stall_close=1: open the list, then start the close and freeze the native tick loop the close
			# counts on (w._clock far negative, exactly what a stalled tick looks like). The floor under the
			# close must finish the teardown anyway: list_gone, list_open empty, window gone.
			if _arg("stall_close") in ["1", "2"]:
				await _frames(3)
				if is_instance_valid(op_w):
					# Close the window the way the game does - _close sets t and calls duel.list_close, which
					# is what puts "closing": true on list_open - then freeze the tick loop the countdown rides.
					op_w._close(0)
					op_w._close_wait = 0.0
					op_w._clock = -1000000000.0
					# --stall_close=2 neutralises the floor (its real-time counter starts out of reach) so the
					# same frozen tick loop runs WITHOUT it: that is the control the floor has to beat.
					if _arg("stall_close") == "2":
						op_w._close_wait = -1000000000.0
					print("STALL cell: t=-1, tick loop frozen, waiting for the floor")
					for _sw in 150:
						await get_tree().process_frame
						if not is_instance_valid(op_w):
							break
					print("STALL cell: window_valid=%s list_open=%s" % [str(is_instance_valid(op_w)), str(not scene._duel.list_open.is_empty())])
				continue
			# --stall_press=1: freeze the window's tick loop and THEN press a row for real. This is his shape:
			# the window still draws and takes input, and the countdown that has to finish the close never runs.
			if _arg("stall_press") == "1" and is_instance_valid(op_w):
				op_w._clock = -1000000000.0
				print("STALL_PRESS cell: tick loop frozen, pressing the row for real")
			var op_done: bool = await _list_tap(op_w, op_slot0 + _rep, "open_pick#%d" % _rep)
			await _frames(30)
			op_results.append(_open_pick_result)
			print("OPEN_PICK #%d tap_done=%s list_open_after=%s pick_result=%d" % [_rep, str(op_done), str(not scene._duel.list_open.is_empty()), _open_pick_result])
			await _frames(10)
			# THE TEARDOWN ARM (2026-12-19). Quit the moment the pick has landed, before any further window is
			# opened or any screenshot is taken, so a crash that survives is the game's own path and a crash that
			# disappears was the rig holding a reference the window freed.
			if _arg("teardown") == "1":
				print("TEARDOWN ARM: quitting straight after the pick (result=%d)" % _open_pick_result)
				get_tree().quit(0)
				return
		await _shot("open_pick_after")
		# THE CANCEL CELL. duel_list_window._list_input, mode 1: a right click hands the engine f4073e0() -
		# one past the last entry - and closes. A cancel must select NOTHING, every time. Red here means the
		# player who cancelled got a card they did not choose.
		# THE PICK VERDICT (2026-12-19). Until this, the open_pick arm printed pick_result= and exited 0 whatever it
		# said: a row that highlighted and delivered NOTHING (his symptom) and a row that delivered the WRONG entry
		# both read as a clean run. This ties the row pressed to the entry the engine received and refuses to call
		# the run clean when they differ, or when nothing arrived at all.
		if _arg("pick_verdict") == "1":
			var pv_bad := 0
			for pv_i in op_results.size():
				var pv_want := int(_arg("list_slot", "0")) + pv_i + int(_arg("pick_expect_shift", "0"))
				var pv_got := int(op_results[pv_i])
				if pv_got < 0:
					pv_bad += 1
					print("!! PICK DEFECT #%d: the row was pressed and the engine received NO pick (%d)" % [pv_i, pv_got])
				elif pv_got != pv_want:
					pv_bad += 1
					print("!! PICK DEFECT #%d: pressed row %d, the engine received %d" % [pv_i, pv_want, pv_got])
			if pv_bad > 0:
				print("PICK VERDICT RED: %d of %d presses did not deliver the row pressed (%s)" % [pv_bad, op_results.size(), str(op_results)])
				get_tree().quit(7)
				return
			print("PICK VERDICT GREEN: %d of %d presses delivered the row pressed (%s)" % [op_results.size(), op_results.size(), str(op_results)])
		if _arg("tap_button") == "right":
			var applied := 0
			for r in op_results:
				if int(r) >= 0:
					applied += 1
			if applied > 0:
				print("!! CANCEL DEFECT: %d of %d cancels applied a selection %s - a cancel must apply nothing" % [applied, op_rep, str(op_results)])
				get_tree().quit(7)
				return
			print("CANCEL OK: %d cancels, no selection applied, process alive" % op_rep)
			# THE CRASH HALF (2026-12-19). A cancel that throws aborts the frame that would have finished the
			# teardown, and the rig carries on and reads clean: "process alive" was printed by the rig, not by the
			# screen. So after the cancel, require the SCREEN to still work: open a fresh pick and require a window.
			# A dead frame loop cannot build one, and that is his crash as a red instead of a log line.
			if _arg("cancel_liveness") == "1":
				_open_pick_result = -1
				var lv_loc := int(_arg("open_pick_loc", str(CustomDuelOps.LOC_DECK)))
				var lv_filt := func(_d, idx, _i): return CustomDuelOps.is_monster(_d, idx)
				CustomDuelOps.choose_pile_then(scene._duel, 0, lv_loc, lv_filt, false, func(pi: int): _open_pick_result = pi)
				var lv_w = null
				for _lw in 300:
					lv_w = scene.get("_list_window")
					if lv_w != null and is_instance_valid(lv_w):
						break
					await get_tree().process_frame
				if lv_w == null or not is_instance_valid(lv_w):
					print("!! CANCEL DEFECT: after the cancel the screen built no fresh window (loc=%d) - the frame loop did not survive the cancel" % lv_loc)
					get_tree().quit(7)
					return
				print("CANCEL LIVENESS OK: the screen built a fresh window after the cancel")
		get_tree().quit(0)
		return
	var _dt = Assets.dialog_texts()
	print("LANGCHECK Assets.lang=", Assets.lang, " text_language=", Assets.text_language(), " dlg258=", str(_dt[258]) if _dt is Array and _dt.size() > 258 else "?", " dlg8=", str(_dt[8]) if _dt is Array and _dt.size() > 8 else "?", " dlg101=", str(_dt[101]) if _dt is Array and _dt.size() > 101 else "?", " dlg251=", str(_dt[251]) if _dt is Array and _dt.size() > 251 else "?")
	print("scene=", scene, " game=", opts["game"])
	var ok := false
	var nos := 0
	for i in 900:
		await get_tree().process_frame
		if scene._duel != null and not scene._duel.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box) and nos < 6:
			await _frames(40)
			print("PRE-MAIN DIALOG ", scene._duel.dialog_open, " ", _state())
			nos += 1
			print("PRE-MAIN ctx: scene._ph_p=", scene._ph_p, " ph_phase=", scene._ph_phase, " turn_no=", CustomDuelOps.turn_number(scene._duel), " a133f2=", "%x" % scene._duel.m.u16(0xa133f2), " options&1=", scene._duel.options & 1, " a16092=%x a16091=%x a1608a=%x a160ac=%x a160aa=%x" % [scene._duel.m.u16(0xa16092), scene._duel.m.u8(0xa16091), scene._duel.m.u16(0xa1608a), scene._duel.m.u16(0xa160ac), scene._duel.m.u16(0xa160aa)], " a133fc=", scene._duel.m.u8(0xa133fc))
			# --stall_dialog=1: freeze the box's own native tick and THEN press the answer for real. This is the
			# dialog's version of --stall_press above: the box still draws and takes the press, and the tick that
			# turns it into an answer never runs. The only thing that can recover it is the scene's dialog pump.
			if _arg("stall_dialog") == "1" and is_instance_valid(scene._dialog_box) and int(scene._dialog_box._t) == 0:
				scene._dialog_box._clock = -1000000000.0
				print("STALL_DIALOG cell: box clock frozen at t=0, pressing the answer for real")
			await _dlg_click(int(_arg("pre_answer", "0")), "pre_ans%d" % nos)
			if _arg("stall_dialog") == "1":
				var sb = scene._dialog_box
				print("STALL_DIALOG_RESULT dialog_open=%s box_valid=%s ticks=%s t=%s" % [
					str(not scene._duel.dialog_open.is_empty()), str(is_instance_valid(sb)),
					str(int(sb._ticks_done) if is_instance_valid(sb) else -1),
					str(int(sb._t) if is_instance_valid(sb) else -999)])
			continue
		if i % 100 == 0: print('wait f', i, _state())
		if scene._duel != null and scene._duel.dialog_open.is_empty() and (scene._duel.waiting_for_player() if opts['game'] == 'joey' else scene._waiting_for_player()) and scene._presentation_backlog() == 0 and not scene._hit_cards.is_empty() and (opts['game'] == 'joey' or ((scene._duel.m.u16(0xa133f2) >> 1) & 7) == 2):
			ok = true
			break
	print("ready=", ok, " ", _state())
	# Engine-side mode proof: the image the duel actually loaded, not the requested game.
	if scene._duel != null and str(opts.get("game", "yugi")) != "joey":
		var _want_img := "common/duel/kaiba_image.bin" if str(opts["game"]) == "kaiba" else Duel.IMAGE_FILE
		var _got_img: String = scene._duel.loaded_image_path
		print("  GAME_LOADED %s image=%s" % [str(opts["game"]), _got_img.get_file()])
		if not _got_img.ends_with(_want_img.get_file()):
			printerr("!! MODE MISMATCH: requested %s but the duel loaded %s; every screenshot from this run would be mislabelled" % [str(opts["game"]), _got_img.get_file()])
			get_tree().quit(5)
			return
	if not joey_inj.is_empty():
		await _frames(10)
		var eng = scene._duel.engine
		for j: Dictionary in joey_inj:
			var jp: int = 1 - int(j["p"])
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, jp, 11, int(j["card"]))
			if ji < 0:
				print("!! joey fixture card not in hand ", j); continue
			var jz: int = CustomDuelOps.special_summon_from_pile(eng, jp, 11, ji, jp, true, false)
			if bool(j["gy"]):
				scene._duel.run_until_idle(2000)
				CustomDuelOps.send_zone_to_gy(eng, jp, jz)
			else:
				var ja: int = CustomDuelOps.zone_addr(eng, jp, jz)
				eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
				if int(j["c"]) >= 10:
					eng.m.set_u8(ja + 6, eng.m.u8(ja + 6) & ~2)
		await _frames(150)
		print("JOEY fixture placed (test-only injection): ", _board())
	await _frames(int(_arg("settle", "20")))
	await _shot("0_board")
	if _arg("mark_open") != "":
		await _mark_run()
		return
	if _arg("hover_probe") == "1":
		await _hover_probe()
		get_tree().quit(0)
		return
	if opts["game"] == "joey": _jdiag("before_tap")
	var hi_arg := _arg("hand_i")
	var pos: Vector2
	if hi_arg != "":
		pos = _hand_pos_index(0, card, int(hi_arg))
	else:
		pos = _hand_pos(0, card)
	print("hand pos for ", card, " (hand_i=", (hi_arg if hi_arg != "" else "by id"), ") = ", pos, " hit_cards=", scene._hit_cards.size())
	if pos.x < 0:
		print("RESULT no hand card"); get_tree().quit(2); return
	_mouse(pos)
	await _frames(15)
	await _shot("1_hover")
	print("BOARD before: ", _board())
	if _arg("activate") == "1":
		# A hand Spell in Main Phase 1 offers Set first (the 0x59df1c order); a player right-clicks to cycle to
		# Activate and then left-clicks to commit. Both are real InputEventMouseButton presses on the same rect.
		var act_now := _cur_action()
		print("ACT cursor action on hover = ", act_now, " mask a1340a=0x", "%x" % scene._duel.m.u16(0xa1340a))
		var cycles := 0
		while act_now != 3 and cycles < 4:
			await _rclick(pos)
			cycles += 1
			var nxt := _cur_action()
			print("ACT right-click ", cycles, " -> cursor action ", nxt, " mask a1340a=0x", "%x" % scene._duel.m.u16(0xa1340a))
			act_now = nxt
		print("ACT cycled=", cycles, " cursor action=", act_now)
		if act_now != 3 and _arg("summon") != "1":
			print("RESULT the cursor never reached Activate (action 3) on ", card, " at hand index ", hi_arg, "; nothing was activated")
			get_tree().quit(7); return
		if act_now != 3:
			# --summon=1: a monster in hand never offers the Activate cursor (measured 0->4->0 on 1122), so commit the
			# click with whatever the cursor shows. The click is still a real InputEventMouseButton on the card's rect.
			print("ACT summon mode: committing the click with cursor action ", act_now)
	await _click(pos)
	if opts["game"] == "joey":
		_jdiag("after_tap_immediate")
		await _frames(60)
		_jdiag("after_tap_60f")
	await _flow("A")
	if _arg("second_card") != "":
		# Two lists in ONE duel: the first one leaves its entries in the engine buffer, and the second (native) list
		# is shorter. Whether its slots past the count are live is the question; LISTBUF prints the buffer at each tap.
		var sc2 := int(_arg("second_card"))
		var p2 := _hand_pos(0, sc2)
		print("SECOND card ", sc2, " pos=", p2, " board=", _board())
		if p2.x >= 0:
			_mouse(p2)
			await _frames(15)
			await _click(p2)
			await _flow("B")
		print("BOARD after second: ", _board())
	if _arg("set_then_activate") == "1":
		print("BOARD after set/tap: ", _board())
		await _shot("5_after_first_tap")
		var set_turn: int = CustomDuelOps.turn_number(scene._duel)
		await _end_turn_cycle()
		await _frames(30)
		var cyc_turn: int = CustomDuelOps.turn_number(scene._duel)
		print("TURN-CYCLE done: turn number now ", cyc_turn, " (set on turn ", set_turn, ")")
		if cyc_turn <= set_turn:
			print("RESULT turn cycle did NOT complete (card still on its Set turn), set-then-activate NOT proven")
			get_tree().quit(5); return
		if _arg("inject_o") != "":
			# TEST-ONLY fixture after the turn cycle: put a face-down monster on the opponent side (id:zone) through the
			# effect ops, because the engine cannot be made to set one by itself. Done before the M1 wait / the click.
			var ip := _arg("inject_o").split(":")
			var de = scene._duel
			var ini: int = CustomDuelOps.special_summon_by_id(de, 1, int(ip[0]), -1, -1, true, false, int(ip[1]))
			var ia: int = CustomDuelOps.zone_addr(de, 1, ini)
			de.m.set_u8(ia + 6, de.m.u8(ia + 6) & ~2)
			de.run_until_idle(500)
			print("INJECT face-down opp monster zone=", ini, " ", _board())
			await _frames(40)
		if _arg("m1_strict") == "1":
			# M1-strict: do not click the set card until it is really our Main Phase 1 (phase 2), our turn, no dialog,
			# no list, nothing queued, and the engine waits for us. Fails (exit 4) if that never happens.
			var m1ok := false
			for mf in 1500:
				await get_tree().process_frame
				var dd = scene._duel
				if dd.dialog_open.is_empty() and dd.list_open.is_empty() and (dd.m.u16(0xa133f2) & 1) == 0 and ((dd.m.u16(0xa133f2) >> 1) & 7) == 2 and scene._waiting_for_player() and scene._presentation_backlog() == 0:
					m1ok = true
					break
				if not dd.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
					await _frames(30)
					print("M1-WAIT dialog ", dd.dialog_open, " -> No ", _state())
					await _dlg_click(0, "m1wait")
			print("M1-STRICT reached=", m1ok, " ", _state())
			if not m1ok:
				print("RESULT m1 never reached"); get_tree().quit(4); return
			await _frames(20)
		var sp := Vector2(-1, -1)
		for h: Dictionary in scene._hit_cards:
			if int(h.get('p', -1)) == 0 and int(h.get('loc', -1)) == 5 and int(h.get('id', -1)) == card:
				var rr: Rect2 = h['rect']; sp = rr.get_center()
		print('set card pos ', sp, ' ', _board())
		if sp.x < 0:
			print('RESULT set card not found on field'); get_tree().quit(3); return
		_mouse(sp); await _frames(15)
		await _shot('6_hover_set')
		await _click(sp)
		await _flow('B')
	await _frames(60)
	await _shot("5_resolved")
	print("BOARD after: ", _board())
	print("DIALOG ", scene._duel.dialog_open)
	get_tree().quit(0)

func _list_tap(w, slot: int, label: String) -> bool:
	# A real tap on the list window: motion to the slot centre, press, release. The window's own input
	# (duel_list_window.gd _input -> _list_input -> _press_input -> _pick) decides the pick; nothing here
	# calls f407540/f4073a0/list_close.
	if w == null or not is_instance_valid(w):
		print("LIST TAP ", label, ": no list window node, nothing to tap")
		return false
	if slot < 0 or slot >= w.slot_exists.size() or not w.slot_exists[slot]:
		print("LIST TAP ", label, ": slot ", slot, " does not exist (slot_exists=", w.slot_exists, ")")
		return false
	# The window only takes input once its open animation has finished: _input_frame() is skipped while t != 0
	# (duel_list_window.gd:262), and t falls 0x20 per tick from 0x100. Tapping before that is a tap on nothing.
	var opened := -1
	for wi in 240:
		if not is_instance_valid(w):
			break
		if int(w.t) == 0:
			opened = wi
			break
		await get_tree().process_frame
	print("LIST TAP ", label, " window open after ", opened, " frame(s), t=", (w.t if is_instance_valid(w) else "freed"))
	if opened < 0:
		print("LIST TAP ", label, ": the window never finished opening")
		return false
	# What the window DRAWS in each slot (the entry at row + i), so a tap's result can be compared with
	# the card the player saw there rather than with the slot number alone.
	var drawn := []
	var dn = scene._duel
	for di in w.slot_exists.size():
		# The list's own entry, decoded the way the custom-pick reader decodes it (0xa11624 + k*4, & 0xfff):
		# f4073f0 returns a slot word, not a card id, so comparing against it named nothing.
		drawn.append(CustomDuelOps.raw_id(dn, dn.m.u16(0xa11624 + (int(w.row) + di) * 4) & 0xfff))
	print("LIST DRAWN ", label, " row=", w.row, " row_max=", w.row_max, " slots=", drawn, " hand_before=", _pile_ids(0, 11))
	var lp: Vector2 = Vector2(w._slot_pos(slot))
	print("LIST TAP ", label, " slot=", slot, " at ", lp, " mode=", w.mode, " row=", w.row, " limit=", w.selection_limit, " slot_exists=", w.slot_exists)
	var held_after := -1
	if _arg("touch") == "1":
		_touch(lp, true)
		await _frames(2)
		# A RELEASE THAT NEVER ARRIVES IS HIS DEFECT (2026-12-19): the widget keeps the row lit and no pick can
		# follow. Input.parse_input_event dispatches synchronously, so the window's own state is read in the SAME
		# frame as the release - before the pick can free it (reading it a few frames later aborted the process).
		if _arg("swallow_release") == "1":
			print("LIST TAP ", label, " SWALLOW_RELEASE: the release is deliberately not sent")
		else:
			_touch(lp, false)
		# SAFE SAMPLE (the first version crashed with signal 11): is_instance_valid() still answers true for a node
		# the release has just queued for deletion, and reading a property on it aborts the process. A weakref plus
		# the queued-for-deletion flag is the only read that is safe here.
		var wr = weakref(w)
		var ww = wr.get_ref()
		if ww != null and not ww.is_queued_for_deletion():
			held_after = 1 if bool(ww._press_held) else 0
			print("LIST TAP ", label, " press_held_after_release=", held_after, " slot=", ww._press_slot)
		else:
			print("LIST TAP ", label, " window already freed/queued at the release - state unreadable")
	else:
		_mouse(lp)
		# THE CONTROL AT THE SAME INSTANT: the mouse arm samples the window's own pressed state at the same point
		# in the sequence, so a "held" reading on the touch path means something only if the mouse path reads clear.
		var wrm = weakref(w)
		var wwm = wrm.get_ref()
		if wwm != null and not wwm.is_queued_for_deletion():
			held_after = 1 if bool(wwm._press_held) else 0
			print("LIST TAP ", label, " (mouse) press_held_after_release=", held_after, " slot=", wwm._press_slot)
	await _frames(12)
	if _arg("stuck_check") == "1" and held_after == 1:
		print("!! STUCK HIGHLIGHT: the row is still held after the release - the release never reached the widget, so no pick can follow")
		get_tree().quit(7)
		return false
	# THE PRINT AFTER THE AWAIT WAS THE DANGEROUS ONE (2026-12-19, ship's crash at this line): the pick can free the
	# window during _frames(12), and every field read below - _mouse(), hovered, t, _window_img, _over_window(),
	# _top_left(), size, is_processing() - is then a dangling read. A guard placed before an await cannot cover a read
	# after it, so the read is guarded HERE, through the same weakref, and the line is skipped when the window is gone.
	var wpost = weakref(w).get_ref()
	if wpost != null and not wpost.is_queued_for_deletion():
		print("LIST TAP ", label, " pointer=", wpost._mouse(), " hovered=", wpost.hovered, " t=", wpost.t, " img=", (wpost._window_img != null), " over=", wpost._over_window(wpost._mouse()))
	else:
		print("LIST TAP ", label, " window freed before the post-release read - nothing to report")
	if _arg("tap_button") == "right":
		# THE CANCEL SHAPE. duel_list_window._list_input: a right click (or key 0xc) in a mode-1 window runs
		# duel.f4073a0(duel.f4073e0()) - one position past the last entry, the "no entry" sentinel - then
		# _close(0). The list dismisses itself and nothing is applied, which is exactly the report: the press
		# lands, the list closes, nothing happens. Sending it here gives the trace its fingerprint.
		print("LIST TAP ", label, " RIGHT BUTTON (cancel path) at ", lp)
		var rb := InputEventMouseButton.new()
		rb.position = _to_window(lp); rb.global_position = rb.position
		rb.button_index = MOUSE_BUTTON_RIGHT
		rb.pressed = true; rb.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(rb)
		await _frames(5)
		var rb2 := InputEventMouseButton.new()
		rb2.position = _to_window(lp); rb2.global_position = rb2.position
		rb2.button_index = MOUSE_BUTTON_RIGHT
		rb2.pressed = false; rb2.button_mask = 0
		Input.parse_input_event(rb2)
	else:
		# --tap_drift=N lifts the finger N canvas pixels to the right of where it pressed. A phone lift is
		# never the press point: the pointer follows the finger, and duel_list_window._press_input drops a
		# tap whose lift is more than TAP_SLOP (6) from the press. N=0 is the control: same code, same tap.
		var drift := int(_arg("tap_drift") if _arg("tap_drift") != "" else "0")
		_mouse(lp, true)
		await _frames(5)
		_mouse(lp + Vector2(drift, 0), false)
		if drift != 0:
			print("LIST TAP ", label, " drift=", drift, " lift at ", lp + Vector2(drift, 0))
	var closed := false
	for i in 200:
		await get_tree().process_frame
		if scene._duel.list_open.is_empty() or not is_instance_valid(w):
			closed = true
			break
	var marks: int = int(w.marks) if is_instance_valid(w) else -1
	var answer: int = int(w.answer) if is_instance_valid(w) else -1
	print("LIST TAP ", label, " closed=", closed, " marks=", marks, " answer=", answer, " list_open=", not scene._duel.list_open.is_empty(), " hand_after=", _pile_ids(0, 11))
	return closed

func _marks_arr() -> Array:
	# The engine's own mark for every entry: the high byte of the entry's type word (duel_port_a.gd f407570,
	# FUN_00407570). 0 = unmarked, n = marked in the window's order n. This is what the window wrote.
	var d = scene._duel
	var out := []
	for k in d.f4073e0():
		out.append(int(d.f407570(k)))
	return out


func _list_marks(w, slots: Array, wheel: int, label: String) -> bool:
	# A marking list answered with taps: motion to the slot centre, press, release, once per slot. The window's
	# own _pick records the mark (duel_list_window.gd _pick -> duel.f407540) and counts it in marks. Nothing
	# here calls f407540, f4073a0 or list_close.
	if w == null or not is_instance_valid(w):
		print("MARK ", label, ": no list window node")
		return false
	var opened := -1
	for wi in 240:
		if not is_instance_valid(w):
			break
		if int(w.t) == 0:
			opened = wi
			break
		await get_tree().process_frame
	var d = scene._duel
	if opened < 0:
		print("MARK ", label, ": the window never finished opening")
		return false
	print("MARK ", label, " window open after ", opened, " frame(s) mode=", w.mode, " native_selection=", w.native_selection, " limit=", w.selection_limit, " entries=", d.f4073e0(), " has_scroll=", w.has_scroll, " row=", w.row, " row_max=", w.row_max)
	if wheel > 0:
		var at: Vector2 = Vector2(w._slot_pos(2))
		_mouse(at)
		await _frames(6)
		var wat := _to_window(at)
		print("CLICK canvas=", at, " window=", wat, " button=wheel_down x", wheel)
		for i in wheel:
			var ev := InputEventMouseButton.new()
			ev.position = wat
			ev.global_position = wat
			ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
			ev.pressed = true
			Input.parse_input_event(ev)
			await _frames(2)
		print("MARK ", label, " wheel ", wheel, " -> row=", w.row, " row_max=", w.row_max)
	for s: int in slots:
		if not is_instance_valid(w):
			print("MARK ", label, " window already closed before slot ", s)
			return true
		if int(w.t) != 0:
			for wi in 240:
				if not is_instance_valid(w) or int(w.t) == 0:
					break
				await get_tree().process_frame
		if not is_instance_valid(w):
			print("MARK ", label, " window already closed before slot ", s)
			return true
		var lp: Vector2 = Vector2(w._slot_pos(s))
		_mouse(lp)
		await _frames(10)
		# Read the row AFTER the hover frames: the wheel is applied one event per frame, so the row the print
		# shows here is the row the window will use for this tap.
		var entry: int = int(w.row) + s
		var id_at: int = CustomDuelOps.raw_id(d, d.m.u16(0xa11624 + entry * 4) & 0xfff)
		print("MARK tap slot=", s, " row=", w.row, " entry=", entry, " card=", id_at, " at ", lp, " marks_before=", w.marks, " marks_arr=", _marks_arr())
		_mouse(lp, true)
		await _frames(4)
		_mouse(lp, false)
		await _frames(10)
		print("MARK after slot ", s, " marks=", (int(w.marks) if is_instance_valid(w) else "closed"), " marks_arr=", _marks_arr(), " closing=", (w.closing if is_instance_valid(w) else "freed"), " answer=", (w.answer if is_instance_valid(w) else -1), " list_open=", not d.list_open.is_empty())
	if is_instance_valid(w) and not bool(w.closing):
		await _shot(label + "_marks")
	return true


func _mark_run() -> void:
	var d = scene._duel
	var sel := int(_arg("mark_open"))
	# The list is opened by the engine's own list function (duel_port_a.gd f407580 / FUN_00407580), which is what
	# a card's effect calls. a3 is the selector the effect passes: 0x439 fills the list with the whole deck and
	# the window opens in mode 2 (marks). No installed card reaches that selector (measured: the card DB here has
	# no card 0x439), so the list is opened here rather than by a card in hand; the taps are the player's.
	d.f407580(0, -1, sel, 0)
	var ids := []
	for k in d.f4073e0():
		ids.append(CustomDuelOps.raw_id(d, d.m.u16(0xa11624 + k * 4) & 0xfff))
	print("MARK open sel=0x", "%x" % sel, " list_open=", d.list_open, " entries=", d.f4073e0())
	print("MARK deck ", ids)
	await _frames(8)
	await _shot("M0_list")
	await _flow("A")
	print("MARK end marks_arr=", _marks_arr(), " list_open=", not d.list_open.is_empty(), " ", _state())
	await _shot("M9_after")
	get_tree().quit(0)


func _flow(stage: String) -> void:
	var answers := _list(_arg("answers", ""), 0)
	var tgt := _arg("target", "1:0")   # p:zone of the monster/zone to tap when the engine asks for a target
	var ai := 0
	var last := ""
	var shots := 0
	var tapped_target := 0
	var marks_done := false   # the marking sequence runs once; the loop keeps watching after it
	for f in 360:
		await get_tree().process_frame
		var d = scene._duel
		var cur := _state() + " " + _board()
		if f % 30 == 0 and cur != last:
			print("f", f, " ", cur); last = cur
		if not d.dialog_open.is_empty() and d.dialog_open.has("declare_mode") and scene._declare_picker != null and is_instance_valid(scene._declare_picker):
			await _frames(30)
			var pk = scene._declare_picker
			var rows: Array = []
			for c in pk.get("_list").get_children():
				if c is Button: rows.append(c)
			var labs := []
			for r in rows: labs.append(r.text)
			print("PICKER title=", d.dialog_open.get("literal", ""), " mode=", d.dialog_open.get("declare_mode", ""), " rows=", labs)
			await _shot(stage + "_3_picker%d" % ai)
			ai += 1
			if rows.is_empty():
				pk.call("_finish", -1)
			else:
				var pi := clampi(int(_arg("pick_idx", "0")), 0, rows.size() - 1)
				var rc: Rect2 = rows[pi].get_global_rect()
				print("PICKER real click row ", pi, " at ", rc.get_center(), " board before: ", _board())
				await _click(rc.get_center())
				await _frames(20)
				if is_instance_valid(pk) and pk.call("is_open"):
					print("PICKER mouse click did not close it; emitting pressed on row ", pi)
					rows[pi].emit_signal("pressed")
			await _frames(60)
			print("PICKER done board: ", _board())
			continue
		if not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(40)
			var ans := int(answers[ai]) if ai < answers.size() else (0 if (int(d.dialog_open.get('msg', 0)) == 8 or int(d.dialog_open.get('type', 1)) == 0) else 1)  # msg 8 = 'X is activated. Chain another card?' -> No
			ai += 1
			var dt: Array = Assets.dialog_texts(); var mi := int(d.dialog_open.get("msg", -1)); print("PROMPT dialog ", d.dialog_open, " text=", str(dt[mi]) if mi >= 0 and mi < dt.size() else "?", " -> answer ", ans)
			# --stall_dialog=1: freeze the box's own native tick and THEN press the answer for real. Same shape as
			# --stall_press above: the box still draws and takes the press, and the tick that turns it into an answer
			# never runs. The only thing that can recover it is the scene's dialog pump.
			if _arg("stall_dialog") == "1" and is_instance_valid(scene._dialog_box) and int(scene._dialog_box._t) == 0:
				scene._dialog_box._clock = -1000000000.0
				print("STALL_DIALOG cell: box clock frozen at t=0, pressing the answer for real")
			await _dlg_click(ans, stage + "_3_dialog%d" % ai)
			if _arg("stall_dialog") == "1":
				var sb2 = scene._dialog_box
				print("STALL_DIALOG_RESULT dialog_open=%s box_valid=%s ticks=%s t=%s" % [
					str(not scene._duel.dialog_open.is_empty()), str(is_instance_valid(sb2)),
					str(int(sb2._ticks_done) if is_instance_valid(sb2) else -1),
					str(int(sb2._t) if is_instance_valid(sb2) else -999)])
			continue
		if not d.list_open.is_empty():
			await _frames(30)
			print("PROMPT list ", d.list_open.keys(), " custom_pick=", d.list_open.get("custom_pick", {}).keys())
			await _shot(stage + "_3_list")
			var keep: Array = d.list_open.get("custom_pick", {}).get("keep", [])
			var names := []
			for k in keep.size():
				names.append(CustomDuelOps.raw_id(d, d.m.u16(0xa11624 + k * 4) & 0xfff))
			print("LIST entries ", names)
			if _arg("list_marks") != "" and not marks_done:
				marks_done = true
				# A marking list (mode 2/3): one tap per slot, in the order given, printing the window's marks
				# and the engine's own mark word after each one.
				var wm = scene.get("_list_window")
				for wi in 120:
					if wm != null and is_instance_valid(wm):
						break
					await get_tree().process_frame
					wm = scene.get("_list_window")
				var marked: bool = await _list_marks(wm, _list(_arg("list_marks"), 0), int(_arg("list_wheel", "0")), stage)
				if not marked:
					print("RESULT the marking taps did not run on the window; nothing was marked")
					get_tree().quit(9); return
				await _frames(40)
				continue
			if _arg("list_tap") == "1":
				# The engine list as it stands: the declared row count, the five entries a slot can draw, and the
				# 0xa11624 id buffer behind them. A slot that exists with no entry is stale by construction.
				var _dn2: int = int(scene._duel.f4073e0())
				var _e5 := []
				var _b5 := []
				for _k in 5:
					_e5.append(int(scene._duel.f4073f0(_k)))
					_b5.append(int(scene._duel.m.u16(0xa11624 + _k * 4)))
				print("LISTBUF n=", _dn2, " entries5=", _e5, " ids5=", _b5, " open=", str(scene._duel.list_open))
				# Beside the engine-call path, not instead of it: --list_tap=1 sends the tap a player sends.
				var wnode = scene.get("_list_window")
				for wi in 90:
					if wnode != null and is_instance_valid(wnode):
						break
					await get_tree().process_frame
					wnode = scene.get("_list_window")
				var slot := clampi(int(_arg("list_slot", "0")), 0, 4)
				var done: bool = await _list_tap(wnode, slot, stage)
				if done:
					print("LIST PATH tap (slot ", slot, ", the window's own _pick)")
					await _frames(40)
					continue
				print("LIST PATH tap FAILED: the window did not complete the pick")
				if _arg("list_fallback", "0") != "1":
					print("RESULT the list tap did not choose anything and list_fallback is off; the cell stops here rather than answering by engine call")
					get_tree().quit(8); return
				print("LIST PATH engine-call (fallback, because list_fallback=1)")
			for k in mini(keep.size(), int(_arg("picks", "2"))):
				d.f407540(k, 1)
			d.list_close(1)
			d.list_gone()
			print("LIST PATH engine-call (f407540/list_close)")
			await _frames(60)
			continue
		var sel: bool = d.ui_target_selection_mask != 0 or d.m.u8(0xa15fe5) != 0
		if sel and tapped_target < 3:
			await _frames(30)
			var tp := _arg("target", "1:0").split(":")
			var zp: Vector2 = DuelGeometry.zone(int(tp[0]), int(tp[1]), scene.game)
			print("PROMPT target selection mask=", d.ui_target_selection_mask, " a15fe5=", d.m.u8(0xa15fe5), " tap zone ", tp, " at ", zp)
			await _shot(stage + "_3_target_prompt")
			await _click(zp)
			tapped_target += 1
			await _frames(20)
			await _shot(stage + "_4_after_target")
			continue
		if not d.ui_pending.is_empty():
			print("UI_PENDING ", d.ui_pending)

func _end_turn_cycle() -> void:
	scene._probe_phase = -1
	# real mouse taps on the End Phase chip until the opponent turn starts, then until our next main phase
	var chip := Vector2(226, 510)
	if scene.game != "kaiba":
		chip = Vector2(scene.PHASE_ORIGIN) + Vector2(scene.PHASE_CELL) * 0.5 + Vector2(0, scene.PHASE_STEP * 5)   # End Phase cell (k = 5), from the scene's own constants
	else:
		chip = Vector2(scene._ph_pos[5][0] + scene._phase_mask.get_width() / 16.0, scene._ph_pos[5][1] + 20)
	print("TURN-CYCLE End Phase chip at ", chip)
	var seen_opp := false
	var nos := 0
	for f in 2000:
		await get_tree().process_frame
		var d = scene._duel
		var tb: int = d.m.u16(0xa133f2) & 1
		if tb == 1: seen_opp = true
		if not d.dialog_open.is_empty() and int(d.dialog_open.get("type", 0)) in [8, 9]:
			# board pick (End Phase hand-size discard): tap our first hand card
			await _frames(20)
			var hp := Vector2(-1, -1)
			for h: Dictionary in scene._hit_cards:
				if int(h.get("p", -1)) == 0 and int(h.get("loc", -1)) == 11:
					var hr: Rect2 = h["rect"]; hp = hr.get_center() + Vector2(0, -hr.size.y * 0.2); break
			if hp.x > 0 and f % 30 == 0:
				print("TURN-CYCLE discard pick (hand-size) dialog ", d.dialog_open, " tap ", hp)
				await _click(hp)
			continue
		if not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(30)
			nos += 1
			if _arg("cycle_yes") == "1" and seen_opp and tb == 0 and int(d.dialog_open.get("msg", 0)) in [258, 204, 197]:
				print("TURN-CYCLE Draw-phase prompt on our 2nd turn -> Yes ", _state())
				await _dlg_click(1, "turncycle_yes")
				await _frames(40)
				return
			print("TURN-CYCLE dialog ", d.dialog_open, " (turn_bits=", tb, " seen_opp=", seen_opp, " turn_no=", CustomDuelOps.turn_number(d), ") -> No ", _state())
			if nos > 8 and _arg("cycle_yes") != "1":
				print("RESULT turn cycle stuck in a repeating prompt"); get_tree().quit(6); return
			await _dlg_click(0, "turncycle_no%d" % nos)
			continue
		if not d.list_open.is_empty():
			print("TURN-CYCLE list open"); break
		if f % 200 == 0:
			print("turn-cycle f", f, _state(), " phase_hover=", scene._phase_hover(), " busy=", scene._phase_busy(), " pointer=", scene._pointer_pos, " hover_card=", scene._hover_card.size(), " press_bits=", scene._press_bits, " ui_phase_hover=", scene._duel.ui_phase_hover)
		if seen_opp and tb == 0 and scene._waiting_for_player() and ((d.m.u16(0xa133f2) >> 1) & 7) == 2 and scene._presentation_backlog() == 0:
			print("TURN-CYCLE back on our main phase ", _state()); return
		if tb == 0 and scene._waiting_for_player() and f % 40 == 0:
			# The phase sheet cannot be hit-tested from synthetic motion here (scene pointer does not follow the injected
			# motion), so force the hovered cell with the scene's own test hook (_probe_phase, same as --probe-phase=5) for
			# the duration of a REAL mouse press/release on the End Phase chip; the hook is cleared right after.
			scene._probe_phase = 5
			_mouse(chip); await _frames(8); _mouse(chip, true); await _frames(3); _mouse(chip, false)
			await _frames(2)
			scene._probe_phase = -1

func _pile_ids(p: int, loc: int) -> Array:
	var out := []
	var d = scene._duel
	for i in CustomDuelOps.pile_count(d, p, loc):
		out.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, loc, i)))
	return out

func _board() -> String:
	var d = scene._duel
	var parts := []
	for p in 2:
		var fz := []
		for z in 11:
			if CustomDuelOps.zone_idx(d, p, z) != 0 and CustomDuelOps.zone_id(d, p, z) != 0:
				fz.append("z%d:%d%s%s" % [z, CustomDuelOps.zone_id(d, p, z), "" if CustomDuelOps.is_face_up(d, p, z) else "(fd)", "" if z >= 5 else (("A" if CustomDuelOps.is_atk_pos(d, p, z) else "D") + "@%d/%d" % [CustomDuelOps.eff_atk(d, p, z), CustomDuelOps.eff_def(d, p, z)])])
		parts.append("P%d hand=%s field=%s gy=%s ban=%s decktop=%s lp=%d" % [p, str(_pile_ids(p, 11)), str(fz), str(_pile_ids(p, 14)), str(_pile_ids(p, 15)), str(_pile_ids(p, 13).slice(0, 3)), d.m.u16(0xa13404 + 0) if false else 0])
	return " | ".join(parts)
