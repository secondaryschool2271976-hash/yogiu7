extends Node
## Real-UI test for the Joey online room password gate (dev tool, tests/ is not in the APK).
##   xvfb-run -a godot --path game res://tests/online_room_gate_test.tscn -- --data=DIR --relay=ws://127.0.0.1:8099 \
##       --shots=/tmp/gate_shots --mode=gate|guest --codefile=/tmp/room.txt
## DIR only needs inventory.json: {"games":{"yugi":{},"kaiba":{},"joey":{}}}.
## It drives the real OnlineHub with real mouse and key events and prints one GATE line per check.
## --mode=gate : wrong, empty, cancel, right password on Joey; then Yugi with no prompt. Writes the Joey room code.
## --joey_only=SECONDS keeps the Joey room open that long and skips the Yugi step (for the guest run).
## --mode=guest: joins that Joey room. Wrong/empty/cancel are refused, the right password connects, and
## the duel start does not ask again. --via=invite does the same through the invite accept path.

## Pinned literals. The test must not read these from the code under test: a mutation that changes the
## password or a message would otherwise change the expectation with it and stay green.
const PIN_PASSWORD := "abdo2271"
const PIN_HOST_REFUSED := "Wrong password. The room was not opened."
const PIN_HOST_CANCELLED := "The room was not opened."
const PIN_JOIN_REFUSED := "Wrong password. You did not join the room."
const PIN_JOIN_CANCELLED := "You did not join the room."
## A run that executes fewer checks than this is a failure (an early return must not look green).
const MIN_CHECKS_GATE := 39
const MIN_CHECKS_GUEST := 36

