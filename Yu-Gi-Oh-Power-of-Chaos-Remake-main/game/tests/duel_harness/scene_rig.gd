extends Node
## Interactive real-scene rig. Starts the Test-screen duel (Game.open_card_effect_test) and executes
## command lines appended to /tmp/rig/cmd. Mouse input is real X11 input through xdotool (xvfb), screenshots
## are the rendered viewport. Usage: xvfb-run -a godot --path game res://tests/duel_harness/scene_rig.tscn -- --data=DIR --opts=FILE
const CMD := "/tmp/rig/cmd"
const OUT := "/tmp/rig/out.log"
var _seen := 0
var _frames := 0
var _shots := 0
var _mode_bad := false

## Filename stamp so a screenshot can never be quoted without its verified mode: the loaded
## game id plus the md5 of the image that mode's engine loads from this data pack.
var _engine_id := ""  # the game the DUEL ENGINE actually loaded (not the id we asked for)

func _mode_stamp() -> String:
	var id := _engine_id if _engine_id != "" else Game.current_game
	if id == "joey":
		return "joey-native"  # joey_image.bin is not what the Joey engine loads; never stamp its md5
	var img_path: String = Paths.data_dir.path_join("common/duel/%s_image.bin" % id)
	var md5 := FileAccess.get_md5(img_path).substr(0, 8) if FileAccess.file_exists(img_path) else "noimg"
	return "%s-%s" % [id, md5]

func _arg(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.substr(k.length() + 3)
	return ""

func _say(s: String) -> void:
	var f := FileAccess.open(OUT, FileAccess.READ_WRITE) if FileAccess.file_exists(OUT) else FileAccess.open(OUT, FileAccess.WRITE)
	f.seek_end()
	f.store_line(s)
	f.close()
	print("RIG ", s)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/rig")
	for p in [CMD, OUT]:
		var f := FileAccess.open(p, FileAccess.WRITE); f.close()
	await get_tree().create_timer(1.0).timeout
	var opts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("opts")))
	if opts.has("lang"): Assets.set_language(str(opts["lang"]))
	Game.open_card_effect_test(opts)
	_say("started fps=%d win=%s" % [Engine.get_frames_per_second(), str(DisplayServer.window_get_size())])

	# open_card_effect_test silently coerces an unknown or uninstalled game to "yugi"; say what we ACTUALLY got.
	_say("game_loaded current_game=%s (requested %s)" % [Game.current_game, str(opts.get("game", "yugi"))])
	if Game.mode_rejected:
		_mode_bad = true
		_say("!! GAME ID REJECTED by the engine: '%s' unknown or not installed" % str(opts.get("game", "yugi")))
	# Game.current_game is assigned FROM the request, so comparing it proves nothing. Read the truth the
	# duel engine reports: the image it actually loaded. Give the duel a few frames to exist.
	var d = null
	for _i in 6:
		await get_tree().process_frame
		d = _duel()
		if d != null and "loaded_image_path" in d and str(d.loaded_image_path) != "":
			break
	if d != null and "loaded_image_path" in d and str(d.loaded_image_path) != "":
		var lp: String = str(d.loaded_image_path)
		_engine_id = lp.get_file().get_basename().replace("_image", "")
		if _engine_id == "joey-native": _engine_id = "joey"
		# Joey: the adapter loads yugi_image.bin for its memory view, so the image says nothing about the engine. Key on the
		# engine identity (rules_game + native_version >= 1300). --break_identity=1 is the mutation: it skips this and
		# falls back to the image name, so a Joey run must then exit 5.
		var _ident := "image"
		if _arg("break_identity") != "1" and "rules_game" in d and str(d.rules_game) == "joey" and int(d.native_version) >= 1300:
			_engine_id = "joey"
			_ident = "rules_game=joey native_version=%d" % int(d.native_version)
		_say("engine_loaded id=%s via=%s path=%s" % [_engine_id, _ident, lp])
		if _engine_id != str(opts.get("game", "yugi")):
			_mode_bad = true
			_say("!! MODE MISMATCH requested=%s engine_loaded=%s: any screenshot from this rig is NOT %s" % [str(opts.get("game", "yugi")), _engine_id, str(opts.get("game", "yugi"))])
	else:
		_say("!! NO ENGINE TRUTH: could not read duel.loaded_image_path; mode unverified")
		_mode_bad = true
	if _mode_bad:
		_say("!! quitting 5")
		get_tree().quit(5)
		return

