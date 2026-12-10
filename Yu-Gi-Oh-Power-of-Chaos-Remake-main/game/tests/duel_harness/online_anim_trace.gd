extends Node
## Online animation trace: two processes over a real relay, the REAL duel scene on each side, one
## trace line per frame from this side. Same start as timer_pair (proven), same per-frame columns as
## anim_trace_probe. Dev tool only (tests/ is excluded from both export presets).
##   xvfb-run -a godot --path game res://tests/duel_harness/online_anim_trace.tscn -- --role=host|guest \
##       --data=/tmp/data --relay=ws://127.0.0.1:8111 --codefile=/tmp/room.txt --frames=600 --out=/tmp/onanim

var role := ""
var game := "yugi"
var frames := 600
var out := "/tmp/onanim"
var scene: Node
var _n := 0
var _trace: Array[String] = []
var _f: FileAccess
var _freed_at := -1
var _prev_phase := false
# driver (same sequence as net_client._atkplay: tap a hand card, pick Summon, then measure)
var _st := 0
var _pt := Vector2.ZERO
var _menu_f := -1
var _last := -100
var _f_act := -1
var _f_pick := -1
var _f_land := -1
var _f_free := -1
var _act_on := true
var _tap_during := false
var _dur := 0
var _dur_pt := Vector2.ZERO
var _seen_run := false
var _ce := 0
var _ce_tapped := false
var _ce_other := 0
var _ce_tap_ms := 0
var _ce_was_busy := false
var _ce_pt := Vector2.ZERO
var _shots := 0
var _pickshots := 0
var _fdshots := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _log(s: String) -> void:
	print("[%s %6d ms] %s" % [role, Time.get_ticks_msec(), s])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	role = _arg("role", "guest")
	game = _arg("game", "yugi")
	frames = int(_arg("frames", str(frames)))
	_act_on = _arg("act", "1") != "0"
	_tap_during = _arg("tapduring", "1") != "0"
	out = _arg("out", out)
	var relay: String = _arg("relay", "ws://127.0.0.1:8111")
	var codefile: String = _arg("codefile", "/tmp/onanim-room.txt")
	var data: String = _arg("data", "")
	DirAccess.make_dir_recursive_absolute(out)
	Assets.lang = "e"
	await get_tree().process_frame
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", game, "competitive")
		_log("host_online err=%d" % err)
		var t0: int = Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		if f != null:
			f.store_string(Lan.room_code)
			f.close()
		_log("room code %s" % Lan.room_code)
	else:
		var t0: int = Time.get_ticks_msec()
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().create_timer(0.2).timeout
		var code: String = FileAccess.get_file_as_string(codefile).strip_edges()
		var err: int = Lan.join_online(relay, code, "Guest", game, "competitive")
		_log("join_online %s err=%d" % [code, err])
	var t1: int = Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and not Lan.terminated and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	_log("lan state=%d is_host=%s err=%s" % [Lan.state, str(Lan.is_host), Lan.status_error])
	if Lan.state != Lan.State.CONNECTED:
		get_tree().quit(3)
		return
	Paths.data_dir = data
	Game.current_game = game
	Game.duel_mode = 3
	var main := PackedInt32Array()
	var filler: String = _arg("filler", "1010")
	var fl: PackedStringArray = filler.split(",")
	for i in 40:
		main.append(int(fl[i % fl.size()]))
	var deck := {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	Game.lan_local_deck = deck.duplicate(true)
	Game.lan_rival_deck = deck.duplicate(true)
	Game.lan_seed = 1234
	if not is_instance_valid(Game._mobile_pointer):
		Game._mobile_pointer = preload("res://core/mobile_pointer.gd").new()
		get_tree().root.add_child(Game._mobile_pointer)
		await get_tree().process_frame
	scene = load("res://scenes/duel/normal_duel.gd").new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	Game._screen = scene
	_log("scene started")
	_f = FileAccess.open("%s/%s.log" % [out, role], FileAccess.WRITE)
	while _n < frames:
		await get_tree().process_frame
		if not is_instance_valid(scene):
			_freed_at = _n
			_log("scene freed at f=%d" % _n)
			break
		await _tick()
	_write()
	get_tree().quit(0)


func _moving_objects(visual: Node) -> Array[String]:
	var out2: Array[String] = []
	var table: Variant = visual.get("table")
	if table == null:
		return out2
	for p in 2:
		for pair: Array in [["fi", table.get("field")], ["ha", table.get("hand")]]:
			var row: Array = (pair[1] as Array)[p]
			for i in row.size():
				var card: Dictionary = row[i]
				if card.get("moving", false) or card.has("counter_animation"):
					out2.append("%s%d/%d/%d" % [pair[0], p, i, int(card.get("card", -1))])
	return out2


func _pile_busy(visual: Node) -> int:
	var table: Variant = visual.get("table")
	if table == null:
		return 0
	var n := 0
	var piles: Array = table.get("piles")
	for p in 2:
		var row: Dictionary = piles[p]
		for loc in row.keys():
			var pile: Dictionary = row[loc]
			if pile.has("counter") and int(pile["counter"]) > 0:
				n += 1
	return n


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	if Game._mobile_pointer != null:
		Game._mobile_pointer._input(ev)
	else:
		Input.parse_input_event(ev)


func _hand_count(d) -> int:
	return int(CustomDuelOps.pile_count(d, 0, 11))


func _field_count(d) -> int:
	var n := 0
	for z in 5:
		if int(CustomDuelOps.zone_id(d, 0, z)) != 0:
			n += 1
	return n


func _find_text_rect(n: Node, want: String) -> Vector2:
	if n is Control and n.is_visible_in_tree():
		var t: Variant = n.get("text")
		if t != null and str(t).findn(want) >= 0 and (n as Control).size.x > 4.0:
			return (n as Control).get_global_rect().get_center()
	for c in n.get_children():
		var r := _find_text_rect(c, want)
		if r != Vector2.ZERO:
			return r
	return Vector2.ZERO


func _answer_dialog(f: int) -> void:
	var d: Variant = scene.get("_duel")
	if d == null or not is_instance_valid(d):
		return
	if d.dialog_open.is_empty():
		return
	var win: Variant = scene.get("_dialog_box")
	if win == null or not is_instance_valid(win):
		return
	var items: Array = win.get("_items")
	if items.is_empty():
		return
	var r: Rect2 = items[0]["rect"]
	var tf: Transform2D = Game._screen_host.duel_transform() if is_instance_valid(Game._screen_host) else Transform2D.IDENTITY
	var pt: Vector2 = tf * (r.get_center() + win.position)
	print("ONANIM %s DLG f=%d type=%s tap=%s items=%d" % [role, f, str(d.dialog_open.get("type")), str(pt), items.size()])
	_touch(pt, true)
	await get_tree().create_timer(0.05).timeout
	_touch(pt, false)


var _fd := 0
var _fd_pt := Vector2.ZERO
var _fd_card := Vector2.ZERO
## Activate-branch probe: tap a p0 field monster, pick Activate from the menu, and count the frames
## from the pick to the effect starting. This is the branch the pointer reaches at action == 4, the
## one the flip driver never exercises.
var _pm_pt := Vector2.ZERO
var _pm_prep_f := 0
var _pm_logged := false
var _pm_pick_f := 0
var _pm_pick_ms := 0
var _pm_done := false
var _pm_started := false
var _pm_retries := 0
## Phase-cell sweep, --phasesweep=1. RESULT 2026-12-10: no cell ends the turn. Cells 0..7, each held
## 16 frames with 0x200 pulsed for the last 12 (a phase press needs _ph_seen from a recent frame with
## the pointer still, normal_duel.gd:592-597), 24 presses in total, f=128..256 on the guest: lt stayed
## 1 in all 31 samples and cmd_op stayed 0x0c4 with hand=5 field=1 at the end. The engine never
## consumed a phase click on this path, so this is not "the wrong cell" - it is the wrong instrument.
## Ending the turn needs the online timer route (_online_step_auto_end gated on auto_ending,
## online_turn_timer.gd:187), which is unbuilt. Kept here as the measurement that justifies it.
## Phase-cell sweep: _probe_phase only overrides which phase cell the engine believes is hovered
## (normal_duel.gd:873), and a press is accepted only when _ph_seen was set on a recent frame with
## the pointer still (normal_duel.gd:592-597). So: hold the cell a few frames, then pulse 0x200.
var _sw_cell := 0
var _sw_f := 0
var _sw_done := false
var _fd_rel := -1
var _fd_flip_start := 0
var _fd_flip_end := 0
var _fd_tap_ms := 0
var _fd_act_f := 0
var _fd_dismissed := false
var _fd_dismiss_f := 0

func _menu_button(match_texts: Array) -> Dictionary:
	var mp: Variant = Game._mobile_pointer
	var ch: Variant = mp.get("_choices") if mp != null else null
	if ch == null: return {}
	for b in ch:
		if not is_instance_valid(b) or not b.visible: continue
		var t := String(b.text).to_lower()
		for m in match_texts:
			if t.findn(String(m)) >= 0:
				return {"pt": b.get_global_rect().get_center(), "text": String(b.text)}
	return {}

## Flip driver: set a monster, wait for the next local turn, tap the face-down card, pick Flip.
## Measures the "flip" flight from the trace the same way the draw was measured.
func _flip_drive(f: int) -> void:
	if _fd_rel > 0 and f == _fd_rel:
		_touch(_fd_pt, false)
		_fd_rel = -1
	var wp := bool(scene.call("_waiting_for_player"))
	var busy := bool(scene.get("_visual").call("busy"))
	var act: Variant = scene.get("_visual").get("active")
	if act != null and String((act as Dictionary).get("mode", "")) == "flip":
		if _fd_flip_start == 0:
			_fd_flip_start = f
			_fd_tap_ms = Time.get_ticks_msec()
			print("ONANIM %s FLIP-START f=%d t=%d" % [role, f, _fd_tap_ms])
	elif _fd_flip_start > 0 and _fd_flip_end == 0:
		_fd_flip_end = f
		print("ONANIM %s FLIP-END f=%d t=%d dur_ms=%d frames=%d" % [role, f, Time.get_ticks_msec(), Time.get_ticks_msec() - _fd_tap_ms, f - _fd_flip_start])
	match _fd:
		0:
			var ph0: int = (int((scene.get("_duel") as Variant).m.u16(0xa133f2)) >> 1) & 7
			if wp and not busy and ph0 == 2 and f > 60:
				var hand := []
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
						hand.append((c["rect"] as Rect2).get_center())
				if not hand.is_empty():
					var mpf: Variant = Game._mobile_pointer
					_fd_pt = hand[0]
					_fd_card = hand[0]
					if mpf == null or bool(mpf.call("_has_right_action", _fd_pt)):
						print("ONANIM %s FD-TAP-HAND f=%d tap=%s" % [role, f, str(_fd_pt)])
						_touch(_fd_pt, true)
						_fd_rel = f + 3
						_fd_act_f = f
						_fd = 1
		1:
			if f < _fd_act_f + 5:
				return
			var mp1: Variant = Game._mobile_pointer
			var ch1: Variant = mp1.get("_choices") if mp1 != null else null
			if ch1 != null and f % 4 == 0:
				var t1 := []
				for bb in ch1:
					if is_instance_valid(bb):
						t1.append("%s(vis=%s,dis=%s,rect=%s)" % [String(bb.text), str(bb.visible), str(bb.disabled), str(bb.get_global_rect())])
				print("ONANIM %s FD-MENU1 f=%d %s" % [role, f, str(t1)])
			var b := _menu_button(["set", "colocar"])
			# --sumdrv=1 summons instead, so a face-up monster is on the field and the Activate action
			# is offered for one that has an ignition effect.
			if int(_arg("sumdrv", "0")) == 1:
				b = _menu_button(["summon", "invocar"])
			if b.is_empty():
				var b2 := _menu_button(["summon", "invocar"])
				if not b2.is_empty() and f % 8 == 0:
					print("ONANIM %s FD-NO-SET f=%d only=%s" % [role, f, String(b2["text"])])
			else:
				_fd_pt = b["pt"]
				print("ONANIM %s FD-PICK-SET f=%d btn=%s tap=%s" % [role, f, String(b["text"]), str(_fd_pt)])
				_touch(_fd_pt, true)
				var vis1: Variant = scene.get("_visual")
				if vis1 != null and _fd_card != Vector2.ZERO:
					vis1.call("pick_mark", _fd_card)
					print("ONANIM %s PM-ARM-SET f=%d card=%s" % [role, f, str(_fd_card)])
				_fd_rel = f + 3
				_fd = 2
		2:
			if f % 12 == 0:
				var dd: Variant = scene.get("_duel")
				var dump := []
				for pp in 2:
					for zz in 11:
						dump.append("%d:%d/%d" % [pp * 100 + zz, int(CustomDuelOps.zone_idx(dd, pp, zz)), int(CustomDuelOps.zone_id(dd, pp, zz))])
				print("ONANIM %s FD-ZONES f=%d hand0=%d grave0=%d %s" % [role, f, _hand_count(dd), int(CustomDuelOps.pile_count(dd, 0, 12)), str(dump)])
			if wp and not busy and _field_count(scene.get("_duel")) >= 1:
				if not _fd_dismissed:
					print("ONANIM %s FD-DISMISS f=%d tap=(10,10)" % [role, f])
					_touch(Vector2(10.0, 10.0), true)
					_fd_rel = f + 2
					_fd_dismissed = true
					_fd_dismiss_f = f
					return
			if wp and not busy and _fd_dismissed and f > _fd_dismiss_f + 4 and _field_count(scene.get("_duel")) >= 1:
				var fld := []
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) in [0, 1, 2, 3, 4]:
						fld.append((c["rect"] as Rect2).get_center())
				if not fld.is_empty():
					_fd_pt = fld[0]
					print("ONANIM %s FD-PREP-FIELD f=%d pt=%s" % [role, f, str(_fd_pt)])
					var mpp: Variant = Game._mobile_pointer
					mpp.call("_move_mouse", _fd_pt)
					mpp.call("_prepare_card", _fd_pt)
					var vis0: Variant = scene.get("_visual")
					if vis0 != null:
						vis0.call("pick_mark", _fd_pt)
						print("ONANIM %s PM-ARM f=%d pt=%s" % [role, f, str(_fd_pt)])
					_fd = 3
		3:
			if f < _fd_act_f + 5:
				return
			if int(_arg("phasesweep", "0")) == 1 and not _sw_done:
				_sw_done = true
				_sw_f = f
				_fd = 6
				print("ONANIM %s PM-SWEEP start f=%d" % [role, f])
				return
			if not _pm_done and not _pm_started:
				_pm_started = true
				_fd = 7
				print("ONANIM %s PM-START f=%d" % [role, f])
				return
			var mp3: Variant = Game._mobile_pointer
			var ch3: Variant = mp3.get("_choices") if mp3 != null else null
			if ch3 != null and f % 4 == 0:
				var txt := []
				for b in ch3:
					if is_instance_valid(b) and b.visible:
						txt.append("%s(dis=%s,rect=%s)" % [String(b.text), str(b.disabled), str(b.get_global_rect())])
				if not txt.is_empty():
					print("ONANIM %s FD-MENU3 f=%d %s" % [role, f, str(txt)])
			if f % 24 == 0:
				var d3: Variant = scene.get("_duel")
				var lt3: int = 1 if ((d3.m.u16(0xa133f2) & 1) == 0) else 0
				print("ONANIM %s FD-TURN f=%d lt=%d wp=%s op=%03x" % [role, f, lt3, str(wp), int(d3.call("cmd_op")) & 0xfff])
				if lt3 == 1:
					scene.set("_probe_phase", 5)
					scene.set("_press_bits", 0x200)
					scene.set("_press_last_msec", Time.get_ticks_msec())
					print("ONANIM %s FD-END-PHASE f=%d probe_phase=5 press=0x200" % [role, f])
				else:
					scene.set("_probe_phase", -1)
			if f == 160:
				var mp8: Variant = Game._mobile_pointer
				var scr: Variant = Game._screen
				var hs := []
				for c9 in scene.get("_hit_cards"):
					if int(c9.get("loc", -1)) == 11 and int(c9.get("p", -1)) == 0:
						hs.append(c9)
				var pts := {"corner": Vector2(0, 0), "centre": Vector2(400, 300)}
				if hs.size() >= 2:
					var r0: Rect2 = hs[0]["rect"]
					var r1: Rect2 = hs[1]["rect"]
					var bx: float = (r0.end.x + r1.position.x) / 2.0
					pts["b-2"] = Vector2(bx - 2.0, r0.get_center().y)
					pts["b+2"] = Vector2(bx + 2.0, r0.get_center().y)
					print("ONANIM %s XF-RECTS f=%d r0=%s r1=%s boundary_x=%s ids=%s" % [role, f, str(r0), str(r1), str(bx), str([int(hs[0].get("id", -1)), int(hs[1].get("id", -1))])])
				for fac9 in [1.0, 1.6, 2.0]:
					get_tree().root.content_scale_factor = fac9
					var T2: Transform2D = scr.get_global_transform_with_canvas()
					print("ONANIM %s XF-INFO f=%d fac=%s T=%s" % [role, f, str(fac9), str(T2)])
					for k9 in pts:
						var C: Vector2 = pts[k9]
						var S: Vector2 = T2 * C
						var back: Vector2 = mp8.call("_scene_point", S)
						var hit: Dictionary = scene.call("_hit_card", back)
						print("ONANIM %s XF-SWEEP fac=%s k=%s C=%s S=%s back=%s err=%.4f hit=loc%s i%s id%s" % [role, str(fac9), k9, str(C), str(S), str(back), back.distance_to(C), str(int(hit.get("loc", -1))), str(int(hit.get("i", -1))), str(int(hit.get("id", -1)))])
				get_tree().root.content_scale_factor = 1.0
			if f in [170, 200, 230]:
				var mp9: Variant = Game._mobile_pointer
				var hs9 := []
				for c9 in scene.get("_hit_cards"):
					if int(c9.get("loc", -1)) == 11 and int(c9.get("p", -1)) == 0:
						hs9.append(c9)
				if hs9.size() >= 2:
					var r0: Rect2 = hs9[0]["rect"]
					var ry: float = r0.get_center().y
					var A: Vector2
					var B: Vector2
					if f == 170:
						A = Vector2(r0.end.x - 2.0, ry); B = A + Vector2(6.0, 0.0)
					elif f == 200:
						A = Vector2(r0.end.x - 4.0, ry); B = A + Vector2(20.0, 0.0)
					else:
						A = Vector2(r0.position.x + 2.0, ry); B = A + Vector2(20.0, 0.0)
					scene.set_meta("xa", A); scene.set_meta("xb", B)
					var hA: Dictionary = scene.call("_hit_card", A)
					var hB: Dictionary = scene.call("_hit_card", B)
					print("ONANIM %s PRESS f=%d A=%s B=%s d=%.1f hitA=loc%s i%s hitB=loc%s i%s" % [role, f, str(A), str(B), A.distance_to(B), str(int(hA.get("loc", -1))), str(int(hA.get("i", -1))), str(int(hB.get("loc", -1))), str(int(hB.get("i", -1)))])
					_touch(A, true)
			if f in [172, 202, 232]:
				Game._mobile_pointer.call("_move_mouse", scene.get_meta("xb"))
			if f in [174, 204, 234]:
				_touch(scene.get_meta("xb"), false)
			if f in [179, 209, 239]:
				var mpA: Variant = Game._mobile_pointer
				var dA: Variant = scene.get("_duel")
				var chA := []
				for b9 in mpA.get("_choices"):
					if is_instance_valid(b9):
						chA.append(String(b9.text))
				print("ONANIM %s REL f=%d sel=%s touch=%s hv=loc%s i%s mask=%04x menu=%s choices=%s" % [role, f, str(mpA.get("_selected_card")), str(mpA.get("_touch_card")), str(int(dA.m.u32(0xa161a8))), str(int(dA.m.u32(0xa161ac))), int(dA.m.u16(0xa1340a)), str(bool(mpA.get("_menu").visible)), str(chA)])
			if f in [150, 210]:
				var tp: Variant = scene.get("_online_timer_panel")
				var ver: Variant = scene.get_node_or_null("BuildVersionLabel")
				var rows := []
				for nm in ["_online_timer_panel", "BuildVersionLabel", "_rtt_label"]:
					var nd: Variant = scene.get(nm) if nm.begins_with("_") else scene.get_node_or_null(nm)
					if nd != null and is_instance_valid(nd) and nd is Control:
						rows.append("%s=%s" % [nm, str((nd as Control).get_global_rect())])
				for ch in scene.find_children("*", "Control", true, false):
					var cn := String(ch.name)
					if cn.to_lower().contains("lp") or cn.to_lower().contains("life") or cn.to_lower().contains("digit"):
						rows.append("%s=%s" % [cn, str((ch as Control).get_global_rect())])
				print("ONANIM %s HUD f=%d %s" % [role, f, str(rows)])
				await RenderingServer.frame_post_draw
				var hq: String = "%s/%s_hud_f%d.png" % [out, role, f]
				get_viewport().get_texture().get_image().save_png(hq)
				print("ONANIM %s HUD-SHOT %s" % [role, hq])
			if f % 24 == 12:
				var hand3 := []
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
						hand3.append((c["rect"] as Rect2).get_center())
				if not hand3.is_empty():
					_fd_pt = hand3[0]
					var dd7: Variant = scene.get("_duel")
					var mp7: Variant = Game._mobile_pointer
					var harr := []
					for n8 in 6:
						harr.append(int(dd7.m.u16(0xa11fb8 + n8 * 4)) & 0xfff)
					print("ONANIM %s FD-HAND-TAP f=%d hcnt=%d harr=%s nrect=%d pt=%s mask=%04x cursor=%d has_right=%s hover_p=%d hover_loc=%d hover_i=%d f545e00_p=%d hc=%s s80=%d qc=%d run=%s" % [role, f, int(dd7.m.u8(0xa11946)), str(harr), hand3.size(), str(_fd_pt), int(dd7.m.u16(0xa1340a)), int(dd7.cursor_action), str(bool(mp7.call("_has_right_action", _fd_pt))), int(dd7.m.u32(0xa161a4)), int(dd7.m.u32(0xa161a8)), int(dd7.m.u32(0xa161ac)), int(dd7.f5450e0(int(dd7.m.u32(0xa161a4)))), str(mp7.get("_hover_card")), int(dd7.m.u8(0xa16180)), int(dd7.m.u16(DuelMem.QUEUE_COUNT)), str(bool(dd7.call("is_running")))])
					var xf8: Variant = null
					if is_instance_valid(Game._screen_host) and Game._screen_host.has_method("duel_transform"):
						xf8 = Game._screen_host.call("duel_transform")
					print("ONANIM %s FD-XFORM f=%d rect=%s scene_of_rect=%s xf=%s win=%s" % [role, f, str(hand3[0]), str(mp7.call("_scene_point", hand3[0])), str(xf8), str(get_viewport().get_visible_rect().size)])
					var cont8 := []
					for c8 in scene.get("_hit_cards"):
						if (c8["rect"] as Rect2).has_point(hand3[0]):
							cont8.append("loc=%d i=%d rect=%s" % [int(c8.get("loc", -1)), int(c8.get("i", -1)), str(c8["rect"])])
					print("ONANIM %s FD-HIT f=%d hit=%s cont=%s" % [role, f, str(scene.call("_hit_card", hand3[0])), str(cont8)])
					_touch(_fd_pt, true)
					_fd_rel = f + 3
			if f % 24 == 0:
				var fld3 := []
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) in [0, 1, 2, 3, 4]:
						fld3.append((c["rect"] as Rect2).get_center())
				if not fld3.is_empty():
					var mp4: Variant = Game._mobile_pointer
					mp4.call("_move_mouse", fld3[0])
					mp4.call("_prepare_card", fld3[0])
					print("ONANIM %s FD-RETRY-PREP f=%d pt=%s" % [role, f, str(fld3[0])])
			var b3 := _menu_button(["flip", "voltear", "position", "posición", "posicion"])
			if not b3.is_empty():
				_fd_pt = b3["pt"]
				print("ONANIM %s FD-PICK-FLIP f=%d btn=%s" % [role, f, String(b3["text"])])
				_touch(_fd_pt, true)
				_fd_rel = f + 3
				_fd = 4


		6:
			var rel6 := f - _sw_f
			if rel6 > 0 and rel6 % 16 == 0:
				_sw_cell += 1
			if _sw_cell > 7:
				scene.set("_probe_phase", -1)
				scene.set("_press_bits", 0)
				var d6e: Variant = scene.get("_duel")
				print("ONANIM %s PM-SWEEP end f=%d lt=%d hand=%d field=%d" % [role, f, (1 if ((d6e.m.u16(0xa133f2) & 1) == 0) else 0), _hand_count(d6e), _field_count(d6e)])
				_fd = 3
				return
			scene.set("_probe_phase", _sw_cell)
			var sub6 := rel6 % 16
			scene.set("_press_bits", 0x200 if sub6 >= 4 else 0)
			if rel6 % 4 == 0:
				var d6: Variant = scene.get("_duel")
				print("ONANIM %s PM-SWEEP cell=%d f=%d sub=%d press=%d lt=%d wp=%s op=%03x" % [role, _sw_cell, f, sub6, (0x200 if sub6 >= 4 else 0), (1 if ((d6.m.u16(0xa133f2) & 1) == 0) else 0), str(bool(scene.call("_waiting_for_player"))), int(d6.call("cmd_op")) & 0xfff])
		7:
			# Activate branch: tap a p0 field monster and read the menu the pointer builds for it.
			if _pm_pt == Vector2.ZERO:
				var cards7 := []
				for c7 in scene.get("_hit_cards"):
					if int(c7.get("p", -1)) == 0 and int(c7.get("loc", -1)) in [0, 1, 2, 3, 4]:
						cards7.append(c7)
				if cards7.is_empty():
					print("ONANIM %s PM-NOFIELD f=%d" % [role, f])
					_pm_done = true
					_fd = 3
					return
				_pm_pt = (cards7[0]["rect"] as Rect2).get_center()
				var mp7: Variant = Game._mobile_pointer
				if mp7 != null:
					# cancel() first: _prepare_card latches _card_prepared, and a previous field tap in
					# this run leaves it set, so without the cancel it returns without extracting actions
					mp7.call("cancel")
					mp7.call("_move_mouse", _pm_pt)
				# Press rather than _prepare_card: the driver's flip path gets its menu this way, and a
				# direct _prepare_card call comes back with an empty _actions on the same card.
				_touch(_pm_pt, true)
				_fd_rel = f + 3
				_pm_prep_f = f
				print("ONANIM %s PM-PREP f=%d pt=%s" % [role, f, str(_pm_pt)])
				return
			if f < _pm_prep_f + 4:
				return
			var mpA2: Variant = Game._mobile_pointer
			var acts7: Array = []
			var chs7: Array = []
			if mpA2 != null:
				if mpA2.get("_actions") != null:
					acts7 = mpA2.get("_actions")
				if mpA2.get("_choices") != null:
					chs7 = mpA2.get("_choices")
			# Poll: the pointer only extracts actions while the player can act and the visual is idle,
			# and _prepare_card needs a few idle frames of its own.
			if acts7.is_empty() and f < _pm_prep_f + 60:
				if f % 8 == 0 and mpA2 != null:
					# do NOT re-call _prepare_card here: each call restarts its own await loop and the
					# extraction never completes, which leaves _actions empty and the menu unopened
					var dd: Variant = scene.get("_duel")
					var locs7 := []
					for c7b in scene.get("_hit_cards"):
						if int(c7b.get("p", -1)) == 0:
							locs7.append(int(c7b.get("loc", -1)))
					print("ONANIM %s PM-GATE f=%d wp=%s busy=%s normal=%s tsel=%s rsel=%s hra=%s hit=%s" % [role, f, str(bool(scene.call("_waiting_for_player"))), str(bool(scene.get("_visual").call("busy"))), str(bool(PlatformInput._normal_duel_active())), str(bool(mpA2.call("_target_selection", scene))), str(bool(mpA2.call("_response_selection", scene))), str(bool(mpA2.call("_has_right_action", _pm_pt))), str(scene.call("_hit_card", _pm_pt))])
				return
			if _pm_logged:
				return
			_pm_logged = true
			var txt7 := []
			for b7 in chs7:
				if is_instance_valid(b7) and b7.visible:
					txt7.append("%s%s" % [String(b7.text), str(b7.get_global_rect())])
			print("ONANIM %s PM-ACTIONS f=%d actions=%s buttons=%s" % [role, f, str(acts7), str(txt7)])
			for b8 in chs7:
				if not is_instance_valid(b8) or not b8.visible:
					continue
				if String(b8.text).to_lower() in ["activate", "activar", "تفعيل"]:
					_pm_pick_f = f
					_pm_pick_ms = Time.get_ticks_msec()
					_touch((b8.get_global_rect() as Rect2).get_center(), true)
					_fd_rel = f + 3
					_fd = 8
					print("ONANIM %s PM-PICK f=%d t=%d btn=%s" % [role, f, _pm_pick_ms, String(b8.text)])
					return
			print("ONANIM %s PM-NOACTIVATE f=%d actions=%s retry=%d" % [role, f, str(acts7), _pm_retries])
			_pm_retries += 1
			_pm_pt = Vector2.ZERO
			_pm_logged = false
			_pm_started = false
			if _pm_retries >= 12:
				_pm_done = true
			_fd = 3
		8:
			var vis8: Variant = scene.get("_visual")
			var act8: Variant = vis8.get("active") if vis8 != null else null
			var mode8 := String((act8 as Dictionary).get("mode", "")) if act8 != null else ""
			print("ONANIM %s PM-TICK f=%d t=%d mode=%s busy=%s" % [role, f, Time.get_ticks_msec(), mode8, str(bool(vis8.call("busy")) if vis8 != null else false)])
			if mode8 in ["card_effect", "multi", "card_effect_special"]:
				print("ONANIM %s PM-EFFECT f=%d t=%d frames=%d ms=%d" % [role, f, Time.get_ticks_msec(), f - _pm_pick_f, Time.get_ticks_msec() - _pm_pick_ms])
				_pm_done = true
				_fd = 9


