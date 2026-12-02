extends Node
## Dev probe (tests/ is excluded from both export presets, so this never ships): runs the REAL
## normal_duel scene headless against a relay with a scripted pointer that presses the phase
## buttons, so NetLatencyTrace records the real presentation stages (anim_begin/anim_end,
## engine_step, input_open) that the engine-only harness never reaches.
##
##   YOGIU7_NET_TRACE=1 godot --headless --path game res://tests/duel_harness/net_duel_probe.tscn -- \
##       --role=host|guest --data=DIR --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt \
##       [--game=yugi] [--frames=2400] [--press_every=90] [--phase=5]
## Trace lands in user://net_latency.log; the probe prints its absolute path at the end.

var scene: Node
var role := "host"
var game := "yugi"
var trace_path := ""
var _diag := ""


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
	game = _arg("game", "yugi")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/netduel-room.txt")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "2400"))
	var press_every := int(_arg("press_every", "90"))
	var phase_k := int(_arg("phase", "5"))
	await get_tree().process_frame
	if data != "":
		Paths.data_dir = data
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
	for i in 40:
		deck["main"].append(2521 + (i % 2))
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = game
	scene = load("res://scenes/duel/normal_duel.gd").new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	scene._probe_phase = phase_k
	_log("duel scene up, lan=%s probe_phase=%d" % [str(scene._lan), phase_k])
	var n := 0
	var presses := 0
	while n < max_frames:
		await get_tree().process_frame
		n += 1
		if scene == null or not is_instance_valid(scene) or scene._finished:
			break
		if press_every > 0 and n % press_every == 0:
			if _press_phase(scene, phase_k):
				presses += 1
	_log("driver end frames=%d presses=%d finished=%s" % [n, presses, str(scene != null and is_instance_valid(scene) and scene._finished)])
	trace_path = ProjectSettings.globalize_path("user://net_latency.log")
	_log("trace=%s" % trace_path)
	if FileAccess.file_exists(trace_path):
		var text := FileAccess.get_file_as_string(trace_path)
		for line in text.split("\n"):
			if line.strip_edges() != "":
				print("TRACE ", line)
	get_tree().quit(0)


## Put the pointer on an opaque pixel of phase cell `k` and click it when the scene says it is hovered.
func _press_phase(s: Node, k: int) -> bool:
	var mask: Image = s._phase_mask
	if mask == null:
		if _diag != "nomask":
			_diag = "nomask"
			_log("phase mask null (game=%s)" % game)
		return false
	var cell_w := mask.get_width() / 8
	var spot := Vector2i(-1, -1)
	for y in mask.get_height():
		for x in cell_w:
			if mask.get_pixel(x, y).a > 0.5:
				spot = Vector2i(x, y)
				break
		if spot.x >= 0:
			break
	if spot.x < 0:
		if _diag != "transparent":
			_diag = "transparent"
			_log("phase cell %d has no opaque pixel" % k)
		return false
	var at := Vector2(s.PHASE_ORIGIN.x + spot.x, s.PHASE_ORIGIN.y + s.PHASE_STEP * k + spot.y)
	s._pointer_pos = at
	s._hover_card = {}
	var hv: int = s._phase_hover()
	if hv != k:
		if _diag != "hover%d" % hv:
			_diag = "hover%d" % hv
			_log("phase hover at k=%d -> %d busy=%s dialog=%s list=%s" % [k, hv, str(s._phase_busy()), str(s._duel.dialog_open), str(s._duel.list_open)])
		return false
	s._press_bits = 0x201 if game == "joey" else 0x200
	return true
