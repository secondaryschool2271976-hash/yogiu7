extends Node
## The first real Godot client that talks to a real relay as a spectator.
##
## Everything before this was measured with a node client speaking the same JSON. This probe is the
## game's own SpectateClient over a real socket: it proves the wire, the type bytes, the snapshot
## parse and the staleness rule, and it is the only test that would catch a change on either side
## that the other side does not agree with.
##
## Needs a relay with a live room publishing a board:
##   node relay-server/test/live_pair.js [--stop-after=N]
##   godot --headless --path game res://tests/duel_harness/spectate_live_probe.tscn \
##       -- --url=ws://127.0.0.1:PORT --code=123456 [--expect-stale]
##
## Exit 1 on any failure.

var _url := ""
var _code := ""
var _expect_stale := false
var _client: SpectateClient
var _fails := 0
var _phase := 0
var _deadline := 0
var _attached_msec := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--url="):
			_url = arg.substr(6)
		elif arg.begins_with("--code="):
			_code = arg.substr(7)
		elif arg == "--expect-stale":
			_expect_stale = true
	if _url == "" or _code == "":
		printerr("SPECTATE_LIVE needs --url= and --code=")
		get_tree().quit(2)
		return
	_client = SpectateClient.new()
	_client.connect_to(_url, _code, "Probe")
	_deadline = Time.get_ticks_msec() + 10000


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	_client.poll(now)
	match _phase:
		0:
			if _client.state == SpectateClient.State.WATCHING and _client.snapshots > 0:
				_attached_msec = now
				_check("a real relay accepted the watch", _client.room_code, _code)
				_check("the host and guest names arrived", _client.host_name, "Hana")
				var players: Variant = _client.last_snapshot.get("players", null)
				_check("the snapshot has two players", (players as Array).size() if players is Array else 0, 2)
				var p0: Dictionary = (players as Array)[0]
				_check("the board carries the zone list", (p0.get("zones", []) as Array).size(), 11)
				_check("a face-up monster kept its identity", int((p0.get("zones", [])[0] as Dictionary).get("id", 0)), 2801)
				_check("a set card carries no identity", (p0.get("zones", [])[1] as Dictionary).has("id"), false)
				_phase = 1
				_deadline = now + 4000
			elif now > _deadline:
				_fail("no snapshot within 10 s (state %d, reason '%s')" % [_client.state, _client.ended_reason])
				_finish()
		1:
			# The heartbeat is what separates a quiet board from a dead one.
			if _client.beats > 0:
				_check("the heartbeat reached the client", _client.beats > 0, true)
				_check("the board is live", _client.state, SpectateClient.State.WATCHING)
				# Dos controles del latido, sin red: mover el reloj a mano es la unica forma de
				# comprobar el caso raro de un relevo anterior al latido.
				var beatless := SpectateClient.new()
				beatless._on_control('{"type":"watching","live":true,"beat":false}', 1000)
				beatless._advance(9000)
				_check("un relevo sin latido no da la partida por congelada", beatless.state,
					SpectateClient.State.WATCHING)
				_check("y lo dice con su propio estado", beatless.quiet_without_beat(9000), true)
				var beated := SpectateClient.new()
				beated._on_control('{"type":"watching","live":true,"beat":true}', 1000)
				beated._advance(9000)
				_check("un relevo con latido si la da por congelada", beated.state,
					SpectateClient.State.STALE)
				_phase = 2 if _expect_stale else 3
				_deadline = now + 9000
			elif now > _deadline:
				_fail("no heartbeat in 4 s: a quiet board would look dead")
				_finish()
		2:
			if _client.state == SpectateClient.State.STALE:
				_check("a silent emitter turns the board stale", _client.state, SpectateClient.State.STALE)
				_check("and it says how long it has been stale", _client.stale_for(now) >= SpectateClient.STALE_MS, true)

				_phase = 3
			elif now > _deadline:
				_fail("still WATCHING 9 s after the host stopped publishing: a frozen board would look live")
				_finish()
		3:
			_finish()


func _check(label: String, got: Variant, want: Variant) -> void:
	if typeof(got) == typeof(want) and got == want:
		print("  ok   %s" % label)
	else:
		_fail("%s is %s, expected %s" % [label, str(got), str(want)])


func _fail(text: String) -> void:
	_fails += 1
	print("  !!   %s" % text)


func _finish() -> void:
	_client.close()
	print("SPECTATE_LIVE %s snapshots=%d beats=%d" % ["PASS" if _fails == 0 else "FAIL", _client.snapshots, _client.beats])
	get_tree().quit(0 if _fails == 0 else 1)