func _drive(f: int) -> void:
	if int(_arg("xf", "0")) == 1:
		_xf_drive(f)
		return
	if int(_arg("flipdrv", "0")) == 1:
		_flip_drive(f)
		return
	if not _act_on:
		return
	var d: Variant = scene.get("_duel")
	if d == null or not is_instance_valid(d):
		return
	var mp: Variant = Game._mobile_pointer
	var tb: int = d.m.u8(0xa133f2)
	var ph: int = (d.m.u16(0xa133f2) >> 1) & 7
	var wp: bool = bool(scene.call("_waiting_for_player"))
	if f % 2 == 0:
		_answer_dialog(f)
	var busy: bool = bool(scene.get("_visual").busy())
	var field_n := _field_count(d)
	var run_now: bool = bool(d.call("is_running"))
	if run_now:
		_seen_run = true
	if _f_pick > 0 and _f_land < 0 and _seen_run and not run_now:
		_f_land = f
		print("ONANIM %s APPLIED f=%d after_pick=%d hand=%d field=%d" % [role, f, f - _f_pick, _hand_count(d), field_n])
	if _f_land < 0 and field_n > 0:
		_f_land = f
		print("ONANIM %s LAND f=%d field=%d hand=%d" % [role, f, field_n, _hand_count(d)])
	if _f_pick > 0 and _f_free < 0 and not busy and not bool(scene.call("_card_motion_busy")) and not bool(d.call("is_running")) and not wp:
		_f_free = f
		print("ONANIM %s FREE f=%d after_pick=%d after_act=%d" % [role, f, f - _f_pick, f - _f_act])
	if f % 40 == 0:
		print("ONANIM %s WAIT f=%d st=%d wp=%s ph=%d tb=%02x hand=%d field=%d busy=%s" % [role, f, _st, str(wp), ph, tb, _hand_count(d), field_n, str(busy)])
	if _st == 0:
		if f > 60 and wp and ph == 2 and not busy and f >= _last + 10:
			_last = f
			for c in scene.get("_hit_cards"):
				if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11 and (int(c.get("id", 0)) == 531 or int(c.get("id", 0)) != 2521):
					var cp: Vector2 = (c["rect"] as Rect2).get_center()
					if mp == null or bool(mp._has_right_action(cp)):
						_pt = cp
						print("ONANIM %s ACT f=%d card=%s tap=%s hand=%d" % [role, f, str(c.get("id")), str(cp), _hand_count(d)])
						_touch(_pt, true)
						_f_act = f
						_st = 1
						break
	elif _st == 1:
		if f == _f_act + 3:
			_touch(_pt, false)
		elif f > _f_act + 3:
			var mv := false
			if mp != null:
				var mn: Variant = mp.get("_menu")
				if mn != null and is_instance_valid(mn):
					mv = bool(mn.visible)
			var pick := Vector2.ZERO
			var texts := []
			var ch: Variant = mp.get("_choices") if mp != null else null
			if ch != null:
				for b in ch:
					if is_instance_valid(b):
						texts.append("%s:%s:%s" % [str(b.text), str(b.visible), str(b.get_global_rect())])
						if b.visible and pick == Vector2.ZERO and (str(b.text).findn("Activate") >= 0 or str(b.text).findn("Summon") >= 0):
							pick = b.get_global_rect().get_center()
			if f % 4 == 0:
				print("ONANIM %s MENU f=%d vis=%s n=%d %s" % [role, f, str(mv), texts.size(), str(texts)])
			if pick != Vector2.ZERO and mv:
				print("ONANIM %s PICK f=%d tap=%s after_act=%d" % [role, f, str(pick), f - _f_act])
				_touch(pick, true)
				_f_pick = f
				_menu_f = f
				_pt = pick
				_st = 2
			elif f >= _f_act + 60:
				print("ONANIM %s NO-MENU f=%d giving up" % [role, f])
				_st = 9
	elif _st == 2:
		if f == _menu_f + 3:
			_touch(_pt, false)
		elif f == _menu_f + 60:
			_st = 9
	# Tap during a card_effect animation, scheduled from the animation's own start.
	var amode := String((scene.get("_visual").get("active") as Dictionary).get("mode", "-"))
	if _ce == 0 and (amode == "card_effect" or amode == "summon"):
		_ce = f
		print("ONANIM %s CE-START f=%d" % [role, f])
	if _ce > 0 and not _ce_tapped and f >= _ce + int(_arg("tapoff", "2")):
		_ce_tapped = true
		for c in scene.get("_hit_cards"):
			if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
				_ce_pt = (c["rect"] as Rect2).get_center()
				break
		_ce_tap_ms = Time.get_ticks_msec()
		print("ONANIM %s CE-TAP f=%d +%d t=%d tap=%s active=%s busy=%s wp=%s" % [role, f, f - _ce, _ce_tap_ms, str(_ce_pt), amode, str(scene.get("_visual").call("busy")), str(bool(scene.call("_waiting_for_player")))])
		_touch(_ce_pt, true)
	elif _ce > 0 and f == _ce + 5:
		_touch(_ce_pt, false)
	elif _ce > 0 and int(_arg("discard", "0")) == 1 and f == _ce + 2:
		var other := Vector2(60.0, 300.0)
		print("ONANIM %s CE-OTHER f=%d +%d tap=%s pb_before=%s" % [role, f, f - _ce, str(other), str(Game._mobile_pointer.get("_press_buf_ms") != null)])
		_touch(other, true)
		_ce_other = f
	elif _ce > 0 and int(_arg("discard", "0")) == 1 and f == _ce_other + 1:
		_touch(Vector2(60.0, 300.0), false)
	elif _ce > 0 and f in [_ce + 8, _ce + 14, _ce + 22]:
		var mn2: Variant = Game._mobile_pointer.get("_menu")
		var v2 := false
		if mn2 != null and is_instance_valid(mn2):
			v2 = bool(mn2.visible)
		print("ONANIM %s CE-CHK f=%d +%d pb=%s disc=%d menu=%s active=%s busy=%s wp=%s hand=%d field=%d" % [role, f, f - _ce, str(Game._mobile_pointer.get("_press_buf_ms") != null and int(Game._mobile_pointer.get("_press_buf_ms")) > 0), 0, str(v2), String((scene.get("_visual").get("active") as Dictionary).get("mode", "-")), str(scene.get("_visual").call("busy")), str(bool(scene.call("_waiting_for_player"))), _hand_count(scene.get("_duel")), _field_count(scene.get("_duel"))])
	var ce_busy_now: bool = bool(scene.get("_visual").call("busy"))
	if _ce_tap_ms > 0 and _ce_was_busy and not ce_busy_now:
		print("ONANIM %s CE-REL f=%d t=%d since_tap_ms=%d" % [role, f, Time.get_ticks_msec(), Time.get_ticks_msec() - _ce_tap_ms])
	_ce_was_busy = ce_busy_now
	# Tap DURING the summon animation, two frames after the engine applied it: does the game take it?
	if _tap_during and _f_land > 0 and f >= _f_land + 2 and _dur == 0:
		_dur = f
		var d2: Variant = scene.get("_duel")
		var hand_rects := []
		for c in scene.get("_hit_cards"):
			if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
				hand_rects.append((c["rect"] as Rect2).get_center())
		var di: int = int(_arg("duridx", "0"))
		if di < hand_rects.size():
			_dur_pt = hand_rects[di]
		print("ONANIM %s DUR-HAND n=%d pick=%d" % [role, hand_rects.size(), di])
		print("ONANIM %s DUR-TAP f=%d (land=%d, +%d) tap=%s active=%s busy=%s wp=%s" % [role, f, _f_land, f - _f_land, str(_dur_pt), String((scene.get("_visual").get("active") as Dictionary).get("mode", "-")), str(scene.get("_visual").call("busy")), str(bool(scene.call("_waiting_for_player")))])
		_touch(_dur_pt, true)
	elif _dur > 0 and f == _dur + 3:
		_touch(_dur_pt, false)
	elif _dur > 0 and f in [_dur + 6, _dur + 10, _dur + 16, _dur + 24]:
		var mn: Variant = Game._mobile_pointer.get("_menu")
		var vis := false
		if mn != null and is_instance_valid(mn):
			vis = bool(mn.visible)
		print("ONANIM %s DUR-CHK f=%d +%d menu=%s active=%s busy=%s wp=%s hand=%d field=%d" % [role, f, f - _dur, str(vis), String((scene.get("_visual").get("active") as Dictionary).get("mode", "-")), str(scene.get("_visual").call("busy")), str(bool(scene.call("_waiting_for_player"))), _hand_count(scene.get("_duel")), _field_count(scene.get("_duel"))])


