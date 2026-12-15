extends Node
## The Decline button a player actually presses, driven as a button: the hub's own invite panel while
## the hub is open. It must reach the ladder and show the step's text - the shipped build sent the
## decline and stopped, so the counter never moved and the warning never appeared (his report from his
## phone, 2026-12-14 21:22).
## This cell exists because the gate cell's control arm hands the seam `shown=true` itself: every arm
## proved the gate and none drove the button. A cell that calls the seam is not a cell that proves the
## feature.
## Run: godot --headless --path game res://tests/launcher/challenge_decline_button_cell.tscn

const LobbyStub := preload("res://tests/launcher/challenge_lobby_stub.gd")
const Hub := preload("res://scenes/launcher/online_hub.gd")

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""
var _saved_screen: Node = null
var _saved_focus := true
var _saved_session := false


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _step() -> int:
	return int(ChallengePenalty.load_state(int(Time.get_unix_time_from_system())).get("step", 0))


## Guarded, so a red arm prints its failures and a RESULT instead of dying on a null notice and hanging.
func _hide_notice() -> void:
	var panel: Variant = Online.get("_top_notice")
	if is_instance_valid(panel):
		panel.hide()


func _notice_text() -> String:
	var label: Variant = Online.get("_top_notice_label")
	var panel: Variant = Online.get("_top_notice")
	if not is_instance_valid(panel) or not panel.visible:
		return ""
	return str(label.text) if is_instance_valid(label) else ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_dir = Paths.save_dir
	_saved_screen = Game._screen
	_saved_focus = Online.app_focused
	_cell_dir = ProjectSettings.globalize_path("user://challenge_decline_button_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	Online.app_focused = true
	# The player this cell is about said yes to playing online; the gate now names that answer.
	Online.play_online_this_session = true
	Online.call("_build_global_invite_toast")

	# The state the hub is in when a challenge arrives while it is open: the hub open, its panel up, the
	# invite recorded, and the global toast already hidden by _on_duel_invite_received().
	var lobby: Node = LobbyStub.new()
	lobby.set("lobby_open", true)
	Game._screen = lobby
	var hub: CanvasLayer = Hub.new()
	hub.set("_invite_panel", PanelContainer.new())

	hub.set("_incoming_invite", {"from_id": "pid1", "from_name": "Sara", "room_code": "123456", "game_id": "yugi", "pool": "competitive"})
	Online.call("_show_global_invite_toast", "pid1", "Sara", "123456", "yugi", "competitive")
	Online.hide_global_invite_toast()
	_check("the toast's data is gone, exactly as the hub leaves it", Online.get("_global_invite_data").is_empty())
	_check("the hub is the online lobby here", Online.in_online_lobby())
	_check("the counter starts at zero", _step() == 0, str(_step()))

	hub.call("_on_decline_invite")
	_check("THE BUTTON MOVES THE COUNTER", _step() == 1, str(_step()))
	_check("THE WARNING APPEARS", _notice_text() == ChallengePenalty.MSG_FIRST_DECLINE, _notice_text())

	# The second press is the next rung, not the same warning again.
	_hide_notice()
	hub.set("_incoming_invite", {"from_id": "pid2", "from_name": "Omar", "room_code": "654321", "game_id": "yugi", "pool": "competitive"})
	hub.call("_on_decline_invite")
	_check("the second decline reaches step two", _step() == 2, str(_step()))
	_check("and it says the ban, not the warning", _notice_text() == ChallengePenalty.MSG_SECOND_DECLINE, _notice_text())

	# A prompt he never saw still cannot move it: the same button with nothing recorded is not a decline.
	_hide_notice()
	var before: int = _step()
	hub.call("_on_decline_invite")
	_check("a press with no invite on screen moves nothing", _step() == before, str(_step()))

	hub.queue_free()
	Game._screen = _saved_screen
	Online.app_focused = _saved_focus
	Paths.save_dir = _saved_dir
	Online.play_online_this_session = _saved_session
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
