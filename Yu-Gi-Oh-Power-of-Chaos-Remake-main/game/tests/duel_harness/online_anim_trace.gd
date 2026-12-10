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
var _shots := 0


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
	var filler: String = _arg("filler", "531")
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


func _drive(f: int) -> void:
	if not _act_on:
		return
	var d: Variant = scene.get("_duel")
	if d == null or not is_instance_valid(d):
		return
	var mp: Variant = Game._mobile_pointer
	var tb: int = d.m.u8(0xa133f2)
	var ph: int = (d.m.u16(0xa133f2) >> 1) & 7
	var wp: bool = bool(scene.call("_waiting_for_player"))
	var busy: bool = bool(scene.get("_visual").busy())
	var field_n := _field_count(d)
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
						if b.visible and pick == Vector2.ZERO and str(b.text).findn("Summon") >= 0:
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
	# Tap DURING the summon animation, two frames after the engine applied it: does the game take it?
	if _tap_during and _f_land > 0 and f >= _f_land + 2 and _dur == 0:
		_dur = f
		var d2: Variant = scene.get("_duel")
		for c in scene.get("_hit_cards"):
			if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
				_dur_pt = (c["rect"] as Rect2).get_center()
				break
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
	var line := "f=%d active=%s/%d/%d pending=%d%s overlays=%d moving=%d%s piles=%d battle=%d busy=%s motion=%s run=%s" % [
		_n, String(active.get("mode", active.get("kind", "-"))), int(active.get("frame", -1)), int(active.get("frames", -1)),
		pending.size(), ("" if pend_modes.is_empty() else str(pend_modes)), overlays.size(),
		moving.size(), ("" if moving.is_empty() else str(moving)), _pile_busy(visual),
		int((visual.get("_battle") as Dictionary).get("state", 0)),
		str(visual.call("busy")), str(scene.call("_card_motion_busy")), str(duel.call("is_running"))] + " op=%03x step=%d phin=%d phfade=%d wp=%s ph=%d hand=%d field=%d" % [int(duel.call("cmd_op")) & 0xfff, int(duel.call("step")), int(scene.get("_ph_intro")), int(scene.get("_ph_fade")), str(bool(scene.call("_waiting_for_player"))), (duel.m.u16(0xa133f2) >> 1) & 7, _hand_count(duel), _field_count(duel)]
	_trace.append(line)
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
