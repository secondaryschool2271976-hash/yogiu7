extends Node
## Cell: a Joey ONLINE (LAN) duel with one quick-message bubble frame absent from the pack.
##
## SITE UNDER TEST: scenes/duel/joey_native_quick_messages.gd `_draw()` - the guard
## `if tex == null or tail == null: continue` sits before `tex.get_width()`, `tail.get_width()`,
## `tex.get_height()` and `tail.get_height()` (22dab6e3).
##
## WHY THIS ARM NEEDS TWO PROCESSES: joey_native_normal.gd:37-40 only builds
## `adapter.quick_messages` when `_lan`, so the layer exists only in an online duel. One relay on
## 8111, one host, one guest; the host writes the room code to --codefile and the guest reads it.
##
## WHAT IS REAL AND WHAT IS DRIVEN: the two clients, the relay, the duel, the layer and the pack are
## all real. The bubble is triggered by this cell calling show_message() on the real layer rather
## than by a peer's quick-message packet; the draw path it exercises is the same one that packet
## takes (joey_native_normal.gd:169 calls the same function).
##
## FRAMES, and one entry is not enough: popup.txt entries 0-2 are the three bubble heights
## (fuki/tutorial_win0s.yga, win0.yga, win0b.yga -> .webp) and 8/9 are the tails. `_layout_message`
## PICKS the entry from the text height - measured `_bubble=[2, 0]` for the message this cell sends -
## so a variant that removes only entry 0 leaves the drawn entry present and reaches nothing. The
## variant this arm ran on removes entries 0, 1 and 2 (/tmp/pdata_arm2b).
##
## READINGS on that variant, both clients, 42 draws each:
##   guard in (22dab6e3)   0 null-call errors, 0 SCRIPT ERROR, "Recurso no encontrado" for win0s
##                         (from _ready's label width) and win0b (from _draw's own lookup)
##   guard removed         44 null-call errors "Cannot call method 'get_width' on a null value" at
##                         _draw :75, the tail position expression that reads tex.get_width()
##   picture               with the frames absent NOTHING renders - no bubble, no tail, and no text
##                         either, because _ready only sets the label width inside `if bubble_w > 0`,
##                         so the label keeps width 0. Absent, not a fragment.
##
## ARGUMENTS
##   --role=host|guest --data=DIR --relay=ws://127.0.0.1:8111 --codefile=/tmp/joeyqm-room.txt
##   --frames=N (default 900) --shots=DIR --control=1 (deref the absent frame unguarded)
##
## TRAPS
##   - Both processes must start inside ONE shell call; a backgrounded process dies with the call.
##   - No --headless: the point is pixels, so run under xvfb.
##   - Kill the relay with pkill -f '^node /tmp/relay' - a bare `pkill -f relay.js` kills the shell.
##   - The first Godot launch after a kill can print only the banner and hang; re-run it.
##
##   node /tmp/relay/relay.js & sleep 1
##   xvfb-run -a godot --path game res://tests/joey_quick_msg_missing_cell.tscn -- --role=host ... &
##   sleep 8
##   xvfb-run -a godot --path game res://tests/joey_quick_msg_missing_cell.tscn -- --role=guest ...

const FRAME_REL := "joey/tutorial/fuki/tutorial_win0s.yga"
const MSG_ID := 10

var role := "host"
var shots := ""
var frames := 900
var control := false
var _fails := 0
var _draws := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot: ", name)


func _ready() -> void:
	role = _arg("role", "host")
	shots = _arg("shots")
	frames = int(_arg("frames", "900"))
	control = _arg("control", "0") == "1"
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	var relay := _arg("relay", "ws://127.0.0.1:8111")
	var codefile := _arg("codefile", "/tmp/joeyqm-room.txt")
	var data := _arg("data")
	if data != "":
		Paths.data_dir = data
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", "joey", "competitive")
		print("HOST err=%d" % err)
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		if f != null:
			f.store_string(Lan.room_code)
			f.close()
		print("ROOM %s" % Lan.room_code)
	else:
		var t0 := Time.get_ticks_msec()
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().create_timer(0.2).timeout
		var code := FileAccess.get_file_as_string(codefile).strip_edges()
		var err: int = Lan.join_online(relay, code, "Guest", "joey", "competitive")
		print("JOIN %s err=%d" % [code, err])
	var t1 := Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and not Lan.terminated and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	print("LAN state=%d players=%d remote=%s" % [Lan.state, Lan.players(), Lan.remote_name])
	if Lan.state != Lan.State.CONNECTED:
		_check(false, "the two clients paired on the relay")
		_finish()
		return
	_check(true, "the two clients paired on the relay")
	var deck := {"main": PackedInt32Array(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	for i in 40:
		deck["main"].append(2521 + (i % 2))
	Game.lan_local_deck = deck
	Game.lan_rival_deck = deck
	Game.lan_seed = 1234
	Game.duel_mode = 3
	Game.current_game = "joey"
	var scene: Node = load("res://scenes/duel/joey_native_normal.gd").new(-1)
	get_tree().root.add_child(scene)
	var qm: Node = null
	var n := 0
	while n < frames and qm == null:
		await get_tree().process_frame
		n += 1
		var adapter: Object = scene.get("_duel")
		if adapter != null and adapter.get("quick_messages") != null:
			qm = adapter.get("quick_messages")
	print("QUICK_LAYER up=%s at frame=%d lan=%s" % [str(qm != null), n, str(scene.get("_lan"))])
	_check(qm != null, "the quick-message layer exists (it is built only when _lan)")
	if qm == null:
		_finish()
		return
	qm.connect("draw", func() -> void: _draws += 1)
	print("FRAME %s present=%s" % [FRAME_REL, str(Assets.exists(FRAME_REL))])
	_check(not Assets.exists(FRAME_REL), "the bubble frame is absent from this pack")
	# Keep a message on screen across the window: 32 ticks is shorter than the draw window.
	for round in 6:
		qm.call("show_message", 0, MSG_ID, "Host")
		await _frames(6)
	print("TIMERS %s bubble=%s top=%s draws=%d" % [str(qm.get("timers")), str(qm.get("_bubble")), str(qm.get("_top")), _draws])
	_check(qm.get("timers") != [0, 0], "a message is on screen in this window")
	_check(_draws > 0, "the bubble layer redrew during the window")
	await _shot("quickmsg_missing")
	if control:
		print("CONTROL begin: the same absent frame dereferenced with no guard")
		var w := _deref_probe()
		print("CONTROL end width=%d" % w)
		await _frames(2)
	_finish()


## Kept out of _run on purpose: the engine aborts the function that makes the null call.
func _deref_probe() -> int:
	var probe: Texture2D = Assets.texture(FRAME_REL)
	return probe.get_width()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
