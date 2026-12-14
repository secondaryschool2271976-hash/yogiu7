extends Node
## ONLINE INSTRUMENT (tests/ is excluded from both export presets): two REAL clients on the relay, a real
## turn, the card played from the hand through the engine's own chain entry, and the other client
## answering every window it is asked. It prints, on both machines, every change of the chain counter
## with the state that would explain a stall: dialogs, list pickers, the online clock, presenting.
##
##   godot --headless --path game res://tests/duel_harness/zz_online_chain_rig.tscn -- \
##       --role=host|guest --data=DIR --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt \
##       [--game=yugi] [--frames=6000] [--links=18] [--card=1095] [--answer=0]

var scene: Node
var role := "host"
var game := "yugi"
var _diag := ""
var _links_seen := 0
var _last_chain := -1
var _adds := 0
var _answers := 0
var _last_mode := ""
var _last_slot := -1
var _w_state := -999
var _w_flags := -999
var _w_ask := -999
var _resp_presses := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


var _lf := ""


func _log(s: String) -> void:
	var line := "[%s %6d ms] %s" % [role, Time.get_ticks_msec(), s]
	print(line)
	if _lf != "":
		var f := FileAccess.open(_lf, FileAccess.READ_WRITE)
		if f == null:
			f = FileAccess.open(_lf, FileAccess.WRITE)
		if f != null:
			f.seek_end()
			f.store_line(line)
			f.flush()
			f.close()


func _ready() -> void:
	_run.call_deferred()


## Put the pointer on hand card `card` and press it, the way a player would: the scene's own hit test
## decides what is under the pointer, so this is the real play path and not a call into an effect.
func _press_hand(s: Node, me: int, card: int) -> Dictionary:
	for count in range(1, 9):
		for i in count:
			var pos: Vector2 = DuelGeometry.hand(me, i, count)
			var hit: Dictionary = s._hit_card(pos)
			if hit.is_empty():
				continue
			if int(hit.get("id", 0)) != card:
				continue
			s._pointer_pos = pos
			s._hover_card = hit
			s._press_bits = 0x200
			return hit
	return {}


