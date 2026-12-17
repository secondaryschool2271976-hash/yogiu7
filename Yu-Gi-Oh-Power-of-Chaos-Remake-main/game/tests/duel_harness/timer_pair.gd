extends Node
## Timer pair rig (dev tool): two clients over a LOCAL relay, the REAL duel scene on each side, and no input
## from either one. It exists to answer one question with a measurement: when a side stops playing, which
## side does the timer award the duel to, and from whose clock.
##   godot --headless --path game res://tests/duel_harness/timer_pair.tscn -- --role=host|guest \
##       --data=DIR --relay=ws://127.0.0.1:8111 --codefile=/tmp/tp-room.txt --seconds=200

var role := ""
var scene: Node
var game := "yugi"
var _last := ""
var _frozen := false
var _unfrozen := false
var _claimed := false
var _shot := false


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
	role = _arg("role", "host")
	var relay := _arg("relay", "ws://127.0.0.1:8111")
	var codefile := _arg("codefile", "/tmp/tp-room.txt")
	game = _arg("game", "yugi")
	var data := _arg("data", "")
	var seconds := float(_arg("seconds", "200"))
	await get_tree().process_frame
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
	_log("lan state=%d players=%d is_host=%s err=%s" % [Lan.state, Lan.players(), str(Lan.is_host), Lan.status_error])
	if Lan.state != Lan.State.CONNECTED:
		get_tree().quit(3)
		return
	Paths.data_dir = data
	Game.current_game = game
	Game.duel_mode = 3
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var deck := {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	Game.lan_local_deck = deck.duplicate(true)
	Game.lan_rival_deck = deck.duplicate(true)
	Game.lan_seed = 1234
	var path := "res://scenes/duel/normal_duel.gd"
	scene = load(path).new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	Game._screen = scene
	_log("scene started %s" % path)
	var idle := int(_arg("idle", "0"))
	if idle > 0:
		# --idle=N: este cliente se apunta N cierres automaticos propios, para ponerse al umbral sin
		# esperar el reloj. Es la unica forma de que el RECEPTOR parezca el que lleva sin jugar
		# mientras el que reclama esta bien, que es el caso normal de un tiempo agotado.
		var t0 = scene.get("_online_timer")
		if t0 != null and t0.has_method("_note_local_auto_end"):
			for i in idle:
				t0._note_local_auto_end()
			_log("IDLE auto_ends=%d conceded=%s" % [int(t0.get("auto_ends")), str(t0.get("local_conceded"))])
	var start := Time.get_ticks_msec()
	var next_tick := 0.0
	var freeze_at := float(_arg("freeze_at", "-1"))
	var freeze_for := float(_arg("freeze_for", "150"))
	while true:
		await get_tree().create_timer(0.25, true, false, true).timeout
		var el := float(Time.get_ticks_msec() - start) / 1000.0
		if freeze_at > 0.0 and not _frozen and el >= freeze_at:
			# --freeze_at: the SCENE stops (no engine step, no timer, no packet), while the Lan autoload
			# keeps polling and pinging, so the socket stays up and the peer sees a silent player rather
			# than a disconnect. That is the reported shape: a player who is waiting and sends nothing.
			# --freeze_for unfreezes it, so this client can still read the outcome and log it.
			_frozen = true
			scene.set_process(false)
			_log("FROZEN at t=%.0f %s" % [el, _state()])
		var shot := _arg("png", "")
		if shot != "" and not _shot and scene != null and bool(scene.get("_forfeit_handled")):
			# --shot: one screenshot of the result screen this client is showing. Needs a real renderer
			# (xvfb-run, not --headless), because a headless viewport has nothing to read.
			_shot = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.save_png(shot)
			_log("SHOT %s %dx%d text='%s' handled=%s" % [shot, img.get_width(), img.get_height(),
				str(scene.get("_text")).substr(0, 60), str(scene.get("_forfeit_handled"))])
		var send_claim := int(_arg("send_claim", "-1"))
		if send_claim >= 0 and not _claimed and el >= float(_arg("claim_at", "20")):
			# --send_claim=N: manda un aviso de abandono con la cuenta N y NO lo resuelve aqui. Sirve para
			# poner al rival delante de una reclamacion que su propio estado no puede confirmar: su cuenta
			# de cierres automaticos no esta al umbral, asi que N no es una concesion desde su lado.
			_claimed = true
			# Igual que el camino real de reclamacion: la de ranked sale junto a la del abandono.
			RankedDuel.announce_claim(RankedPoints.WIN)
			Lan.send_forfeit_claim(send_claim)
			_log("SENT_CLAIM count=%d %s" % [send_claim, _state()])
		var claim_at := float(_arg("claim_at", "-1"))
		if claim_at > 0.0 and not _claimed and el >= claim_at:
			# --claim_at: this client runs the timer's own claim entry point, which is the single path the
			# stall detector uses when it fires. Used to measure what a claim does on the wire in 70 s
			# instead of waiting out a 130 s stall twice.
			_claimed = true
			var t2 = scene.get("_online_timer")
			if t2 != null and t2.has_method("_note_local_auto_end"):
				t2._note_local_auto_end()
				t2._note_local_auto_end()
			_log("CLAIM auto_ends=%d may_claim=%s %s" % [int(t2.get("auto_ends")) if t2 != null else -1,
				str(t2.call("may_claim")) if t2 != null and t2.has_method("may_claim") else "n/a", _state()])
			scene.call("_finish_online_forfeit_win", "timeout")
			_log("CLAIMED %s" % _state())
		if _frozen and not _unfrozen and el >= freeze_at + freeze_for:
			_unfrozen = true
			scene.set_process(true)
			_log("UNFROZEN at t=%.0f %s" % [el, _state()])
		if el >= next_tick:
			next_tick += 2.0
			_tick(el)
		if el >= seconds:
			break
	_log("END elapsed=%.1f %s" % [float(Time.get_ticks_msec() - start) / 1000.0, _state()])
	get_tree().quit(0)


func _tick(el: float) -> void:
	var s := _state()
	if s != _last:
		_last = s
		_log("t=%.0f %s" % [el, s])
	elif int(el) % 30 == 0:
		_log("t=%.0f %s" % [el, s])


func _state() -> String:
	if scene == null or not is_instance_valid(scene):
		return "no scene"
	var d = scene.get("_duel")
	var tb := 0
	var winner := -1
	var lp0 := 0
	var lp1 := 0
	if d != null:
		tb = int(d.m.u16(0xa133f2))
		winner = int(d.winner())
		lp0 = int(d.m.u16(DuelMem.pl(0)))
		lp1 = int(d.m.u16(DuelMem.pl(1)))
	var t = scene.get("_online_timer")
	var pts := "pts=?"
	if RankedDuel.active():
		pts = "pts=%d/%d" % [RankedStore.points(RankedPoints.POOL_COMPETITIVE), RankedStore.points(RankedPoints.POOL_SANDBOX)]
	var ts := "timer=?"
	if t != null:
		ts = "own=%d opp=%d owner=%d auto=%s auto_ends=%d opp_auto_ends=%d concede=%s opp_concede=%s draw=%s stall=%.0f wait=%.0f stalled=%s" % [
			int(t.turn_left), int(t.opponent_turn_left), int(t.turn_owner), str(t.auto_ending), int(t.auto_ends),
			int(t.opponent_auto_ends), str(t.local_conceded), str(t.opponent_conceded), str(t.draw),
			float(t.stall_elapsed), float(t.wait_stuck), str(t.opponent_stalled)]
	return "%s turn=%02x winner=%d lp=%d/%d lan=%d rx=%d forfeited=%s timed_out=%s left=%s finished=%s handled=%s text='%s' %s" % [
		pts, tb, winner, lp0, lp1, int(Lan.state), int(Lan.received_packets), str(Lan.peer_forfeited), str(Lan.peer_timed_out),
		Lan.peer_left_reason, str(scene.get("_finished")), str(scene.get("_forfeit_handled")),
		str(scene.get("_text")).substr(0, 60), ts]
