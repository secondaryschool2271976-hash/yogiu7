extends Node
## Dev tool: the two-process acceptance for the hub's LAN join probe.
## Host side holds 47624 with a plain UDP socket (so it is taken but never handshakes), then calls
## the real Lan.host(), which must shift to 47625. Guest side types only an IP and calls the hub's
## own _probe_join, which must walk the range and land on the port that answers.
##   host:  godot --headless --path game res://tests/lan_probe_pair.tscn -- --data=... --role=host
##   guest: godot --headless --path game res://tests/lan_probe_pair.tscn -- --data=... --role=guest --ip=127.0.0.1

var _role := "host"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_role = _arg("role", "host")
	_run.call_deferred()


func _run() -> void:
	if _role == "host":
		await _host()
	else:
		await _guest()
	get_tree().quit(0)


func _host() -> void:
	var blocker := PacketPeerUDP.new()
	var berr := blocker.bind(Lan.GAME_PORT, "0.0.0.0")
	print("BLOCKER port=%d err=%d" % [Lan.GAME_PORT, berr])
	await get_tree().create_timer(0.3).timeout

	var err: int = Lan.host("HostProbe", "yugi")
	print("HOST err=%d port=%d" % [err, Lan.game_port])

	var t := 0.0
	while t < 25.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		if Lan.players() >= 2:
			break
	print("HOST_END players=%d port=%d waited=%.1f" % [Lan.players(), Lan.game_port, t])
	await get_tree().create_timer(18.0).timeout
	print("HOST_LATE players=%d port=%d" % [Lan.players(), Lan.game_port])


func _guest() -> void:
	var ip := _arg("ip", "127.0.0.1")
	var hub: Node = load("res://scenes/launcher/online_hub.gd").new()
	add_child(hub)
	for i in 4:
		await get_tree().process_frame
	hub._mode = "hub"
	hub._login_panel.hide()
	hub._hub_panel.show()
	hub._switch_tab("duel")
	for i in 6:
		await get_tree().process_frame

	Lan.local_name = "GuestProbe"
	Lan.game = "yugi"
	var t0 := Time.get_ticks_msec()
	hub._probe_join(ip, Lan.GAME_PORT)

	var t := 0.0
	var seen := ""
	while t < 25.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var now := "state=%d players=%d port=%d" % [Lan.state, Lan.players(), Lan.game_port]
		if now != seen:
			print("GUEST_TRACE t=%.1f %s hub=[%s]" % [t, now, str(hub._hub_status_label.text)])
			seen = now
		if Lan.players() >= 2 and t > 3.0:
			break
	var ms := Time.get_ticks_msec() - t0
	print("GUEST_END players=%d port=%d took_ms=%d hub=[%s]" % [
			Lan.players(), Lan.game_port, ms, str(hub._hub_status_label.text)])