func _run() -> void:
	role = _arg("role", "host")
	game = _arg("game", "yugi")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/online-chain-room.txt")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "6000"))
	var want_links := int(_arg("links", "18"))
	var card := int(_arg("card", "1095"))
	var answer := int(_arg("answer", "0"))
	var me := 0   # local hand is p=0 on both machines; the engine mirrors the peer into p=1
	var seconds := int(_arg("seconds", "45"))
	var base := ""
	_lf = _arg("logfile", "")
	var out: Array = []
	var rc: int = OS.execute("git", ["rev-parse", "--short", "HEAD"], out, true)
	if rc == 0 and not out.is_empty():
		base = str(out[0]).strip_edges()
	await get_tree().process_frame
	if data != "":
		Paths.data_dir = data
	print("RIG prewarm begin t=%d" % Time.get_ticks_msec())
	var _warm: GDScript = load("res://scenes/duel/normal_duel.gd")
	print("RIG prewarm end t=%d ok=%s" % [Time.get_ticks_msec(), str(_warm != null)])
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", game, "competitive")
		_log("host_online err=%d" % err)
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		_log("room code %s" % Lan.room_code)
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		f.store_string(Lan.room_code)
		f.close()
	else:
		var t0 := Time.get_ticks_msec()
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 90000:
			await get_tree().create_timer(0.2).timeout
		var code := FileAccess.get_file_as_string(codefile).strip_edges()
		var err: int = Lan.join_online(relay, code, "Guest", game, "competitive")
		_log("join_online %s err=%d" % [code, err])
	var t1 := Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and not Lan.terminated and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	_log("lan state=%d players=%d remote=%s is_host=%s" % [Lan.state, Lan.players(), Lan.remote_name, str(Lan.is_host)])
	if Lan.state != Lan.State.CONNECTED:
		get_tree().quit(3)
		return
	var deck := {"main": PackedInt32Array(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	for i in 43:
		deck["main"].append(card)
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = game
	scene = load("res://scenes/duel/normal_duel.gd").new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	_log("duel scene up, lan=%s base=%s" % [str(scene._lan), base])
	_log("BASE commit=%s" % base)
	var n := 0
	var idle := 0
	var t_start := Time.get_ticks_msec()
	while n < max_frames and Time.get_ticks_msec() - t_start < seconds * 1000:
		await get_tree().process_frame
		n += 1
		if scene == null or not is_instance_valid(scene) or scene._finished:
			break
		var d = scene._duel
		if d == null:
			continue
		var chain: int = d.m.u16(0xa15fc0)
		var dlg: int = int(d.dialog_open.size())
		var lst: int = int(d.list_open.size())
		var mode := ""
		if scene._visual != null:
			mode = str(scene._visual.active.get("mode", "")) if not scene._visual.active.is_empty() else ""
		if chain != _last_chain or dlg > 0 or lst > 0 or mode != _last_mode:
			if chain != _last_chain:
				_links_seen = chain
			_log("CHAIN f=%d n=%d dlg=%d list=%d mode=%s presenting=%s exec=%d turn=%d paused=%s turn_left=%.1f" % [
					n, chain, dlg, lst, mode, str(scene._was_presenting), d.executed,
					CustomDuelOps.turn_player(d), str(scene._online_timer.paused), scene._online_timer.turn_left])
			_last_chain = chain
			_last_mode = mode
		# WINDOW WATCH: the answerer's window state lives in 0xa16092 >> 9 (duel_port_l.gd:1846) and the
		# asker's in 0xa16090 (f53bd50). 0xa15a44 bit 0x8000 means "an ask is pending here"; 0x400 blocks
		# the branch at duel_port_n.gd:362.
		var ws: int = int(d.m.u16(0xa16092)) >> 9
		var fl: int = int(d.m.u32(0xa15a44))
		var ask: int = int(d.m.u8(0xa16090))
		var fbits: int = fl & 0x8400
		if ws != _w_state or fbits != _w_flags or ask != _w_ask:
			_log("WIN state_16092=%d pend8000=%s block400=%s asker_16090=%d chain=%d dlg=%d list=%d presenting=%s" % [
					ws, str((fl & 0x8000) != 0), str((fl & 0x400) != 0), ask, chain, dlg, lst, str(scene._was_presenting)])
			_w_state = ws
			_w_flags = fbits
			_w_ask = ask
		# RESPONSE: an ask is pending on this machine and its window is open - press our own card into it.
		if (fl & 0x8000) != 0 and ws == 0 and dlg == 0 and lst == 0 and not bool(scene._was_presenting) and _adds < want_links:
			var rhit: Dictionary = _press_hand(scene, me, card)
			if not rhit.is_empty():
				_resp_presses += 1
				_log("RESP %d hand_i=%d chain=%d state_16092=%d" % [_resp_presses, int(rhit.get("i", -1)), chain, ws])
		# ANSWER: any window this machine is asked gets the configured answer, one per frame at most.
		if dlg > 0:
			scene._answer_dialog(answer)
			_answers += 1
			if _answers % 10 == 1:
				_log("answered window %d (dlg=%d list=%d)" % [_answers, dlg, lst])
			continue
		if lst > 0:
			_log("LIST OPEN type=%d - not answered by this rig" % int(d.list_open.get("type", -1)))
			continue
		# PLAY: the turn machine plays the card from the hand through the engine's chain entry.
		if _adds < want_links and dlg == 0 and lst == 0 and CustomDuelOps.turn_player(d) == 0 and not bool(scene._was_presenting):
			idle += 1
			if idle > 25:
				idle = 0
				var hit: Dictionary = _press_hand(scene, me, card)
				if not hit.is_empty():
					_adds += 1
					_log("PRESS %d hand_i=%d id=%d at %s chain=%d" % [
							_adds, int(hit.get("i", -1)), int(hit.get("id", 0)), str(scene._pointer_pos), chain])
				elif _diag != "nohand":
					_diag = "nohand"
					_log("no card %d found in hand on screen (tried counts 1..8)" % card)
		else:
			idle = 0
	_log("rig end frames=%d adds=%d answers=%d last_chain=%d finished=%s" % [
			n, _adds, _answers, _last_chain, str(scene != null and is_instance_valid(scene) and scene._finished)])
	get_tree().quit(0)
