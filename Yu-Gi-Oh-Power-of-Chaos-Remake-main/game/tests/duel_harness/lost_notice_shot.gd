extends Node
## Dev probe (tests/ is excluded from both export presets, so this never ships): runs the REAL normal_duel scene in its
## online mode and photographs what each side of a one-sided transport drop is told.
##
## The transport itself is NOT simulated here. What is injected is exactly the two fields the relay leaves behind when a
## client's own link dies - lan.gd:1023-1025 sets peer_left_reason = "local_disconnect" and _lost_pending, then _lose() ->
## _finish_close(true) sets terminated - and, for the other side, the peer_left("disconnected") the relay sends to the
## player who stayed (lan.gd:1083-1088). Everything downstream is the product's own code: normal_duel._process sees
## net_lost, calls _handle_online_disconnect, and takes whichever branch the product takes.
##
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 800x600 --path game \
##       res://tests/duel_harness/lost_notice_shot.tscn -- --arm=drop|stay --data=DIR --game=yugi \
##       --png=/downloads/lost_drop.png [--frames=600]

var scene: Node
var arm := "drop"
var game := "yugi"
var png := ""
var _shot_done := false


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _log(s: String) -> void:
	print("[%s %6d ms] %s" % [arm, Time.get_ticks_msec(), s])


func _ready() -> void:
	_run.call_deferred()


func _shot(tag: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		_log("SHOT %s NULL" % tag)
		return
	var path := png if png != "" else "/downloads/lost_%s_%s.png" % [arm, tag]
	var err: int = img.save_png(path)
	var seen := {}
	for py in range(0, img.get_height(), 6):
		for px in range(0, img.get_width(), 6):
			seen[img.get_pixel(px, py)] = true
	_log("SHOT %s -> %s err=%d size=%dx%d colours=%d" % [tag, path, err, img.get_width(), img.get_height(), seen.size()])


func _notice_text(s: Node) -> String:
	var layer: CanvasLayer = s._lost_notice
	if layer == null:
		return ""
	var head: Label = layer.find_child("LostHead", true, false)
	var sub: Label = layer.find_child("LostSub", true, false)
	var btn: Button = layer.find_child("LostOut", true, false)
	return "head=[%s] sub=[%s] button=[%s] head_visible=%s button_visible=%s" % [
		head.text if head != null else "<none>",
		sub.text if sub != null else "<none>",
		btn.text if btn != null else "<none>",
		str(head.visible and head.is_visible_in_tree()) if head != null else "false",
		str(btn.visible and btn.is_visible_in_tree()) if btn != null else "false"]


func _run() -> void:
	arm = _arg("arm", "drop")
	game = _arg("game", "yugi")
	png = _arg("png", "")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "900"))
	var inject_at := int(_arg("inject_at", "40"))
	await get_tree().process_frame
	if data != "":
		Paths.data_dir = data
	Assets.lang = _arg("lang", "a")
	_log("lang=%s" % Assets.lang)
	# The transport the scene must believe in: a paired, alive session with a real ENet host behind it (players() == 2 needs a
	# live peer object, lan.gd:544-552). Nothing is connected to it; the drop is injected below at the fields the relay
	# leaves behind, not by killing this socket.
	Lan._peer = ENetMultiplayerPeer.new()
	var _e: int = Lan._peer.create_server(Lan.GAME_PORT)
	_log("fake host peer err=%d" % _e)
	Lan.state = Lan.State.CONNECTED
	Lan.is_host = true
	Lan.remote_name = "PyGuest"
	Lan.terminated = false
	Lan.peer_left_reason = ""
	var deck := {"main": PackedInt32Array(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	for i in 40:
		deck["main"].append(2521 + (i % 2))
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = game
	scene = load("res://scenes/duel/normal_duel.gd").new(game, 1)
	get_tree().root.add_child(scene)
	_log("duel scene up lan=%s online_timer=%s" % [str(scene._lan), str(scene._online_timer_enabled)])
	if arm != "drop":
		# The staying player's path runs only when the online turn timer is on (normal_duel.gd:436 sets it for an online
		# session). The rig's transport is ENet, so the flag is set here rather than in the product.
		scene._online_timer_enabled = true
		_log("online_timer forced on for the stay arm")
	var n := 0
	var injected := false
	while n < max_frames:
		await get_tree().process_frame
		n += 1
		if scene == null or not is_instance_valid(scene):
			_log("scene gone at frame %d" % n)
			break
		if arm != "none" and not injected and n >= inject_at:
			injected = true
			if arm == "drop":
				# Exactly what a dead socket of MY OWN leaves: lan.gd:1023-1025 then _finish_close(true).
				Lan.peer_left_reason = "local_disconnect"
				Lan.terminated = true
			else:
				# Exactly what the relay sends the player who STAYED: lan.gd:1083-1088.
				Lan.peer_left_reason = "disconnected"
				Lan.peer_left_msec = Time.get_ticks_msec()
				Lan.last_peer_packet_msec = Time.get_ticks_msec()
				Lan.terminated = true
			_log("injected reason=[%s] terminated=%s at frame %d" % [Lan.peer_left_reason, str(Lan.terminated), n])
		if arm == "none" and not _shot_done and n >= inject_at + 5:
			_shot_done = true
			await _shot("plain")
			break
		if not _shot_done and scene._lost_notice != null:
			_shot_done = true
			_log("LOST NOTICE up at frame %d reason=[%s] grace=%s" % [n, Lan.peer_left_reason, str(scene._grace_active)])
			_log("LOST_TEXT %s" % _notice_text(scene))
			await _shot("lost")
			break
		if not _shot_done and scene._grace_active:
			_shot_done = true
			var gl: Label = scene._grace_label
			_log("GRACE up at frame %d reason=[%s] lost_notice=%s" % [n, Lan.peer_left_reason, str(scene._lost_notice != null)])
			_log("GRACE_TEXT [%s]" % (gl.text if gl != null else "<no label>"))
			await _shot("grace")
			break
		if scene._finished:
			_log("duel finished at frame %d" % n)
			break
	_log("END frames=%d terminated=%s reason=[%s] grace=%s lost_notice=%s finished=%s winner=%d" % [
		n, str(Lan.terminated), Lan.peer_left_reason, str(scene != null and scene._grace_active),
		str(scene != null and scene._lost_notice != null),
		str(scene != null and scene._finished), scene._duel.winner() if scene != null and scene._duel != null else -9])
	get_tree().quit(0)