var hub: CanvasLayer
var fails := 0
var checks := 0
var shots := "/tmp/gate_shots"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("GATE %s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shots, name])
	print("GATE shot %s" % name)


func _click(c: Control) -> void:
	var n: Node = c.get_parent()
	while n != null:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(c)
			break
		n = n.get_parent()
	await _frames(3)
	var pos: Vector2 = get_viewport().get_final_transform() * c.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(e)
		await _frames(2)


func _type(text: String) -> void:
	for ch in text:
		for pressed in [true, false]:
			var k := InputEventKey.new()
			k.pressed = pressed
			k.keycode = ch.unicode_at(0) as Key
			k.unicode = ch.unicode_at(0)
			Input.parse_input_event(k)
			await _frames(1)


func _prompt() -> Node:
	return hub.get_node_or_null(OnlineRoomGate.PROMPT_NAME)


func _status() -> String:
	return hub._hub_status_label.text


func _fresh_lobby(game: String) -> void:
	Lan.close()
	await _frames(5)
	hub.open_hub("duel", game)
	await _frames(10)


func _state() -> String:
	return "lan_state=%s lan_room_code='%s' host_btn_disabled=%s hosting=%s" % [
		Lan.State.keys()[Lan.state], Lan.room_code, hub._duel_host_btn.disabled, hub._duel_hosting]


func _attempt(label: String, password: String, click_cancel := false) -> void:
	await _fresh_lobby("joey")
	await _click(hub._duel_host_btn)
	var p: Node = _prompt()
	_check("%s prompt_shown" % label, p != null)
	if p == null:
		return
	var field: LineEdit = p.find_child("PasswordField", true, false)
	_check("%s field_is_secret" % label, field.secret)
	await _frames(3)
	if click_cancel:
		await _shot("%s_prompt" % label)
		await _click(p.find_child("CancelButton", true, false))
	else:
		await _click(field)
		await _type(password)
		_check("%s typed_text_reached_field" % label, field.text == password, "len=%d want=%d" % [field.text.length(), password.length()])
		await _shot("%s_prompt_typed" % label)
		await _click(p.find_child("OkButton", true, false))
	await _frames(20)
	await _shot("%s_after" % label)


func _run() -> void:
	shots = _arg("shots", "/tmp/gate_shots")
	DirAccess.make_dir_recursive_absolute(shots)
	Paths.data_dir = _arg("data")
	Online.server_url = _arg("relay", "ws://127.0.0.1:8099")
	Online.token = "test"
	Online.player_id = "TESTER"
	Online.display_name = "Tester"
	Assets.set_language("e")
	var scr: Script = load("res://scenes/launcher/online_hub.gd")
	hub = scr.new()
	add_child(hub)
	await _frames(5)
	if _arg("mode", "gate") == "guest":
		await _guest()
	elif _arg("mode", "gate") == "ip":
		await _ip_modes()
	elif _arg("mode", "gate") == "mm":
		await _mm_modes()
	elif _arg("mode", "gate") == "default":
		await _default_modes()
	else:
		await _gate()
	var need: int = MIN_CHECKS_GUEST if _arg("mode", "gate") == "guest" else (MIN_CHECKS_GATE if _arg("mode", "gate") == "gate" else (12 if _arg("mode", "gate") == "ip" else (10 if _arg("mode", "gate") == "mm" else 3)))
	if checks < need:
		fails += 1
		print("GATE FAIL too_few_checks ran=%d need=%d" % [checks, need])
	print("GATE DONE fails=%d checks=%d" % [fails, checks])
	get_tree().quit(1 if fails > 0 else 0)


func _refused(label: String, want: String = PIN_HOST_REFUSED) -> void:
	var no_room: bool = Lan.state == Lan.State.IDLE or Lan.state == Lan.State.CLOSED
	_check("%s no_room_created" % label, no_room and Lan.room_code == "" and not hub._duel_hosting, _state())
	_check("%s lobby_not_half_open" % label, not hub._duel_host_btn.disabled and not hub._duel_cancel_host_btn.visible, _state())
	_check("%s prompt_closed" % label, _prompt() == null)
	_check("%s plain_message" % label, _status() == want, "status='%s' want='%s'" % [_status(), want])
	_check("%s still_in_hub" % label, hub._hub_panel.visible)


func _gate() -> void:
	await _attempt("wrong", "nope")
	_refused("wrong")
	await _attempt("wrong_prefix", "abdo227")
	_refused("wrong_prefix")
	await _attempt("empty", "")
	_refused("empty")
	await _attempt("cancel", "", true)
	_refused("cancel", PIN_HOST_CANCELLED)
	_check("password_const_pinned", OnlineRoomGate.JOEY_ROOM_PASSWORD == PIN_PASSWORD, "const='%s'" % OnlineRoomGate.JOEY_ROOM_PASSWORD)
	await _attempt("right", PIN_PASSWORD)
	_check("right prompt_closed", _prompt() == null)
	var t0: int = Time.get_ticks_msec()
	while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 8000:
		await _frames(5)
	_check("right room_opened", Lan.state == Lan.State.HOSTING and Lan.room_code != "", _state())
	await _frames(5)
	await _shot("right_room_open")
	var code_file: String = _arg("codefile")
	if code_file != "" and Lan.room_code != "":
		var f := FileAccess.open(code_file, FileAccess.WRITE)
		f.store_string(Lan.room_code)
		f.close()
	if _arg("joey_only") != "":
		# Keep the Joey room open for the guest run.
		await get_tree().create_timer(float(_arg("joey_only"))).timeout
		return
	# Yugi online: no prompt at all, the host goes straight through.
	await _fresh_lobby("yugi")
	await _click(hub._duel_host_btn)
	_check("yugi no_prompt", _prompt() == null)
	t0 = Time.get_ticks_msec()
	while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 8000:
		await _frames(5)
	_check("yugi room_opened", Lan.state == Lan.State.HOSTING and Lan.room_code != "", _state())
	await _shot("yugi_room_open")
	if _arg("hold") != "":
		await get_tree().create_timer(float(_arg("hold"))).timeout


var launches: Array = []


func _join_attempt(label: String, code: String, password: String, click_cancel := false, via_invite := false) -> void:
	await _fresh_lobby("joey")
	hub._duel_join_input.text = code
	if via_invite:
		hub._incoming_invite = {"from_id": "HOSTID", "from_name": "Host", "room_code": code, "game_id": "joey", "pool": "competitive"}
		hub._invite_panel.show()
		hub._on_accept_invite()
		await _frames(5)
	else:
		await _click(hub._duel_join_btn)
	var p: Node = _prompt()
	_check("%s prompt_shown" % label, p != null)
	if p == null:
		return
	var field: LineEdit = p.find_child("PasswordField", true, false)
	_check("%s field_is_secret" % label, field.secret)
	_check("%s asked_on_entering_room" % label, Lan.state != Lan.State.CONNECTED and Lan.state != Lan.State.JOINING, _state())
	if click_cancel:
		await _shot("%s_prompt" % label)
		await _click(p.find_child("CancelButton", true, false))
	else:
		await _click(field)
		await _type(password)
		_check("%s typed_text_reached_field" % label, field.text == password, "len=%d want=%d" % [field.text.length(), password.length()])
		await _shot("%s_prompt_typed" % label)
		await _click(p.find_child("OkButton", true, false))
	await _frames(20)
	await _shot("%s_after" % label)


func _join_refused(label: String, code: String, via_invite := false) -> void:
	await _frames(40)
	_check("%s not_connected" % label, Lan.state != Lan.State.CONNECTED and Lan.players() < 2, _state())
	_check("%s no_join_started" % label, Lan.state != Lan.State.JOINING and not hub._duel_joining, _state())
	_check("%s prompt_closed" % label, _prompt() == null)
	var want: String = PIN_JOIN_CANCELLED if label.ends_with("cancel") else PIN_JOIN_REFUSED
	_check("%s plain_message" % label, _status() == want, "status='%s' want='%s'" % [_status(), want])
	_check("%s code_field_usable" % label, hub._duel_join_input.editable and (via_invite or hub._duel_join_input.text == code) and not hub._duel_join_btn.disabled, "text='%s'" % hub._duel_join_input.text)
	_check("%s no_launch" % label, launches.is_empty())


func _guest() -> void:
	hub.launch_online_duel.connect(func(g: String) -> void:
		launches.append(g)
		print("GATE launch_online_duel(%s) prompt_open=%s ask_count=%d" % [g, _prompt() != null, OnlineRoomGate.ask_count]))
	var code: String = FileAccess.get_file_as_string(_arg("codefile")).strip_edges()
	var via_invite: bool = _arg("via") == "invite"
	var tag: String = "invite_" if via_invite else "join_"
	await _join_attempt(tag + "wrong", code, "nope", false, via_invite)
	await _join_refused(tag + "wrong", code, via_invite)
	await _join_attempt(tag + "empty", code, "", false, via_invite)
	await _join_refused(tag + "empty", code, via_invite)
	await _join_attempt(tag + "cancel", code, "", true, via_invite)
	await _join_refused(tag + "cancel", code, via_invite)
	var before: int = OnlineRoomGate.ask_count
	await _join_attempt(tag + "right", code, PIN_PASSWORD, false, via_invite)
	var t0: int = Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and Time.get_ticks_msec() - t0 < 8000:
		await _frames(5)
	_check(tag + "right connected_2_players", Lan.state == Lan.State.CONNECTED and Lan.players() == 2, "code=%s %s" % [code, _state()])
	await _shot(tag + "right_connected")
	# Duel start: hub emits launch_online_duel once both are in. No second prompt.
	t0 = Time.get_ticks_msec()
	while launches.is_empty() and Time.get_ticks_msec() - t0 < 8000:
		await _frames(5)
	_check(tag + "right duel_start_signal", launches.size() == 1, "launches=%s" % str(launches))
	_check(tag + "right not_asked_again", OnlineRoomGate.ask_count == before + 1 and _prompt() == null, "ask_count=%d (was %d before this join)" % [OnlineRoomGate.ask_count, before])


## Join by IP on the Joey tab: wrong, empty and cancel never reach Lan.join; the right password does.
func _ip_attempt(label: String, password: String, click_cancel := false) -> void:
	await _fresh_lobby("joey")
	hub._duel_ip_input.text = "127.0.0.1:9"
	await _click(hub._duel_ip_btn)
	var p: Node = _prompt()
	_check("%s ip_prompt_shown" % label, p != null)
	if p == null:
		_check("%s ip_no_join_started" % label, Lan.state == Lan.State.IDLE or Lan.state == Lan.State.CLOSED, "lan_state=%s" % Lan.State.keys()[Lan.state])
		return
	if click_cancel:
		await _click(p.find_child("CancelButton", true, false))
	else:
		var field: LineEdit = p.find_child("PasswordField", true, false)
		await _click(field)
		await _type(password)
		await _click(p.find_child("OkButton", true, false))
	await _frames(20)
	var joined: bool = hub._duel_joining or not (Lan.state == Lan.State.IDLE or Lan.state == Lan.State.CLOSED)
	if password == PIN_PASSWORD and not click_cancel:
		_check("%s ip_join_started" % label, joined, "joining=%s lan_state=%s" % [hub._duel_joining, Lan.State.keys()[Lan.state]])
	else:
		_check("%s ip_no_join_started" % label, not joined, "joining=%s lan_state=%s" % [hub._duel_joining, Lan.State.keys()[Lan.state]])
		_check("%s ip_message" % label, _status() == (PIN_JOIN_CANCELLED if click_cancel else PIN_JOIN_REFUSED), "status='%s'" % _status())


func _ip_modes() -> void:
	await _ip_attempt("ip_wrong", "nope")
	await _ip_attempt("ip_empty", "")
	await _ip_attempt("ip_cancel", "", true)
	await _ip_attempt("ip_right", PIN_PASSWORD)
	# Yugi: no prompt on the IP path.
	await _fresh_lobby("yugi")
	hub._duel_ip_input.text = "127.0.0.1:9"
	await _click(hub._duel_ip_btn)
	_check("ip_yugi no_prompt", _prompt() == null)


## Random matchmaking. The test relay session is not authed, so start_matchmaking returns false and the hub shows
## err_net: that status is how "the queue request was reached" shows. A refused/cancelled gate never reaches it.
func _mm_attempt(label: String, password: String, click_cancel := false) -> void:
	await _fresh_lobby("joey")
	await _click(hub._matchmaking_btn)
	var p: Node = _prompt()
	_check("%s mm_prompt_shown" % label, p != null)
	if p == null:
		_check("%s mm_not_queued" % label, _status() != hub._t("err_net") and not hub._matchmaking, "status='%s'" % _status())
		return
	if click_cancel:
		await _click(p.find_child("CancelButton", true, false))
	else:
		var field: LineEdit = p.find_child("PasswordField", true, false)
		await _click(field)
		await _type(password)
		await _click(p.find_child("OkButton", true, false))
	await _frames(20)
	var reached: bool = _status() == hub._t("err_net")
	if password == PIN_PASSWORD and not click_cancel:
		_check("%s mm_queue_requested" % label, reached, "status='%s'" % _status())
	else:
		_check("%s mm_not_queued" % label, not reached and not hub._matchmaking, "status='%s'" % _status())


func _mm_modes() -> void:
	await _mm_attempt("mm_wrong", "nope")
	await _mm_attempt("mm_empty", "")
	await _mm_attempt("mm_cancel", "", true)
	await _mm_attempt("mm_right", PIN_PASSWORD)
	await _fresh_lobby("yugi")
	await _click(hub._matchmaking_btn)
	_check("mm_yugi no_prompt", _prompt() == null)
	_check("mm_yugi queue_requested", _status() == hub._t("err_net"), "status='%s'" % _status())


## The hub opened with no game argument (Joey edition, only Joey installed): default is Joey and Create Room asks.
func _default_modes() -> void:
	Lan.close()
	await _frames(5)
	hub.open_hub("duel")
	await _frames(10)
	_check("default selected_game_is_joey", hub._selected_game == "joey", "selected='%s'" % hub._selected_game)
	await _click(hub._duel_host_btn)
	var p: Node = _prompt()
	_check("default create_room_asks", p != null)
	if p != null:
		await _click(p.find_child("CancelButton", true, false))
		await _frames(10)
	_check("default no_room_after_cancel", Lan.room_code == "" and not hub._duel_hosting, _state())
