extends Node
## An opted-out session refuses a valid incoming duel invite and emits no invite signal.
## Run: godot --headless --path game res://tests/launcher/online_challenge_optout_test.tscn

var _failures := 0
var _invite_emissions := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _on_invite_received(_from_id: String, _from_name: String, _room_code: String, _game_id: String, _pool: String) -> void:
	_invite_emissions += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Online.play_online_this_session = false
	Online.duel_invite_received.connect(_on_invite_received)
	Online._on_ws_message(JSON.stringify({
		"type": "duel_invite",
		"fromId": "test-peer",
		"fromName": "Test Duelist",
		"roomCode": "123456",
		"game": "yugi",
		"pool": "competitive"
	}))
	_check("valid incoming challenge is not emitted while opted out", _invite_emissions == 0, str(_invite_emissions))
	_check("opt-out session answer remains false", Online.play_online_this_session == false, str(Online.play_online_this_session))
	_check("no invite toast is populated", Online._global_invite_data.is_empty(), str(Online._global_invite_data))
	Online.duel_invite_received.disconnect(_on_invite_received)
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
