extends Node
## The relay's answer is the record when the relay backend is in charge, and the local ladder steps
## aside for it. Both directions are driven here: a relay that reports a ban makes the client refuse,
## a relay that reports nothing leaves nobody banned, and a ban that has run out stops refusing with no
## message and no round trip at all.
## Run: godot --headless --path game res://tests/launcher/challenge_remote_backend_cell.tscn

const LobbyStub := preload("res://tests/launcher/challenge_lobby_stub.gd")

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""
var _saved_screen: Node = null
var _saved_focus := true
var _saved_session := false
var _invites := 0


class Recording extends ChallengePenalty.Backend:
	## Counts what the seam is handed, so the room code and the order of the gate can be asserted
	## without a socket.
	var codes: Array[String] = []

	func note_decline(_now: int, room_code := "") -> Dictionary:
		codes.append(room_code)
		return {"step": 1, "text": "recorded"}


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _on_invite(_a: String, _b: String, _c: String, _d: String, _e: String) -> void:
	_invites += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_dir = Paths.save_dir
	_saved_screen = Game._screen
	_saved_focus = Online.app_focused
	_saved_session = Online.play_online_this_session
	_cell_dir = ProjectSettings.globalize_path("user://challenge_remote_backend_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	Online.play_online_this_session = true
	Online.app_focused = true
	var lobby: Node = LobbyStub.new()
	lobby.set("lobby_open", true)
	Game._screen = lobby

	var now := int(Time.get_unix_time_from_system())

	# A local record that says step 2 with a live ban. In relay mode it must not be consulted.
	ChallengePenalty.set_backend_for_tests(ChallengePenalty.LocalBackend.new())
	ChallengePenalty.backend().note_decline(now - 10, "")
	var local_step := int(ChallengePenalty.backend().verdict(now).get("step", 0))
	_check("the local record really does hold a step to be ignored", local_step >= 1, str(local_step))

	# The relay is in charge now.
	var remote: ChallengePenalty.Backend = ChallengePenalty.RemoteBackend.new()
	ChallengePenalty.set_backend_for_tests(remote)
	var quiet: Dictionary = Online.challenge_verdict()
	_check("a relay that has said nothing leaves nobody banned", not bool(quiet.get("banned", true)), str(quiet))
	_check("and the local record is not consulted at all", int(quiet.get("step", -1)) == 0, str(quiet))

	# The relay reports a ban.
	remote.on_relay_state({"counted": true, "step": 2, "banUntil": now + 900})
	var banned: Dictionary = Online.challenge_verdict()
	_check("the relay's ban is in force", bool(banned.get("banned", false)), str(banned))
	_check("with the step the relay named", int(banned.get("step", 0)) == 2, str(banned))
	_check("a banned player cannot send a challenge", Online.challenge_player("peer-1") == ERR_BUSY)

	# An incoming challenge is refused before he ever sees it.
	Online.duel_invite_received.connect(_on_invite)
	Online.hide_global_invite_toast()
	Online._on_ws_message(JSON.stringify({
		"type": "duel_invite", "fromId": "peer-1", "fromName": "Peer",
		"roomCode": "123456", "game": "yugi", "pool": "competitive"
	}))
	_check("a banned player is not shown the challenge", Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	_check("and no invite signal fires", _invites == 0, str(_invites))
	Online.duel_invite_received.disconnect(_on_invite)

	# Expiry: the ban ends by the clock, with nothing sent.
	remote.on_relay_state({"counted": true, "step": 3, "banUntil": now + 60})
	_check("the ban is on until its time", bool(Online.challenge_verdict().get("banned", false)))
	_check("the same cached ban stops refusing once its time has passed",
			not bool(ChallengePenalty.backend().verdict(now + 61).get("banned", true)))
	_check("and it needed no message to do it", int(ChallengePenalty.backend().verdict(now + 61).get("step", 0)) == 3)

	# The sending half: the counted decline hands the room code to the seam, and only a counted one does.
	_check("the client can send the counted decline", Online.has_method("send_challenge_decline"))
	_check("and there is no socket in this cell, so the send itself is a guarded no-op", Online._ws == null)
	Online.send_challenge_decline("123456")
	var recorder := Recording.new()
	ChallengePenalty.set_backend_for_tests(recorder)
	var out: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true, "ABC123")
	_check("a counted decline reaches the backend", recorder.codes.size() == 1, str(recorder.codes))
	_check("with the room code it was declining", recorder.codes.size() == 1 and recorder.codes[0] == "ABC123", str(recorder.codes))
	_check("and the backend's answer is what the caller gets", int(out.get("step", 0)) == 1, str(out))
	var before: int = recorder.codes.size()
	# A prompt that ran out while he was looking at it counts by the owner's decision on 2026-12-15, so it
	# reaches the backend exactly like a press does. A prompt he never saw still does not.
	Online.note_challenge_decline(ChallengePenalty.REASON_EXPIRED, true, "ABC123")
	_check("a timed-out prompt reaches the backend too", recorder.codes.size() == before + 1, str(recorder.codes))
	var after_expired: int = recorder.codes.size()
	Online.note_challenge_decline(ChallengePenalty.REASON_EXPIRED, false, "ABC123")
	_check("an expired prompt he never saw does not reach it", recorder.codes.size() == after_expired, str(recorder.codes))

	# Back to the relay backend for the last two.
	ChallengePenalty.set_backend_for_tests(remote)
	remote.on_relay_state({"counted": true, "step": 1, "banUntil": 0})
	var after: Dictionary = Online.challenge_verdict()
	_check("the relay's warning clears the ban", not bool(after.get("banned", true)), str(after))
	_check("and the step is the one the relay named", int(after.get("step", 0)) == 1, str(after))

	ChallengePenalty.reset_backend()
	Game._screen = _saved_screen
	Online.app_focused = _saved_focus
	Online.play_online_this_session = _saved_session
	Paths.save_dir = _saved_dir
	_remove_dir(_cell_dir)
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _remove_dir(dir_path: String) -> void:
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name: String = d.get_next()
	while name != "":
		if not d.current_is_dir():
			d.remove(name)
		name = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(dir_path)