var _post := 0
var _post_pt := Vector2.ZERO

func _post_tick(f: int) -> void:
	if _post == 0:
		if int(_arg("posttap", "0")) == 1 and _dur > 0 and f > _dur + 12 \
				and bool(scene.call("_waiting_for_player")) and not bool(scene.get("_visual").call("busy")):
			_post = f
			var fresh := []
			for c in scene.get("_hit_cards"):
				if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
					fresh.append((c["rect"] as Rect2).get_center())
			if not fresh.is_empty():
				_post_pt = fresh[0]
			print("ONANIM %s POST-TAP f=%d tap=%s fresh_n=%d (stale_dur_pt=%s)" % [role, f, str(_post_pt), fresh.size(), str(_dur_pt)])
			_touch(_post_pt, true)
		return
	if f == _post + 3:
		_touch(_post_pt, false)
	elif f in [_post + 6, _post + 10]:
		var mn: Variant = Game._mobile_pointer.get("_menu")
		var vis := false
		if mn != null and is_instance_valid(mn):
			vis = bool(mn.visible)
		print("ONANIM %s POST-CHK f=%d +%d menu=%s wp=%s busy=%s" % [role, f, f - _post, str(vis), str(bool(scene.call("_waiting_for_player"))), str(scene.get("_visual").call("busy"))])


