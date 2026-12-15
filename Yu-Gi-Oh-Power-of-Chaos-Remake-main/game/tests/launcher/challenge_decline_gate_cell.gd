extends Node
## A decline moves the counter only when it was his own: the prompt was on screen, he was looking at
## it, he was not in a match, and he was idle in the online lobby. Each of the three cases that must
## NOT move it is driven through the real Online.note_challenge_decline(), and the counter is read back
## from the record on disk rather than from anything the call returns.
## Run: godot --headless --path game res://tests/launcher/challenge_decline_gate_cell.tscn

const LobbyStub := preload("res://tests/launcher/challenge_lobby_stub.gd")
const DuelScreenStub := preload("res://tests/launcher/fixtures/duel_screen/normal_duel.gd")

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


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_saved_dir = Paths.save_dir
	_saved_screen = Game._screen
	_saved_focus = Online.app_focused
	_saved_session = Online.play_online_this_session
	_cell_dir = ProjectSettings.globalize_path("user://challenge_decline_gate_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	# The player this cell is about said yes to playing online; the gate now names that answer.
	Online.play_online_this_session = true

	# The gate itself. One row counts; every other row is a refusal made for him.
	_check("an explicit decline while idle in the lobby counts",
			ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, true, true))
	_check("MID-DUEL: the gate refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, true, true, true))
	_check("BACKGROUNDED: the gate refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, false, false, true, true))
	_check("EXPIRED UNSEEN: the gate refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPIRED, true, false, true, false))
	_check("a decline with no prompt shown does not count",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, true, false))
	_check("a decline with online off does not count",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, false, true))

	# Case 1, mid-duel, through the real wiring. The stub screen is a duel screen, so Game.is_in_match()
	# answers true and nothing else in the arm can save it: the stub even claims the lobby is open.
	Game._screen = DuelScreenStub.new()
	Online.app_focused = true
	_check("the duel stub really does put the player in a match", Game.is_in_match())
	var mid: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("MID-DUEL: the wiring reaches no step", mid.is_empty(), str(mid))
	_check("MID-DUEL: the counter stays at zero", _step() == 0, str(_step()))

	# Case 2, the app was backgrounded or the screen was locked.
	var lobby: Node = LobbyStub.new()
	lobby.set("lobby_open", true)
	Game._screen = lobby
	Online.app_focused = false
	var dark: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("BACKGROUNDED: the wiring reaches no step", dark.is_empty(), str(dark))
	_check("BACKGROUNDED: the counter stays at zero", _step() == 0, str(_step()))

	# Case 3, the prompt expired before he saw it. `false` is the fixture telling the truth: no prompt was
	# on screen in this arm. A prompt he did see and let run out is the counting case now, and it has its
	# own cell (challenge_expired_counts_cell).
	Online.app_focused = true
	var gone: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPIRED, false)
	_check("EXPIRED UNSEEN: the wiring reaches no step", gone.is_empty(), str(gone))
	_check("EXPIRED UNSEEN: the counter stays at zero", _step() == 0, str(_step()))

	# The control, through the same wiring with nothing in the way: this one must move it.
	var honest: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPLICIT, true)
	_check("CONTROL: an honest decline reaches the ladder", int(honest.get("step", 0)) == 1, str(honest))
	_check("CONTROL: the counter is now one", _step() == 1, str(_step()))
	_check("CONTROL: it shows the first-decline text", str(honest.get("text", "")) == ChallengePenalty.MSG_FIRST_DECLINE, str(honest.get("text", "")))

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
