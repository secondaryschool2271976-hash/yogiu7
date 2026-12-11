extends Node
## !! READ FIRST. Ritual Summon driver (real duel scene, mouse clicks). Copy of ui_kitab with _ritual_flow().
## Exit code: 0 ONLY when the final board matches --expect_zone0=<card id> (default 363) AND every --expect_gy=<ids,...>
## (default 82,82,669) are in the player's GY; otherwise exit 1. A missing hand card exits 2. Do not read rc=0 from any
## other part of this file: the trailing "RIT FINAL" line is the evidence and "RIT VERDICT PASS|FAIL" is the check.
## LIMITS (not covered, say so when you cite this file): offline only (online needs the two-client relay rig);
## the duel starts from a seeded hand via Game.open_card_effect_test, not a fresh save with the pair drawn from a deck;
## materials are hand cards only unless --mats_f is given.
##  godot --path game res://tests/duel_harness/ui_ritual.tscn -- --data=DIR --game=yugi|kaiba|joey --card=669 --hand_p=669,363,82,82 --mats=82,82
## Real duel-scene driver (test only): opens the real normal_duel scene through Game.open_card_effect_test,
## then taps a hand card with REAL mouse events (warp + InputEventMouseButton), logs the engine dialog and
## screenshots each stage. Run under xvfb-run (never --headless).
##  godot --path game --rendering-driver opengl3 res://tests/duel_harness/ui_kitab.tscn -- --data=DIR --game=yugi
##    --card=2520 --field_o=2907:0:0 --grave_p=2842 --grave_o=2907 --out=/tmp/shots --tag=2520_yugi [--lang=a]
var scene: Node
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

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	tag = _arg("tag", "t")
	out = _arg("out", "/tmp/shots")
	Paths.data_dir = _arg("data")
	if _arg("lang") != "":
		Assets.lang = _arg("lang")
	var card := int(_arg("card"))
	var opts := {"game": _arg("game", "yugi"), "hand_p": _list(_arg("hand_p", str(card)), 0), "hand_o": _list(_arg("hand_o"), 0),
		"field_p": _list(_arg("field_p"), 1), "field_o": _list(_arg("field_o"), 1),
		"grave_p": _list(_arg("grave_p"), 0), "grave_o": _list(_arg("grave_o"), 0)}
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
			"field": [opts["field_p"], opts["field_o"]], "grave": [opts["grave_p"], opts["grave_o"]], "lp": [], "fusion": [[], []], "decks": [null, null], "hot_seat": false}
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
			await _dlg_click(int(_arg("pre_answer", "0")), "pre_ans%d" % nos)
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
	if opts["game"] == "joey": _jdiag("before_tap")
	var pos := _hand_pos(0, card)
	print("hand pos for ", card, " = ", pos, " hit_cards=", scene._hit_cards.size())
	if pos.x < 0:
		print("RESULT no hand card"); get_tree().quit(2); return
	_mouse(pos)
	await _frames(15)
	await _shot("1_hover")
	print("BOARD before: ", _board())
	# Un Hechizo en la mano ofrece Colocar primero (orden 0x59df1c): clic derecho hasta Activar
	# (accion 3) y clic izquierdo para confirmar, los mismos eventos que un jugador.
	var act_now: int = _cur_action()
	print("ACT cursor action on hover = ", act_now)
	var cycles := 0
	while act_now != 3 and cycles < 4:
		await _rclick(pos)
		cycles += 1
		act_now = _cur_action()
		print("ACT right-click ", cycles, " -> cursor action ", act_now)
	if act_now != 3:
		print("RESULT the cursor never reached Activate (action 3) on ", card)
		get_tree().quit(7)
		return
	await _click(pos)
	if opts["game"] == "joey":
		_jdiag("after_tap_immediate")
		await _frames(60)
		_jdiag("after_tap_60f")
	await _ritual_flow()
	if false and _arg("set_then_activate") == "1":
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

func _flow(stage: String) -> void:
	var answers := _list(_arg("answers", ""), 0)
	var tgt := _arg("target", "1:0")   # p:zone of the monster/zone to tap when the engine asks for a target
	var ai := 0
	var last := ""
	var shots := 0
	var tapped_target := 0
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
			await _dlg_click(ans, stage + "_3_dialog%d" % ai)
			continue
		if not d.list_open.is_empty():
			await _frames(30)
			print("PROMPT list ", d.list_open.keys(), " custom_pick=", d.list_open.get("custom_pick", {}).keys())
			await _shot(stage + "_3_list")
			var keep: Array = d.list_open.get("custom_pick", {}).get("keep", [])
			var names := []
			for k in keep.size():
				names.append(CustomDuelOps.raw_id(d, d.m.u16(0xa11624 + k * 4) & 0xfff))
			print("LIST entries ", names, " (list answered through engine calls f407540/list_close, NOT a mouse tap)")
			for k in mini(keep.size(), int(_arg("picks", "2"))):
				d.f407540(k, 1)
			d.list_close(1)
			d.list_gone()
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


func _field_pos(p: int, z: int) -> Vector2:
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == 0 and int(h.get("i", -1)) == z:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5
	return Vector2(-1, -1)

