extends Node
## Peer-strip pair rig (dev tool): two clients over the LOCAL relay, the REAL duel scene on each
## side, no input from either one, and one question: what the divider strip between the two fields
## says, and whether the two builds on the wire actually differ.
##
##   xvfb-run -a godot --path game res://tests/duel_harness/peer_strip_pair.tscn -- \
##     --role=host|guest --data=DIR --relay=ws://127.0.0.1:8111 --codefile=/tmp/ps-room.txt \
##     --out=/tmp/ps --seconds=16 [--game=yugi]
##
## Prints one STRIP line with what the SCREEN says (the label's own text and visibility), what the
## wire said (Lan.peer_build) and the session state, and writes a full frame plus a crop of the
## strip enlarged 4x so the pixels can be read without trusting the label's own report.

var role := ""
var scene: Node
var game := "yugi"
var _out := "/tmp/ps"
var _strip_logged := false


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
	var codefile := _arg("codefile", "/tmp/ps-room.txt")
	game = _arg("game", "yugi")
	var data := _arg("data", "")
	var seconds := float(_arg("seconds", "16"))
	_out = _arg("out", _out)
	DirAccess.make_dir_recursive_absolute(_out)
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
	_log("lan state=%d players=%d is_host=%s err=%s peer_build=\"%s\"" % [Lan.state, Lan.players(),
		str(Lan.is_host), Lan.status_error, _peer()])
	if Lan.state != Lan.State.CONNECTED:
		print("STRIP role=%s joined=0 err=%s" % [role, Lan.status_error])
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
	var path := "res://scenes/duel/normal_duel.gd" if game != "joey" else "res://scenes/duel/joey_native_normal.gd"
	scene = load(path).new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	Game._screen = scene
	_log("scene started %s" % path)
	var start := Time.get_ticks_msec()
	var next_tick := 0.0
	while true:
		await get_tree().create_timer(0.25, true, false, true).timeout
		var el := float(Time.get_ticks_msec() - start) / 1000.0
		if el >= next_tick:
			next_tick += 4.0
			_log("t=%.0f state=%d peer_build=\"%s\" label=%s" % [el, Lan.state, _peer(),
				_label_state()])
		if not _strip_logged and el >= 6.0:
			_strip_logged = true
			await _measure()
		if el >= seconds:
			break
	get_tree().quit(0)


## Lan.peer_build only exists in a build that carries the field; an older build returns null here
## and the rig must still run against it, because that IS the arm.
func _peer() -> String:
	var value: Variant = Lan.get("peer_build")
	return value if value is String else ""


func _label_state() -> String:
	if scene == null:
		return "no-scene"
	var label: Label = scene.get("_peer_build")
	if label == null:
		return "no-label"
	return "visible=%s text=\"%s\"" % [str(label.is_visible_in_tree()), label.text]


func _measure() -> void:
	var label: Label = scene.get("_peer_build") if scene != null else null
	print("STRIP role=%s game=%s peer_build=\"%s\" local=\"%s\" label_visible=%s label_text=\"%s\" lan_state=%d players=%d" % [
		role, game, _peer(), scene.get("_peer_local_stamp") if scene != null else "",
		str(label != null and label.is_visible_in_tree()), label.text if label != null else "<none>",
		Lan.state, Lan.players()])
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(_out.path_join("%s_full.png" % role))
	if label != null:
		# The label's own rect, in the canvas space the game lays out in, scaled to the pixels of
		# the frame that was just read.
		var canvas: Vector2 = get_viewport().get_visible_rect().size
		var scale: float = float(img.get_width()) / canvas.x
		var r: Rect2 = label.get_global_rect().grow(6.0)
		var px := Rect2i(Vector2i(r.position * scale), Vector2i(r.size * scale))
		px = px.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		if px.size.x > 0 and px.size.y > 0:
			var crop: Image = img.get_region(px)
			crop.resize(px.size.x * 4, px.size.y * 4, Image.INTERPOLATE_NEAREST)
			crop.save_png(_out.path_join("%s_strip.png" % role))
			print("STRIP_CROP role=%s rect=%s px=%s" % [role, str(r), str(px)])