func _tick() -> void:
	_n += 1
	if not is_instance_valid(scene):
		return
	var visual: Variant = scene.get("_visual")
	var duel: Variant = scene.get("_duel")
	if visual == null or not is_instance_valid(visual) or duel == null or not is_instance_valid(duel):
		return
	var active: Dictionary = visual.get("active")
	var pending: Array = visual.get("pending")
	var overlays: Array = visual.get("overlays")
	var moving := _moving_objects(visual)
	var pend_modes := []
	for e in pending:
		pend_modes.append(String(e.get("mode", e.get("kind", "?"))))
	_drive(_n)
	var line := "f=%d t=%d active=%s/%d/%d pending=%d%s overlays=%d moving=%d%s piles=%d battle=%d busy=%s motion=%s run=%s" % [
		_n, Time.get_ticks_msec(), String(active.get("mode", active.get("kind", "-"))), int(active.get("frame", -1)), int(active.get("frames", -1)),
		pending.size(), ("" if pend_modes.is_empty() else str(pend_modes)), overlays.size(),
		moving.size(), ("" if moving.is_empty() else str(moving)), _pile_busy(visual),
		int((visual.get("_battle") as Dictionary).get("state", 0)),
		str(visual.call("busy")), str(scene.call("_card_motion_busy")), str(duel.call("is_running"))] + " op=%03x step=%d phin=%d phfade=%d wp=%s ph=%d qc=%d s80=%d lt=%d hand=%d field=%d pm=%s pmc=%s" % [int(duel.call("cmd_op")) & 0xfff, int(duel.call("step")), int(scene.get("_ph_intro")), int(scene.get("_ph_fade")), str(bool(scene.call("_waiting_for_player"))), (duel.m.u16(0xa133f2) >> 1) & 7, int(duel.m.u16(DuelMem.QUEUE_COUNT)), int(duel.m.u8(0xa16180)), 1 if ((duel.m.u16(0xa133f2) & 1) == 0) else 0, _hand_count(duel), _field_count(duel), ("Y" if bool(visual.get("_pick_mark_armed")) else "n"), str(visual.get("_pick_mark_center"))]
	_trace.append(line)
	_post_tick(_n)
	if _f != null:
		_f.store_line(line)
		_f.flush()
	var phase_live: bool = String(active.get("mode", active.get("kind", "-"))) == "phase_native"
	var overlap := (phase_live and (pending.size() > 0 or moving.size() > 0)) or (_prev_phase and moving.size() > 0)
	_prev_phase = phase_live
	if overlap and _shots < 6:
		_shots += 1
		await RenderingServer.frame_post_draw
		var q: String = "%s/%s_phaseoverlap_f%d.png" % [out, role, _n]
		get_viewport().get_texture().get_image().save_png(q)
		print("ONANIM PHASEOVERLAP shot %s :: %s" % [q, line])
	if int(_arg("flipdrv", "0")) == 1 and _fd >= 2 and _fdshots < 8 and (_n % 6) == 0:
		_fdshots += 1
		var mn: Variant = Game._mobile_pointer.get("_menu")
		var mvis := false
		var bvis := []
		if mn != null and is_instance_valid(mn):
			mvis = bool(mn.visible)
			for b in Game._mobile_pointer.get("_choices"):
				if is_instance_valid(b) and b.visible:
					bvis.append("%s%s" % [String(b.text), str(b.get_global_rect())])
		await RenderingServer.frame_post_draw
		var fq: String = "%s/%s_fdmenu_f%d.png" % [out, role, _n]
		get_viewport().get_texture().get_image().save_png(fq)
		print("ONANIM FD-MENU-SHOT %s f=%d fd_state=%d menu_visible=%s btns=%s" % [fq, _n, _fd, str(mvis), str(bvis)])
	if bool(visual.get("_pick_mark_armed")) and _pickshots < 40 and (_n % 2) == 0:
		_pickshots += 1
		await RenderingServer.frame_post_draw
		var pms: String = "%s/%s_pickmark_f%d.png" % [out, role, _n]
		get_viewport().get_texture().get_image().save_png(pms)
		print("ONANIM shot %s :: %s" % [pms, line])
	if moving.size() >= 2 and _shots < 6:
		_shots += 1
		await RenderingServer.frame_post_draw
		var p: String = "%s/%s_two_at_f%d.png" % [out, role, _n]
		get_viewport().get_texture().get_image().save_png(p)
		print("ONANIM shot %s :: %s" % [p, line])


