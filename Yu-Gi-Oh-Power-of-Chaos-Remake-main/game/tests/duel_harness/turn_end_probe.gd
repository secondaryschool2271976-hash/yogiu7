extends Node
## End-of-turn handover probe (tests/ is excluded from both export presets, so this never ships).
## Two REAL clients on the relay, the real normal_duel scene, and the phase-5 press that ends a turn
## (the proven path: _probe_phase forces the phase hover, _press_bits = 0x200 is the left click).
## Every state change is stamped with epoch ms so the two processes' logs share one clock.
##
##   YOGIU7_NET_TRACE=1 godot --path game res://tests/duel_harness/turn_end_probe.tscn -- \
##       --role=host|guest --data=DIR --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt \
##       [--game=yugi] [--frames=2400] [--presses=1]

var scene: Node
var role := "host"
var game := "yugi"
var _armed := true
var _press_ms := -1
var _last := ""
var _presses := 0
var _press_frame := -1
var _live_frame := -1
var _last_press_frame := -9999
var _last_tp := -1
var _duel_after := false
var _forcepoll := false
var _max_presses := 1
var _stamp := ""


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _now() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func _log(s: String) -> void:
	print("[%s %d] %s" % [role, _now(), s])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	role = _arg("role", "host")
	game = _arg("game", "yugi")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/turnend-room.txt")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "2400"))
	_max_presses = int(_arg("presses", "1"))
	_forcepoll = _arg("forcepoll", "0") == "1"
	var offline := _arg("offline", "0") == "1"
	await get_tree().process_frame
	if data != "":
		Paths.data_dir = data
	if offline:
		Game.duel_mode = 0
		Game.current_game = game
		Game.rival_deck = ""
		# A real player's deck in SaveData: offline the editor deck is the only player deck, and
		# without one the scene shows the deck dialog and never starts. Two copies of 20 ids keeps
		# every card under the native copy limit, so the deck is accepted rather than refused.
		var main_ids := PackedInt32Array()
		for i in 20:
			main_ids.append(2521 + i)
			main_ids.append(2521 + i)
		var decks: Dictionary = SaveData.data.get("decks", {})
		decks[game] = {"main": main_ids, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
		SaveData.data["decks"] = decks
		SaveData.save()
		scene = load("res://scenes/duel/normal_duel.gd").new(game)
		get_tree().root.add_child(scene)
		scene._probe_phase = 5
		_log("offline duel scene up")
		var m := 0
		while m < max_frames:
			await get_tree().process_frame
			m += 1
			if scene == null or not is_instance_valid(scene) or scene._finished:
				break
			_step(m)
		_log("END frames=%d presses=%d" % [m, _presses])
		get_tree().quit(0)
		return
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
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 30000:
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
	# One card id, 43 copies: the deck the proven online rig (net_client.gd) uses. LAN decks are not
	# copy-limited, and a deck of many ids is what made both engines sit at frame 1 in my own runs.
	for i in 43:
		deck["main"].append(2521)
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = game
	scene = load("res://scenes/duel/normal_duel.gd").new(game, int(_arg("first", "0")))
	get_tree().root.add_child(scene)
	scene._probe_phase = 5
	_log("duel scene up, lan=%s refusal=%s" % [str(scene._lan), str(scene._duel.deck_refusal) if scene._duel != null else "nodeck"])
	var n := 0
	while n < max_frames:
		await get_tree().process_frame
		n += 1
		if scene == null or not is_instance_valid(scene) or scene._finished:
			_log("BREAK f=%d finished=%s valid=%s text=%s forfeit=%s lan_term=%s status=%s result=%s" % [
					n, str(scene != null and is_instance_valid(scene) and scene._finished),
					str(scene != null and is_instance_valid(scene)),
					str(scene._text) if scene != null and is_instance_valid(scene) else "-",
					str(scene._forfeit_handled) if scene != null and is_instance_valid(scene) else "-",
					str(Lan.terminated), str(Lan.status_error), str(scene._result) if scene != null and is_instance_valid(scene) else "-"])
			break
		_step(n)
	_log("END frames=%d presses=%d" % [n, _presses])
	get_tree().quit(0)


## One frame: sample the state the handover is made of, and press end-of-turn once when it is mine.
func _step(n: int) -> void:
	var s := scene
	if s._duel == null:
		if _last != "nodeck":
			_last = "nodeck"
			_log("f=%d duel is null" % n)
		return
	if _forcepoll:
		Lan._poll()
	if s._duel == null:
		return
	var tp: int = CustomDuelOps.turn_player(s._duel)
	var ph: int = s._duel.m.u8(0xa16180)
	var ex: int = s._duel.executed
	# The scene's own test is DuelMem-shaped (0xa16180 in 2..7). The Joey adapter mirrors that byte
	# from 0xa577fd, where 1 means "waiting for this player", so the scene's test is false for joey
	# exactly when the player IS being asked. Use the adapter's own accessor for that game.
	var wait_local: bool = s._waiting_for_player()
	var wait_adapter := false
	if s._duel is JoeyPresentationAdapter:
		wait_adapter = (s._duel as JoeyPresentationAdapter).waiting_for_player()
		wait_local = wait_adapter
	var nw: bool = s._duel.net_waiting()
	var bl: int = s._presentation_backlog()
	var inq: int = Lan._incoming.size()
	var mode := ""
	var pend := 0
	if s._visual != null:
		mode = str(s._visual.active.get("mode", "")) if not s._visual.active.is_empty() else ""
		pend = s._visual.pending.size()
	var sig := "tp=%d ph=%d ex=%d wait=%d nw=%d bl=%d inq=%d mode=%s pend=%d phi=%d phf=%d" % [
			tp, ph, ex, int(wait_local), int(nw), bl, inq, mode, pend, int(s._ph_intro), int(s._ph_fade)]
	if sig != _last:
		_last = sig
		_log("f=%d %s" % [n, sig])
	if tp != _last_tp:
		_log("MARK turn %d->%d f=%d since_press=%d" % [_last_tp, tp, n, (n - _press_frame) if _press_frame >= 0 else -1])
		_last_tp = tp
	if tp == 0 and wait_local and _presses < _max_presses and n - _last_press_frame >= 30 \
			and s._duel.dialog_open.is_empty() and s._duel.list_open.is_empty() and mode == "":
		_presses += 1
		_last_press_frame = n
		if _press_frame < 0:
			_press_frame = n
		# Joey's confirm mask is 0x201 (both bits), yugi/kaiba 0x200: normal_duel.gd:768.
		var mask := 0x201 if game == "joey" else 0x200
		s._press_bits = mask
		_log("MARK press%d f=%d ph=%d mask=%x (end of turn)" % [_presses, n, ph, mask])
	elif _duel_after:
		_duel_after = false
		s._duel.set_frame_input(0, 0, {}, 5)
	if _live_frame >= 0 and n - _live_frame > 90:
		_log("MARK done f=%d" % n)
		get_tree().quit(0)