## Ritual drive: activate already tapped; click each material (hand ids via --mats, field zones via --mats_f) in the
## material-selection window, then log the board until the engine settles.
func _cur_action() -> int:
	# Bits 2-5 de 0xa13408: la accion que muestra el cursor (3 = activar, 4 = colocar).
	if scene._duel == null:
		return -1
	return int((scene._duel.m.u32(0xa13408) >> 2) & 0xf)


func _rclick(pos: Vector2) -> void:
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
	var b2: InputEventMouseButton = b.duplicate()
	b2.pressed = false
	b2.button_mask = 0
	Input.parse_input_event(b2)
	await _frames(8)


func _list_ids(d) -> Array:
	var r: Array = []
	for i in d.f4073e0():
		r.append(d.cards.id_of(d.f4073f0(i)))
	return r


func _ritual_flow() -> void:
	var mats := _list(_arg("mats", ""), 0)
	var matsf := _list(_arg("mats_f", ""), 0)
	var d = scene._duel
	for w in 400:
		await get_tree().process_frame
		# La ventana de lista del motor puede abrirse antes del cuadro de niveles: es la pregunta
		# "cual de las copias del monstruo nombrado" (669 -> 363/3129). Se fotografia tal cual la ve
		# el jugador y se toca la fila de --pick=<id>.
		if not d.list_open.is_empty():
			var lw = scene._list_window
			if lw != null and is_instance_valid(lw) and not bool(lw.closing):
				var want := int(_arg("pick", "0"))
				var row := -1
				for ri in d.f4073e0():
					if d.cards.id_of(d.f4073f0(ri)) == want: row = ri
				# La ventana se abre con la animacion del original: mientras t != 0 se dibuja
				# escalada desde su origen y las cartas aun no se ven. Se espera a que acabe.
				var wt := 0
				while int(lw.t) != 0 and wt < 180:
					await get_tree().process_frame
					wt += 1
				await _frames(8)
				await _shot("r0_namepick")
				print("RIT NAMEPICK rows=", d.f4073e0(), " ids=", _list_ids(d), " want=", want, " row=", row, " mode=", lw.mode, " native=", lw.native_selection, " custom=", str(d.list_open.get("custom_pick", {}).keys()), " slots=", lw.slot_exists)
				if row >= 0:
					var npos: Vector2 = Vector2(lw._slot_pos(row))
					print("RIT click name row ", row, " at ", npos, " window_size=", lw.size, " top_left=", lw._top_left())
					await _click(npos)
					await _frames(60)
					print("RIT after name pick: ", _state(), " | ", _board())
			continue
		if d.m.u8(0xa15fe1) != 0 and d.m.u8(0xa15fe0) == 0x64 and not d.dialog_open.is_empty() and int(d.dialog_open.get("type", d.dialog_open.get("literal", 0))) == 9: break
	await _frames(40)
	print("RIT after tap: ", _state(), " | ", _board(), " a15fe0=%x a15fe1=%d" % [d.m.u8(0xa15fe0), d.m.u8(0xa15fe1)])
	await _shot("r1_window")
	for mid in mats:
		var pos := _hand_pos(0, mid)
		print("RIT click hand mat ", mid, " at ", pos)
		if pos.x < 0: continue
		await _click(pos)
		await _frames(40)
		print("RIT after mat ", mid, ": ", _board(), " a15fe1=%d" % d.m.u8(0xa15fe1))
	for z in matsf:
		var pos2 := _field_pos(0, z)
		print("RIT click field mat zone ", z, " at ", pos2)
		if pos2.x < 0: continue
		await _click(pos2)
		await _frames(40)
		print("RIT after fmat ", z, ": ", _board(), " a15fe1=%d" % d.m.u8(0xa15fe1))
	await _frames(40)
	print("RIT pre-pos dialog ", d.dialog_open, " ", _dlg_text())
	await _shot("r1b_pos")
	var okc := await _dlg_click(int(_arg("pos_answer", "0")), "pos")
	print("RIT pos click ", okc)
	for i in 12:
		await _frames(30)
		print("RIT settle ", i, ": ", _state(), " | ", _board(), " a15fe0=%x a15fe1=%d" % [d.m.u8(0xa15fe0), d.m.u8(0xa15fe1)])
	await _shot("r2_end")
	print("RIT FINAL ", _board())
	var e0 := int(_arg("expect_zone0", "363"))
	var egy := _list(_arg("expect_gy", "82,82,669"), 0)
	var eng = scene._duel
	var z0: int = -1
	var gy: Array = []
	var board := _board()
	var ok := board.find("z0:%dA" % e0) >= 0 or board.find("z0:%dD" % e0) >= 0
	var gy_start := board.find("gy=[")
	if gy_start >= 0:
		var gy_str := board.substr(gy_start + 4, board.find("]", gy_start) - gy_start - 4)
		for part in gy_str.split(","):
			if part.strip_edges() != "": gy.append(int(part.strip_edges()))
	var pool := gy.duplicate()
	for g in egy:
		var gi := pool.find(g)
		if gi < 0: ok = false
		else: pool.remove_at(gi)
	print("RIT VERDICT ", "PASS" if ok else "FAIL", " expect_zone0=", e0, " expect_gy=", egy, " gy_seen=", gy)
	get_tree().quit(0 if ok else 1)