func _write() -> void:
	if _f != null:
		_f.close()
		_f = null
	print("ONANIM %s frames=%d freed_at=%d written=%s/%s.log" % [role, _n, _freed_at, out, role])

var _xf_done := {}
func _xf_drive(f: int) -> void:
	if role != "guest":
		return
	var mp: Variant = Game._mobile_pointer
	var d: Variant = scene.get("_duel")
	if mp == null or d == null or not is_instance_valid(mp):
		return
	var hs := []
	for c in scene.get("_hit_cards"):
		if int(c.get("loc", -1)) == 11 and int(c.get("p", -1)) == 0:
			hs.append(c)
	if hs.size() < 2:
		return
	var r0: Rect2 = hs[0]["rect"]
	var ry: float = r0.get_center().y
	var press_frames := [120, 160, 200]
	var idx := press_frames.find(f)
	if idx >= 0:
		mp.call("cancel")
		var A: Vector2
		var B: Vector2
		var r1: Rect2 = hs[1]["rect"]
		var bx: float = r1.position.x
		if idx == 0:
			A = Vector2(bx - 6.0, ry); B = Vector2(bx + 4.0, ry)
		elif idx == 1:
			A = Vector2(bx - 10.0, ry); B = Vector2(bx + 10.0, ry)
		else:
			A = Vector2(r0.position.x + 20.0, ry); B = A + Vector2(20.0, 0.0)
		scene.set_meta("xfa", A); scene.set_meta("xfb", B)
		var hA: Dictionary = scene.call("_hit_card", A)
		var hB: Dictionary = scene.call("_hit_card", B)
		print("ONANIM XF%d PRESS f=%d A=%s B=%s d=%.1f r0=%s r1=%s hitA=loc%s i%s hitB=loc%s i%s cross=%s wp=%s mask=%04x sel=%s touch=%s prep=%s" % [idx + 1, f, str(A), str(B), A.distance_to(B), str(r0), str(r1), str(int(hA.get("loc", -1))), str(int(hA.get("i", -1))), str(int(hB.get("loc", -1))), str(int(hB.get("i", -1))), str(int(hA.get("i", -1)) != int(hB.get("i", -1))), str(bool(scene.call("_waiting_for_player"))), int(d.m.u16(0xa1340a)), str(mp.get("_selected_card")), str(mp.get("_touch_card")), str(mp.get("_card_prepared"))])
		_touch(A, true)
	elif f in [122, 162, 202]:
		mp.call("_move_mouse", scene.get_meta("xfb"))
	elif f in [124, 164, 204]:
		_touch(scene.get_meta("xfb"), false)
	elif f >= 130 and f <= 160 and int(d.call("cmd_op")) & 0xfff == 0xc4:
		print("ONANIM XF1 CMDC4 f=%d b=%04x hand_i=%d step=%d" % [f, int(d.call("cmd_b")), (int(d.call("cmd_b")) & 0xff) >> 4, int(d.call("step"))])
	elif f % 12 == 0 and f >= 96 and f <= 216:
		var hx := []
		for c in hs:
			hx.append(int((c["rect"] as Rect2).position.x))
		print("ONANIM XF1 GEOM f=%d hcnt=%d xs=%s" % [f, int(d.m.u8(0xa11946)), str(hx)])
	elif f == 134:
		var bs: Dictionary = _menu_button(["summon", "invocar"])
		if not bs.is_empty():
			print("ONANIM XF1 TAPSUMMON f=%d pt=%s text=%s" % [f, str(bs["pt"]), String(bs["text"])])
			scene.set_meta("xfs", bs["pt"])
			_touch(bs["pt"], true)
	elif f == 137:
		if scene.has_meta("xfs"):
			_touch(scene.get_meta("xfs"), false)
	elif f in [152, 172]:
		var harr2 := []
		for n in 6:
			harr2.append(int(d.m.u16(0xa11fb8 + n * 4)) & 0xfff)
		print("ONANIM XF1 AFTERSUM f=%d hcnt=%d harr=%s zone0=%s op=%03x hand_rects=%d" % [f, int(d.m.u8(0xa11946)), str(harr2), str(int(d.m.u16(0xa1195c)) & 0xfff), int(d.call("cmd_op")) & 0xfff, hs.size()])
	elif f in [128, 168, 208]:
		var ch := []
		for b in mp.get("_choices"):
			if is_instance_valid(b):
				ch.append(String(b.text))
		var acts: Array = mp.get("_actions")
		print("ONANIM XF%d REL f=%d sel=%s touch=%s engine_hover=loc%s i%s mask=%04x menu=%s actions=%s choices=%s prep=%s" % [idx + 1 if idx >= 0 else 0, f, str(mp.get("_selected_card")), str(mp.get("_touch_card")), str(int(d.m.u32(0xa161a8))), str(int(d.m.u32(0xa161ac))), int(d.m.u16(0xa1340a)), str(bool(mp.get("_menu").visible)), str(acts), str(ch), str(mp.get("_card_prepared"))])
