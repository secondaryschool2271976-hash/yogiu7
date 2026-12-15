extends Node
## WHO A DECLINE COUNTS AGAINST, in the four cases the owner named on 2026-12-15.
##
## His rule: «طول ما انا في اللعبه وعمل نعم للعب اونلاين العقوبه تتحسب» - as long as he is in the game
## and has said yes to playing online, the penalty counts. Where he is in the game does not matter, so
## the gate stopped asking for the online section; and saying yes to online is now named in the gate
## instead of being left implicit.
##
## TWO OF THESE ROWS ARE NEW BEHAVIOUR and were RED before the change; the other two were green before
## and must stay green. Each row says which it is.
##
## Run: godot --headless --path game res://tests/launcher/challenge_penalty_scope_cell.tscn

const LobbyStub := preload("res://tests/launcher/challenge_lobby_stub.gd")

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""
var _saved_screen: Node = null
var _saved_focus := true
var _saved_online := false


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _step() -> int:
	return int(ChallengePenalty.load_state(int(Time.get_unix_time_from_system())).get("step", 0))


func _fresh() -> void:
	ChallengePenalty.backend().clear(int(Time.get_unix_time_from_system()))


func _screen(lobby_open: bool) -> void:
	var s: Node = LobbyStub.new()
	s.set("lobby_open", lobby_open)
	Game._screen = s


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_dir = Paths.save_dir
	_saved_screen = Game._screen
	_saved_focus = Online.app_focused
	_saved_online = Online.play_online_this_session
	_cell_dir = ProjectSettings.globalize_path("user://challenge_penalty_scope_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	Online._build_global_invite_toast()

	# --- the gate itself, where the section no longer appears at all -----------------------------
	_check("GATE: a decline with online on counts, section or no section",
			ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, true, true))
	_check("GATE: online off refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, false, true))
	_check("GATE: unfocused refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, false, false, true, true))

	# --- 1. NEW: outside the online section, focused, online on -> counts ------------------------
	_fresh()
	_screen(false)
	Online.app_focused = true
	Online.play_online_this_session = true
	_check("the stub screen really is outside the online section", not Online.in_online_lobby())
	var outside: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("NEW: a decline outside the online section counts", int(outside.get("step", 0)) == 1, str(outside))
	_check("NEW: the counter is one", _step() == 1, str(_step()))

	# --- 2. PRESERVED: the same decline with the app unfocused -> refuses -----------------------
	_fresh()
	_screen(false)
	Online.app_focused = false
	Online.play_online_this_session = true
	var pocket: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("PRESERVED: unfocused outside the section reaches no step", pocket.is_empty(), str(pocket))
	_check("PRESERVED: the counter stays at zero", _step() == 0, str(_step()))

	# --- 3. NEW: online off -> refuses, even with the prompt on screen and the app focused ------
	_fresh()
	_screen(true)
	Online.app_focused = true
	Online.play_online_this_session = false
	var offline: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("NEW: online off reaches no step", offline.is_empty(), str(offline))
	_check("NEW: the counter stays at zero", _step() == 0, str(_step()))

	# --- 4. PRESERVED: a normal decline inside the section -> counts, unchanged -----------------
	_fresh()
	_screen(true)
	Online.app_focused = true
	Online.play_online_this_session = true
	var inside: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("PRESERVED: a decline inside the section counts", int(inside.get("step", 0)) == 1, str(inside))
	_check("PRESERVED: it shows the first-decline text",
			str(inside.get("text", "")) == ChallengePenalty.MSG_FIRST_DECLINE, str(inside.get("text", "")))

	Game._screen = _saved_screen
	Online.app_focused = _saved_focus
	Online.play_online_this_session = _saved_online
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