func _scr() -> Node:
	return Game._screen

func _duel():
	var s := _scr()
	return s._duel if s != null and "_duel" in s else null

func _pile(d, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(d, p, loc):
		out.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, loc, i)))
	return out

func _state() -> String:
	var d = _duel()
	if d == null: return "no duel"
	var s := []
	for p in 2:
		var field := {}
		for z in 11:
			var id := CustomDuelOps.zone_id(d, p, z)
			if id != 0 and CustomDuelOps.zone_idx(d, p, z) != 0:
				field[z] = "%d%s%s" % [id, "" if CustomDuelOps.is_face_up(d, p, z) else "(fd)", ("@%d" % CustomDuelOps.eff_atk(d, p, z)) if z < 5 else ""]
		s.append("P%d lp=%d hand=%s field=%s gy=%s banish=%s deck=%d fusion=%s" % [p, CustomDuelOps.get_lp(d, p), _pile(d, p, 11), field, _pile(d, p, 14), _pile(d, p, 15), CustomDuelOps.pile_count(d, p, 13), _pile(d, p, 12)])
	var dlg: String = str(d.dialog_open).substr(0, 260)
	return " | ".join(s) + " | phase=%d turn=%d | dlg=%s list=%s ui_pending=%d sel_mask=%d wait=%s" % [CustomDuelOps.phase(d), CustomDuelOps.turn_number(d), dlg, str(d.list_open.keys()), d.ui_pending.size(), d.ui_target_selection_mask, str(_scr()._waiting_for_player())]

func _x(args: Array) -> void:
	var out := []
	OS.execute("xdotool", args, out)

func _click(x: int, y: int, right := false) -> void:
	# real X11 pointer: move, small settle, press, release
	_x(["mousemove", str(x), str(y)])
	OS.delay_msec(250)
	_x(["click", "3" if right else "1"])

func _buttons_of(node: Node, out: Array) -> void:
	for ch in node.get_children():
		if ch is Button and ch.visible:
			out.append(ch)
		_buttons_of(ch, out)


func _actions_line() -> String:
	var dm = _duel()
	var mp = Game._mobile_pointer
	if is_instance_valid(mp):
		var acts: Array = mp._extract_actions(dm)
		return "ACTIONS %s names=%s mask=0x%x" % [str(acts), str(acts.map(func(x): return mp._action_name(x))), dm.m.u16(0xa1340a)]
	return "ACTIONS no-mobile-pointer mask=0x%x activate_offered=%s" % [dm.m.u16(0xa1340a), str((dm.m.u16(0xa1340a) & 8) != 0)]


func _cards() -> Array:
	var s := _scr()
	var out := []
	if s != null and "_hit_cards" in s:
		for c in s._hit_cards:
			var r: Rect2 = c["rect"]
			out.append("p%d loc%d i%d id%s @%d,%d" % [int(c.get("p", -1)), int(c.get("loc", -1)), int(c.get("i", -1)), str(c.get("id", "?")), int(r.get_center().x), int(r.get_center().y)])
	return out

