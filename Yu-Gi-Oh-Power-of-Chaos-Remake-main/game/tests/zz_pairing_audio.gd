extends Node
## Instrument: what a player hears on the online pairing path, measured from the mix.
## Captures the Master bus with an AudioEffectCapture, drives the real launcher -> real online hub
## -> real matchmaking against the relay given with --relay, and writes:
##   /tmp/pa-<role>.json  markers (ms), 20 ms RMS chunks, requested sounds in order
##   /tmp/pa-<role>.f32   the captured mix, mono float32
## usage: the relay base is an http(s) URL, never ws:// - the presence socket is derived from it
## by Lan.normalize_relay_url, so a ws:// base dies in login_guest with "Invalid URL scheme: 'ws://'"
## and both clients then hang. The relay also needs a fixed SESSION_SECRET: without one it mints a
## secret of its own, and a client whose token was signed by a different one fails inside
## login_guest. Start it once, then run the two clients against the same base:
##
##   cd relay-server && PORT=8099 SESSION_SECRET=dev-only-secret setsid nohup node server.js \
##     > /tmp/relay.log 2>&1 &
##
##   xvfb-run -a godot --path game res://tests/zz_pairing_audio.tscn -- \
##     --data=/tmp/gamedata --platform=android --relay=http://127.0.0.1:8099 \
##     --game=yugi --role=host --storage=/tmp/poc-host --out=/tmp/pa-host
##   (the guest is the same line with --role=guest --storage=/tmp/poc-guest --out=/tmp/pa-guest,
##    started about 5 s later; both need the same --relay and both storage dirs must be fresh)
##
## --game=yugi|kaiba picks the character whose cue is measured. Single-client checks:
##   --cuelab=1  cue, a second cue while the first still plays, and the real handler with the hub
##               closed; prints the music bus level before and after the duck
##   --seam=1    seeks the launcher theme 6 s before its end and records the loop seam
## Do not run it with --headless: the launcher refuses to build the online hub there, and the
## probe then reports HUB_NULL instead of measuring anything.
var _cap: AudioEffectCapture
var _t0 := 0
var _marks: Array = []
var _chunks: Array = []
var _acc := PackedFloat32Array()
var _role := "host"
var _out := "/tmp/pa"
var _game := "yugi"
var _players: Array = []
var _frames_total := 0
var _done := false
var _launcher: Node = null
var _samples: Array = []
var _next_sample := 0
var _played_seen := 0
var _mf_seen := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _mark(label: String) -> void:
	var t: int = Time.get_ticks_msec() - _t0
	_marks.append([t, label])
	print("MARK %d %s" % [t, label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_role = _arg("role", "host")
	_out = _arg("out", "/tmp/pa-%s" % _role)
	_game = _arg("game", "yugi")
	_t0 = Time.get_ticks_msec()
	_cap = AudioEffectCapture.new()
	AudioServer.add_bus_effect(0, _cap, 0)
	Audio.log_played = true
	var relay := _arg("relay", "")
	if relay != "":
		Online.server_url = relay
		print("RELAY %s" % relay)
	_run.call_deferred()


func _process(_delta: float) -> void:
	if _cap == null:
		return
	var avail := _cap.get_frames_available()
	if avail <= 0:
		return
	var buf := _cap.get_buffer(avail)
	var sumsq := 0.0
	var peak := 0.0
	for v in buf:
		var m: float = (v.x + v.y) * 0.5
		_acc.append(m)
		sumsq += m * m
		peak = maxf(peak, absf(m))
	_frames_total += buf.size()
	var now: int = Time.get_ticks_msec() - _t0
	_chunks.append([now, sqrt(sumsq / float(buf.size())), peak])
	while Audio.played_log.size() > _played_seen:
		_mark("SND %s" % Audio.played_log[_played_seen])
		_played_seen += 1
	while Audio.match_found_log.size() > _mf_seen:
		_mark("MF_CUE %s" % Audio.match_found_log[_mf_seen])
		_mf_seen += 1
	if now >= _next_sample:
		_next_sample = now + 500
		_samples.append(_state())


func _state() -> Dictionary:
	var lmusic: AudioStreamPlayer = null
	var scr: Node = Game._screen
	if is_instance_valid(scr) and scr.get("_music") != null:
		lmusic = scr.get("_music")
	var lm2: AudioStreamPlayer = _launcher.get("_music") if is_instance_valid(_launcher) else null
	return {
		"t": Time.get_ticks_msec() - _t0,
		"screen": str(scr.get_script().resource_path.get_file()) if is_instance_valid(scr) and scr.get_script() != null else "",
		"launcher_alive": is_instance_valid(_launcher),
		"launcher_playing": lm2.playing if lm2 != null else false,
		"launcher_db": lm2.volume_db if lm2 != null else 0.0,
		"launcher_pos": lm2.get_playback_position() if lm2 != null else -1.0,
		"music_bus_db": AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Duel Music")),
		"audio_music_playing": Audio.get("_music").playing if is_instance_valid(Audio) else false,
		"audio_music_path": Audio.music_path() if is_instance_valid(Audio) else "",
		"launcher_music_playing": lmusic.playing if lmusic != null else false,
		"launcher_music_db": lmusic.volume_db if lmusic != null else 0.0,
		"lan_state": Lan.state,
		"lan_players": Lan.players(),
		"lan_online": Lan.is_online(),
		"lan_code": Lan.room_code,
	}


func _run() -> void:
	_mark("boot")
	Game.open_launcher()
	await _frames(20)
	var launcher: Node = Game._screen
	_launcher = launcher
	_mark("launcher_ready %s" % str(launcher.get_script().resource_path.get_file() if launcher != null and launcher.get_script() != null else "?"))
	if launcher == null:
		_finish()
		return
	if _arg("cuelab", "") == "1":
		var idx := AudioServer.get_bus_index("Duel Music")
		print("MUSIC_BUS_BEFORE %.2f" % AudioServer.get_bus_volume_db(idx))
		var hubc: Node = launcher.call("_ensure_online_hub")
		await _secs(1.5)
		_mark("cue1")
		Audio.play_match_found(_game)
		await _secs(1.0)
		_mark("cue2_while_playing")
		Audio.play_match_found(_game)
		await _secs(4.5)
		print("MUSIC_BUS_AFTER %.2f" % AudioServer.get_bus_volume_db(idx))
		if hubc != null:
			hubc.call("open_login", "")
			await _secs(0.5)
			hubc.call("close_all")
			await _secs(0.5)
			_mark("hub_closed_real_handler")
			hubc.callv("_on_matchmaking_found", [_game, "123456", true, "opp", "Opp"])
		await _secs(5.0)
		print("BUS_END %.2f played=%d restarts=%d" % [AudioServer.get_bus_volume_db(idx), Audio.match_found_played, Audio.match_found_restarts])
		_finish()
		return
	if _arg("seam", "") == "1":
		var lm: AudioStreamPlayer = launcher.get("_music")
		var st: AudioStream = lm.stream
		var length: float = st.get_length()
		print("MUSIC length=%.2f" % length)
		await _secs(1.0)
		lm.seek(length - 6.0)
		_mark("seam_seek pos=%.2f of %.2f" % [length - 6.0, length])
		await _secs(14.0)
		_finish()
		return
	# Let the launcher theme run a while: that is stage 1.
	await _secs(3.0)
	_players.append(_state())
	var hub: Node = launcher.call("_ensure_online_hub")
	if hub == null:
		_mark("HUB_NULL (headless?)")
		_finish()
		return
	_mark("hub_created")
	hub.call("set_backdrop_top", 0.0)
	hub.call("open_login", "")
	await _secs(2.0)
	_mark("login_panel")
	_players.append(_state())
	var gi: Node = hub.get("_guest_name_input")
	if gi != null:
		gi.set("text", "Probe%s" % _role.capitalize())
	hub.call("_on_guest_pressed")
	var waited := 0
	while not Online.is_logged_in() and waited < 300:
		await _secs(0.1)
		waited += 1
	_mark("logged_in %s id=%s" % [str(Online.is_logged_in()), str(Online.player_id)])
	if not Online.is_logged_in():
		_finish()
		return
	Online.online_pool = "sandbox"
	hub.call("open_hub", "duel", _game)
	await _secs(3.0)
	_mark("hub_open")
	_players.append(_state())
	Online.matchmaking_found.connect(func(g: String, code: String, is_host: bool, oid: String, oname: String) -> void:
		_mark("MATCH_FOUND code=%s host=%s opp=%s" % [code, str(is_host), oname]))
	if not bool(Online.get("_ws_authed")):
		if Online.get("_ws") == null:
			Online.call("_connect_presence")
		var w := 0
		while not bool(Online.get("_ws_authed")) and w < 100:
			await _secs(0.1)
			w += 1
	_mark("presence_authed %s" % str(Online.get("_ws_authed")))
	await _secs(2.0)
	_mark("queue_start")
	hub.call("_do_start_matchmaking")
	await _secs(0.6)
	_mark("queue_active %s" % str(Online.get("matchmaking_active")))
	# Wait for the duel to launch (the launcher's own signal does it).
	var waited2 := 0
	var launched := false
	while waited2 < 900 and not launched:
		await _secs(0.1)
		waited2 += 1
		var scr: Node = Game._screen
		var f := str(scr.get_script().resource_path.get_file()) if is_instance_valid(scr) and scr.get_script() != null else ""
		if f == "lan_connect.gd":
			launched = true
	_mark("connect_screen")
	_players.append(_state())
	# Watch the pairing screen until the peer is in and the duel starts.
	var waited3 := 0
	var seen_peer := false
	var seen_janken := false
	while waited3 < 900:
		await _secs(0.1)
		waited3 += 1
		var scr2: Node = Game._screen
		var f2 := str(scr2.get_script().resource_path.get_file()) if is_instance_valid(scr2) and scr2.get_script() != null else ""
		if not seen_peer and Lan.players() == 2:
			seen_peer = true
			_mark("PEER_IN players=2")
			_players.append(_state())
		if f2 == "janken_scene.gd" and not seen_janken:
			seen_janken = true
			_mark("janken")
			_players.append(_state())
			break
		if f2 == "launcher_android.gd":
			_mark("back_to_launcher")
			break
	_mark("watch_done")
	await _secs(float(_arg("tail", "6")))
	_players.append(_state())
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var rate := float(_frames_total) / maxf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.001)
	var f := FileAccess.open(_out + ".f32", FileAccess.WRITE)
	if f != null:
		f.store_buffer(_acc.to_byte_array())
		f.close()
	var d := {
		"role": _role,
		"marks": _marks,
		"chunks": _chunks,
		"states": _players,
		"samples": _samples,
		"played": Audio.played_log,
		"match_found_log": Audio.match_found_log,
		"match_found_played": Audio.match_found_played,
		"match_found_restarts": Audio.match_found_restarts,
		"frames": _frames_total,
		"frames_per_sec": rate,
		"mix_rate": int(AudioServer.get_mix_rate()),
		"duration_ms": Time.get_ticks_msec() - _t0,
	}
	var j := FileAccess.open(_out + ".json", FileAccess.WRITE)
	if j != null:
		j.store_string(JSON.stringify(d))
		j.close()
	print("WROTE %s.json frames=%d rate=%.0f played=%d" % [_out, _frames_total, rate, Audio.played_log.size()])
	get_tree().quit(0)
