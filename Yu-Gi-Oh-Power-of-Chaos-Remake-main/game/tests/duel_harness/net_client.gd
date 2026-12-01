extends Node
## Headless online client (dev tool). Two processes talk through a real relay (relay-server/server.js, local) with the
## real Lan autoload, then run a Core duel with Lan as the transport.
##   godot --headless --path game res://tests/duel_harness/net_client.tscn -- --role=host|guest --data=DIR \
##       --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt [--frames=600] [--game=yugi]
## Prints one line per packet (frame, direction, opcode, msec) so latency can be read from the log.

var duel: Duel
var role := ""
var frames := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("[%s %6d ms] %s" % [role, Time.get_ticks_msec(), s])


func _run() -> void:
	role = _arg("role", "host")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/room.txt")
	var game := _arg("game", "yugi")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "600"))
	await get_tree().process_frame
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", game, "competitive")
		_log("host_online err=%d" % err)
		var code := ""
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		code = Lan.room_code
		_log("room code %s" % code)
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		f.store_string(code)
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
	_log("lan state=%d players=%d remote=%s is_host=%s err=%s" % [Lan.state, Lan.players(), Lan.remote_name, str(Lan.is_host), Lan.status_error])
	if Lan.state != Lan.State.CONNECTED:
		get_tree().quit(3)
		return
	duel = Duel.create(data, game)
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := PackedInt32Array()
		for i in 40:
			main.append(2521 + (i % 2))
		main.append(2780)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_network(decks, 1 if role == "host" else 0, 1234, Lan)
	_log("duel started")
	while frames < max_frames:
		Lan._poll()
		var ok: bool = duel.frame()
		frames += 1
		if frames % 100 == 0 or not ok:
			_log("frame %d ok=%s rx=%d rtt=%d %s" % [frames, str(ok), Lan.received_packets, Lan.rtt_msec, _brief()])
		await get_tree().process_frame
	_log("done: hand=%s" % str(duel.m.u8(0xa133f2)))
	Lan.close()
	get_tree().quit(0)


func _brief() -> String:
	var m = duel.m
	return "turnbyte=%02x hand0=%d hand1=%d deck0=%d dialog=%s" % [m.u8(0xa133f2), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK), str(duel.dialog_open).substr(0, 40)]