func _exec(line: String) -> void:
	var a := line.strip_edges().split(" ", false)
	if a.is_empty(): return
	match a[0]:
		"state": _say("STATE " + _state())
		"cards": _say("CARDS " + "; ".join(_cards()))
		"shot":
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var p := "/tmp/rig/%s__%s.png" % [a[1], _mode_stamp()]
			img.save_png(p)
			_say("SHOT " + p)
		"click": _click(int(a[1]), int(a[2]))
		"rclick": _click(int(a[1]), int(a[2]), true)
		"move": _x(["mousemove", a[1], a[2]])
		"find":  # find loc: click the card whose p/loc/i match: find P LOC I [right]
			for c in _scr()._hit_cards:
				if int(c.get("p", -1)) == int(a[1]) and int(c.get("loc", -1)) == int(a[2]) and int(c.get("i", -1)) == int(a[3]):
					var r: Rect2 = c["rect"]
					_click(int(r.get_center().x), int(r.get_center().y), a.size() > 4)
					_say("CLICKED p%s loc%s i%s" % [a[1], a[2], a[3]])
					return
			_say("NOT FOUND %s" % line)
		"zone":  # click empty zone P Z
			var pos: Vector2 = DuelGeometry.zone(int(a[1]), int(a[2]), _scr().game)
			_click(int(pos.x), int(pos.y))
			_say("ZONECLICK %s" % str(pos))
		"loc":  # loc P LOC I : click a pile slot (11 hand, 12 fusion, 13 deck, 14 grave, 15 banish)
			var dq = _duel()
			var cnt: int = CustomDuelOps.pile_count(dq, int(a[1]), int(a[2]))
			var pos2: Vector2 = DuelGeometry.location(int(a[1]), int(a[2]), int(a[3]) if a.size() > 3 else 0, cnt)
			_click(int(pos2.x), int(pos2.y))
			_say("LOCCLICK %s count=%d at %s" % [line, cnt, str(pos2)])
		"actions":  # actions : the pile action menu the player sees right now (mask + labels)
			var dm = _duel()
			var mp = Game._mobile_pointer
			if is_instance_valid(mp):
				var acts: Array = mp._extract_actions(dm)
				_say("ACTIONS %s names=%s mask=0x%x" % [str(acts), str(acts.map(func(x): return mp._action_name(x))), dm.m.u16(0xa1340a)])
			else:
				# Desktop builds no touch pointer; bit 3 is the Activate option (bit n -> action n+1, action 4 = Activate).
				_say("ACTIONS no-mobile-pointer mask=0x%x activate_offered=%s" % [dm.m.u16(0xa1340a), str((dm.m.u16(0xa1340a) & 8) != 0)])
		"tap":  # tap X Y : synthesize the touch the mobile pointer reads (xdotool clicks are ignored there)
			var tpos := Vector2(int(a[1]), int(a[2]))
			var tdown := InputEventScreenTouch.new()
			tdown.position = tpos
			tdown.index = 0
			tdown.pressed = true
			Input.parse_input_event(tdown)
			await get_tree().process_frame
			var tup := InputEventScreenTouch.new()
			tup.position = tpos
			tup.index = 0
			tup.pressed = false
			Input.parse_input_event(tup)
			_say("TAP %s" % str(tpos))
		"tfind":  # tfind P LOC I : tap the card whose p/loc/i match
			var thit := false
			for c in _scr()._hit_cards:
				if int(c.get("p", -1)) == int(a[1]) and int(c.get("loc", -1)) == int(a[2]) and int(c.get("i", -1)) == int(a[3]):
					var tr: Rect2 = c["rect"]
					var tpos2: Vector2 = tr.get_center()
					var d1 := InputEventScreenTouch.new()
					d1.position = tpos2
					d1.index = 0
					d1.pressed = true
					Input.parse_input_event(d1)
					await get_tree().process_frame
					var u1 := InputEventScreenTouch.new()
					u1.position = tpos2
					u1.index = 0
					u1.pressed = false
					Input.parse_input_event(u1)
					_say("TFIND tapped p%s loc%s i%s at %s" % [a[1], a[2], a[3], str(tpos2)])
					thit = true
					break
			if not thit:
				_say("TFIND NOT FOUND %s" % line)
		"alist":  # alist : visible action entries of the player-facing pointer menu
			var mpl = Game._mobile_pointer
			if not is_instance_valid(mpl):
				_say("ALIST no-mobile-pointer")
			else:
				var labs := []
				for i in mpl._choices.size():
					var bl: Button = mpl._choices[i]
					if bl.visible:
						labs.append("%d:%s@%s" % [i, str(bl.text), str(bl.get_global_rect().get_center())])
				_say("ALIST menu_visible=%s %s" % [str(mpl._menu.visible), ", ".join(labs)])
		"hover":  # hover P LOC I : move the pointer onto a card without clicking (the state-10 pointer step)
			var hv := false
			for c in _scr()._hit_cards:
				if int(c.get("p", -1)) == int(a[1]) and int(c.get("loc", -1)) == int(a[2]) and int(c.get("i", -1)) == int(a[3]):
					var hr: Rect2 = c["rect"]
					_x(["mousemove", str(int(hr.get_center().x)), str(int(hr.get_center().y))])
					_say("HOVER p%s loc%s i%s at %s" % [a[1], a[2], a[3], str(hr.get_center())])
					hv = true
					break
			if not hv:
				_say("HOVER NOT FOUND %s" % line)
		"sel":  # sel P LOC I : hover a card, settle, then click it (hover-then-click, the player order)
			for c in _scr()._hit_cards:
				if int(c.get("p", -1)) == int(a[1]) and int(c.get("loc", -1)) == int(a[2]) and int(c.get("i", -1)) == int(a[3]):
					var sr: Rect2 = c["rect"]
					_x(["mousemove", str(int(sr.get_center().x)), str(int(sr.get_center().y))])
					OS.delay_msec(400)
					_x(["click", "1"])
					_say("SEL p%s loc%s i%s at %s" % [a[1], a[2], a[3], str(sr.get_center())])
					break
		"oppflow2":  # oppflow2 [yes|no] : same as oppflow but the Yes/No box is answered with a real pointer click
			var sc_p = _scr()
			var dq_p = _duel()
			var t0_p := Time.get_ticks_msec()
			while (sc_p._dialog_box == null or not is_instance_valid(sc_p._dialog_box)) and Time.get_ticks_msec() - t0_p < 40000:
				await get_tree().create_timer(0.2).timeout
			if sc_p._dialog_box == null or not is_instance_valid(sc_p._dialog_box):
				_say("OPP2 no dialog within 40s")
				return
			var wp = sc_p._dialog_box
			var want_ans := 1 if (a.size() < 2 or str(a[1]) == "yes") else 0
			var target_rect := Rect2()
			var found_item := false
			for it in wp._items:
				if int(it.get("answer", -99)) == want_ans:
					target_rect = it.get("rect", Rect2())
					found_item = true
					break
			_say("OPP2 DLG t=%d items=%s target=%s" % [int(wp._t), str(wp._items.size()), str(target_rect)])
			# wait for the box to finish opening, then click the button the way the player does
			var t1_p := Time.get_ticks_msec()
			while int(wp._t) != 0 and Time.get_ticks_msec() - t1_p < 6000:
				await get_tree().create_timer(0.1).timeout
			await get_tree().create_timer(0.3).timeout
			_say("OPP2 t_now=%d" % int(wp._t))
			var ctr_p: Vector2 = target_rect.get_center()
			_x(["mousemove", str(int(ctr_p.x)), str(int(ctr_p.y))])
			OS.delay_msec(300)
			_x(["click", "1"])
			_say("OPP2 CLICKED yes/no at %s" % str(ctr_p))
			await get_tree().create_timer(1.0).timeout
			_say("OPP2 dlg_after=%s" % str(not dq_p.dialog_open.is_empty()))
			var hr3 := false
			for c in sc_p._hit_cards:
				if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 0 and int(c.get("i", -1)) == 0:
					var rr3: Rect2 = c["rect"]
					_x(["mousemove", str(int(rr3.get_center().x)), str(int(rr3.get_center().y))])
					_say("OPP2 HOVER p0 loc0 i0 at %s" % str(rr3.get_center()))
					hr3 = true
					break
			if not hr3:
				_say("OPP2 HOVER not found")
			await get_tree().create_timer(1.0).timeout
			var hover_mask: int = dq_p.m.u16(0xa1340a)
			_say("OPP2 MASK hover=0x%x dlgst=%d" % [hover_mask, dq_p.m.u8(0xa16090)])
			_x(["click", "1"])
			_say("OPP2 CLICKED card")
			for k in 4:
				await get_tree().create_timer(2.0).timeout
				_say("OPP2 T+%ds fce=0x%x res=0x%x cnt=%d dlgst=%d mask=0x%x" % [(k + 1) * 2, dq_p.m.u16(0xa15fce), dq_p.m.u8(0xa15fd0), dq_p.m.u16(0xa15fc0), dq_p.m.u8(0xa16090), dq_p.m.u16(0xa1340a)])
				_say("OPP2 T+%ds %s" % [(k + 1) * 2, _state()])
			# The cell asserts the outcome, not the log: LV8 still on the field, Dark Hole in P1's graveyard.
			var lv8_alive: bool = CustomDuelOps.zone_id(dq_p, 0, 0) == 2593
			var dh_in_gy: bool = _pile(dq_p, 1, 14).has(335)
			var offered: bool = (hover_mask & 8) != 0
			var ok: bool = lv8_alive and dh_in_gy and offered
			_say("OPP2 RESULT offered=%s lv8_alive=%s dh_in_gy=%s -> %s" % [str(offered), str(lv8_alive), str(dh_in_gy), "PASS" if ok else "FAIL"])
		"prows":  # prows : the live pick-list rows (card_name_picker) as the player sees them
			var pk = _scr()._declare_picker
			if pk == null or not is_instance_valid(pk):
				_say("PROWS no-picker")
			else:
				var bs: Array = []
				_buttons_of(pk, bs)
				var rs := []
				for i in bs.size():
					rs.append("%d:'%s'@%s" % [i, str(bs[i].text), str(bs[i].get_global_rect().get_center())])
				_say("PROWS %s" % " | ".join(rs))
		"c4flow2":  # c4flow2 : cell 4 - Imsety from hand, both picks made by the player through the real UI
			var sc5 = _scr()
			var dq5 = _duel()
			var z5: Vector2 = DuelGeometry.zone(0, 2)
			_x(["mousemove", str(int(z5.x)), str(int(z5.y))])
			OS.delay_msec(200)
			_x(["click", "1"])
			await get_tree().create_timer(1.2).timeout
			for pass_i in 2:
				for c in sc5._hit_cards:
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11 and str(c.get("id", "")) == "3401":
						var r5: Rect2 = c["rect"]
						_x(["mousemove", str(int(r5.get_center().x)), str(int(r5.get_center().y))])
						OS.delay_msec(300)
						_x(["click", "1"])
						_say("C4B clicked Imsety pass %d at %s" % [pass_i, str(r5.get_center())])
						break
				await get_tree().create_timer(2.2).timeout
			_say("C4B mask=0x%x dlg=%s" % [dq5.m.u16(0xa1340a), str(not dq5.dialog_open.is_empty())])
			for k in 6:
				var t5 := Time.get_ticks_msec()
				var pk5 = null
				while Time.get_ticks_msec() - t5 < 7000:
					pk5 = sc5._declare_picker
					if (pk5 != null and is_instance_valid(pk5)) or (sc5._dialog_box != null and is_instance_valid(sc5._dialog_box)):
						break
					await get_tree().create_timer(0.2).timeout
				if pk5 != null and is_instance_valid(pk5):
					var bs5: Array = []
					_buttons_of(pk5, bs5)
					var rws := []
					for i in bs5.size():
						rws.append("%d:'%s'" % [i, str(bs5[i].text)])
					_say("C4B PICKER %d rows=%s" % [k, " | ".join(rws)])
					if bs5.is_empty():
						_say("C4B picker with no rows")
						break
					var pc: Vector2 = bs5[0].get_global_rect().get_center()
					_x(["mousemove", str(int(pc.x)), str(int(pc.y))])
					OS.delay_msec(300)
					_x(["click", "1"])
					_say("C4B pressed row 0 at %s" % str(pc))
					await get_tree().create_timer(1.4).timeout
					continue
				if sc5._dialog_box != null and is_instance_valid(sc5._dialog_box):
					var w5 = sc5._dialog_box
					var y5 := Rect2()
					for it in w5._items:
						if int(it.get("answer", -99)) == 1:
							y5 = it.get("rect", Rect2())
					_say("C4B BOX %d literal='%s'" % [k, str(w5.data.get("literal", ""))])
					if y5.size == Vector2.ZERO:
						break
					var c5: Vector2 = y5.get_center()
					_x(["mousemove", str(int(c5.x)), str(int(c5.y))])
					OS.delay_msec(300)
					_x(["click", "1"])
					await get_tree().create_timer(1.4).timeout
					continue
				_say("C4B no ui after %d" % k)
				break
			await get_tree().create_timer(1.0).timeout
			_say("C4B STATE " + _state())
			var gy5: Array = _pile(dq5, 0, 14)
			var hand5: Array = _pile(dq5, 0, 11)
			var ok5: bool = gy5.has(3401) and gy5.has(81) and hand5.has(3400)
			_say("C4B RESULT gy=%s hand=%s -> %s" % [str(gy5), str(hand5), "PASS" if ok5 else "FAIL"])
		"c4flow":  # c4flow : cell 4 on the real scene - Imsety from hand, both picks made by the player
			var sc4 = _scr()
			var dq4 = _duel()
			var z4: Vector2 = DuelGeometry.zone(0, 2)
			_x(["mousemove", str(int(z4.x)), str(int(z4.y))])
			OS.delay_msec(200)
			_x(["click", "1"])
			await get_tree().create_timer(1.0).timeout
			_say("C4 phase=%d after zone click" % CustomDuelOps.phase(dq4))
			for pass_i in 2:
				for c in sc4._hit_cards:
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11 and str(c.get("id", "")) == "3401":
						var r4: Rect2 = c["rect"]
						_x(["mousemove", str(int(r4.get_center().x)), str(int(r4.get_center().y))])
						OS.delay_msec(300)
						_x(["click", "1"])
						_say("C4 clicked Imsety pass %d at %s" % [pass_i, str(r4.get_center())])
						break
				await get_tree().create_timer(2.2).timeout
			_say("C4 mask=0x%x dlg=%s" % [dq4.m.u16(0xa1340a), str(not dq4.dialog_open.is_empty())])
			for k in 6:
				var t4 := Time.get_ticks_msec()
				while (sc4._dialog_box == null or not is_instance_valid(sc4._dialog_box)) and Time.get_ticks_msec() - t4 < 6000:
					await get_tree().create_timer(0.2).timeout
				if sc4._dialog_box == null or not is_instance_valid(sc4._dialog_box):
					_say("C4 no more boxes after %d" % k)
					break
				var w4 = sc4._dialog_box
				var rows4 := []
				var yes_rect := Rect2()
				for it in w4._items:
					rows4.append("ans=%d rect=%s" % [int(it.get("answer", -99)), str(it.get("rect", Rect2()))])
					if int(it.get("answer", -99)) == 1:
						yes_rect = it.get("rect", Rect2())
				_say("C4 BOX %d literal='%s' items=%s" % [k, str(w4.data.get("literal", "")), " | ".join(rows4)])
				if yes_rect.size == Vector2.ZERO:
					_say("C4 no yes button on box %d" % k)
					break
				var c4: Vector2 = yes_rect.get_center()
				_x(["mousemove", str(int(c4.x)), str(int(c4.y))])
				OS.delay_msec(300)
				_x(["click", "1"])
				await get_tree().create_timer(1.2).timeout
			await get_tree().create_timer(1.0).timeout
			_say("C4 STATE " + _state())
			var gy4: Array = _pile(dq4, 0, 14)
			var hand4: Array = _pile(dq4, 0, 11)
			var ok4: bool = gy4.has(3401) and gy4.has(81) and hand4.has(3400)
			_say("C4 RESULT gy=%s hand=%s -> %s" % [str(gy4), str(hand4), "PASS" if ok4 else "FAIL"])
		"oppflow":  # oppflow [answer] : the whole opponent-side response sequence as the player gives it
			var sc_o = _scr()
			var dq_o = _duel()
			var t0_o := Time.get_ticks_msec()
			while (sc_o._dialog_box == null or not is_instance_valid(sc_o._dialog_box)) and Time.get_ticks_msec() - t0_o < 30000:
				await get_tree().create_timer(0.2).timeout
			if sc_o._dialog_box == null or not is_instance_valid(sc_o._dialog_box):
				_say("OPP no dialog within 30s")
				return
			var wd = sc_o._dialog_box
			var irows := []
			for it in wd._items:
				irows.append("%s ans=%d rect=%s" % [str(it.get("kind", "?")), int(it.get("answer", -99)), str(it.get("rect", Rect2()))])
			_say("OPP DLG t=%d type=%d msg=%s items=%s" % [int(wd._t), int(wd.type), str(wd.data.get("msg", -1)), " | ".join(irows)])
			await get_tree().create_timer(0.4).timeout
			var ansv := int(a[1]) if a.size() > 1 else 1
			wd._request_answer(ansv)
			_say("OPP ANSWERED %d" % ansv)
			await get_tree().create_timer(0.6).timeout
			var hr2 := false
			for c in sc_o._hit_cards:
				if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 0 and int(c.get("i", -1)) == 0:
					var rr: Rect2 = c["rect"]
					_x(["mousemove", str(int(rr.get_center().x)), str(int(rr.get_center().y))])
					_say("OPP HOVER p0 loc0 i0 at %s" % str(rr.get_center()))
					hr2 = true
					break
			if not hr2:
				_say("OPP HOVER not found")
			await get_tree().create_timer(1.0).timeout
			_say("OPP MASK after hover=0x%x dlgst=%d list=%s" % [dq_o.m.u16(0xa1340a), dq_o.m.u8(0xa16090), str(dq_o.list_open.keys())])
			_say("OPP ACTIONS " + _actions_line())
			await get_tree().create_timer(0.4).timeout
			_x(["click", "1"])
			_say("OPP CLICKED card")
			await get_tree().create_timer(1.2).timeout
			_say("OPP MASK after click=0x%x dlgst=%d list=%s" % [dq_o.m.u16(0xa1340a), dq_o.m.u8(0xa16090), str(dq_o.list_open.keys())])
			_say("OPP STATE " + _state())
		"dbtns":  # dbtns : the live dialog window clickable items (rect, answer, kind) and open progress
			var sc_w = _scr()
			var w = sc_w._dialog_box
			if w == null or not is_instance_valid(w):
				_say("DBTNS no-dialog-window")
			else:
				var rows := []
				for it in w._items:
					rows.append("%s ans=%d rect=%s" % [str(it.get("kind", "?")), int(it.get("answer", -99)), str(it.get("rect", Rect2()))])
				_say("DBTNS t=%d type=%d pos=%s items=%s" % [int(w._t), int(w.type), str(w.position), " | ".join(rows)])
		"dans":  # dans <v> : answer the live dialog through the window button path (control, not a pointer click)
			var sc_a = _scr()
			var wa = sc_a._dialog_box
			if wa == null or not is_instance_valid(wa):
				_say("DANS no-dialog-window")
			else:
				wa._request_answer(int(a[1]))
				_say("DANS answered %s" % a[1])
		"abtn":  # abtn <label> : press a visible action entry the way the player does
			var mpa = Game._mobile_pointer
			if not is_instance_valid(mpa):
				_say("ABTN no-mobile-pointer")
			else:
				var hit_btn := false
				for i in mpa._choices.size():
					var ba: Button = mpa._choices[i]
					if ba.visible and str(ba.text).to_lower().find(str(a[1]).to_lower()) >= 0:
						var ctr: Vector2 = ba.get_global_rect().get_center()
						mpa._choose(ctr)
						_say("ABTN pressed '%s' at %s" % [str(ba.text), str(ctr)])
						hit_btn = true
						break
				if not hit_btn:
					_say("ABTN no visible entry matching '%s'" % str(a[1]))
		"wait":  # wait dlg|list|none [secs] : block until that prompt state holds (no fixed sleeps)
			var want := a[1]
			var secs := float(a[2]) if a.size() > 2 else 8.0
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
				var dw = _duel()
				var has_d: bool = dw != null and not dw.dialog_open.is_empty()
				var has_l: bool = dw != null and not dw.list_open.is_empty()
				if (want == "dlg" and has_d) or (want == "list" and has_l) or (want == "none" and not has_d and not has_l):
					_say("WAIT %s ok after %d ms" % [want, Time.get_ticks_msec() - t0])
					return
				await get_tree().create_timer(0.2).timeout
			_say("WAIT %s TIMEOUT" % want)
		"key": _x(["key", a[1]])
		"pos":
			var d = _duel()
			var o := []
			for pp in 2:
				for z in 5:
					if CustomDuelOps.zone_id(d, pp, z) != 0:
						o.append("p%d z%d id%d atkpos=%s faceup=%s" % [pp, z, CustomDuelOps.zone_id(d, pp, z), str(CustomDuelOps.is_atk_pos(d, pp, z)), str(CustomDuelOps.is_face_up(d, pp, z))])
			_say("POS " + "; ".join(o))
		"mv":  # mv P FROM_LOC I TO_LOC : engine-level move of one pile card (test setup, e.g. hand -> banish)
			var dd = _duel()
			var r: int = CustomDuelOps.move_pile_card(dd, int(a[1]), int(a[2]), int(a[3]), int(a[1]), int(a[4]))
			_say("MV %s -> %d" % [line, r])
		"issue":  # issue OP A B C : engine command through Duel.issue (test setup; Joey exodia: issue 6 then issue 5 with P in bit 15 of OP)
			var di = _duel()
			var ia: Array = [int(a[1]), int(a[2]) if a.size() > 2 else 0, int(a[3]) if a.size() > 3 else 0, int(a[4]) if a.size() > 4 else 0]
			if di is JoeyPresentationAdapter:
				di.engine.f5b9170(ia[0], ia[1], ia[2], ia[3])  # the Joey engine's own command entry (Duel.issue would touch the base memory)
			else:
				di.issue(ia[0], ia[1], ia[2], ia[3])
			_say("ISSUE %s" % line)
		"idmv":  # idmv P ID TO_LOC : move the card with this id from deck/hand to a pile on the ENGINE (Joey: player index is swapped)
			var d2 = _duel()
			var eng = d2.engine if d2 is JoeyPresentationAdapter else d2
			var pe: int = (1 - int(a[1])) if eng != d2 else int(a[1])
			var src := CustomDuelOps.LOC_DECK
			var ix: int = CustomDuelOps.find_pile_index_by_id(eng, pe, src, int(a[2]))
			if ix < 0:
				src = CustomDuelOps.LOC_HAND
				ix = CustomDuelOps.find_pile_index_by_id(eng, pe, src, int(a[2]))
			var rr := -1
			if ix >= 0: rr = CustomDuelOps.move_pile_card(eng, pe, src, ix, pe, int(a[3]))
			_say("IDMV %s src=%d ix=%d -> %d" % [line, src, ix, rr])
		"lockset":  # lockset P Z MASK : set the Ojama zone-lock mask on the King/Knight standing at player P zone Z (test setup)
			var d3 = _duel()
			CustomDuelOps.zflags(d3, int(a[1]), int(a[2]))["ojama_lock"] = int(a[3])
			_say("LOCKSET %s locked=%s" % [line, str([CustomOjama.zone_locked(d3, 1 - int(a[1]), 0), CustomOjama.zone_locked(d3, 1 - int(a[1]), 1), CustomOjama.zone_locked(d3, 1 - int(a[1]), 2)])])
		"trib":  # trib P Z1 Z2 ... : tribute these monsters in ONE effect resolution (same serial) through CustomDuelOps.tribute_zone (test setup)
			var d4 = _duel()
			CustomDuelOps.state(d4)["resolve_serial"] = int(CustomDuelOps.state(d4).get("resolve_serial", 0)) + 1
			var oks := []
			for zi in range(2, a.size()):
				oks.append(CustomDuelOps.tribute_zone(d4, int(a[1]), int(a[zi])))
			_say("TRIB %s -> %s log=%s brg=%s" % [line, str(oks), str(CustomDuelOps.state(d4)["trib_log"]), str(CustomDuelOps.brg_tribute_trigger(d4, int(a[1])))])
		"quit": get_tree().quit(5 if _mode_bad else 0)
		_: _say("unknown " + line)

func _process(_d: float) -> void:
	_frames += 1
	if _frames % 5 != 0 or not FileAccess.file_exists(CMD): return
	var lines := FileAccess.get_file_as_string(CMD).split("\n", false)
	while _seen < lines.size():
		var l := lines[_seen]
		_seen += 1
		await _exec(l)
