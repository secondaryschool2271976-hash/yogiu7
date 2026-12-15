extends Node
## A challenge whose prompt runs out while the player is looking at it now counts on the ladder.
##
## THE OWNER'S DECISION, 2026-12-15, reversing his own of 2026-12-14: the timeout counts, because he
## removed the "does not count" line from the notification text and confirmed it twice. The pocket case
## that made him reject the timeout the first time is still excluded - by the focus test, not by the
## reason: a prompt cannot run out for a phone he is not looking at, and a backgrounded app answers
## `focused` false.
##
## RED BEFORE THE GATE CHANGE, GREEN AFTER. On the tree before core/challenge_penalty.gd:63-64 dropped
## the REASON_EXPIRED rejection, the first row fails and the wiring rows read step 0.
## Run: godot --headless --path game res://tests/launcher/challenge_expired_counts_cell.tscn

const LobbyStub := preload("res://tests/launcher/challenge_lobby_stub.gd")

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""
var _saved_screen: Node = null
var _saved_focus := true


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
	_cell_dir = ProjectSettings.globalize_path("user://challenge_expired_counts_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir

	# The gate, row by row. The first row is the change; the three after it are what the change must NOT
	# do - each of them is the case the owner already said must not count.
	_check("EXPIRED WHILE HE WAS LOOKING AT IT: the gate counts",
			ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPIRED, true, false, true, true))
	_check("EXPIRED WITH NO PROMPT ON SCREEN: the gate still refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPIRED, true, false, true, false))
	_check("POCKETED, the app not focused: the gate still refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPIRED, false, false, true, true))
	_check("OUTSIDE THE ONLINE SECTION: the gate still refuses",
			not ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPIRED, true, false, false, true))
	_check("CONTROL: an explicit decline still counts",
			ChallengePenalty.counts_as_decline(ChallengePenalty.REASON_EXPLICIT, true, false, true, true))

	# Through the real wiring: a live toast, the online section open, the app focused, then the exact
	# call the countdown makes when it reaches zero.
	var lobby: Node = LobbyStub.new()
	lobby.set("lobby_open", true)
	Game._screen = lobby
	Online.app_focused = true
	Online.play_online_this_session = true
	Online._build_global_invite_toast()
	Online._show_global_invite_toast("peer-9", "Peer Nine", "654321", "yugi", "competitive")
	_check("the toast is on screen", Online._global_invite_panel.visible)

	var out: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPIRED, true)
	_check("EXPIRED, LOOKING AT IT: the wiring reaches the ladder", int(out.get("step", 0)) == 1, str(out))
	_check("EXPIRED, LOOKING AT IT: the counter is now one", _step() == 1, str(_step()))
	_check("EXPIRED, LOOKING AT IT: it shows the first-decline text",
			str(out.get("text", "")) == ChallengePenalty.MSG_FIRST_DECLINE, str(out.get("text", "")))

	# The same call with the app in the background, which is the pocket case, must not move it further.
	Online.app_focused = false
	var dark: Dictionary = Online.note_challenge_decline(ChallengePenalty.REASON_EXPIRED, true)
	_check("EXPIRED IN THE BACKGROUND: the wiring reaches no step", dark.is_empty(), str(dark))
	_check("EXPIRED IN THE BACKGROUND: the counter stays at one", _step() == 1, str(_step()))

	Game._screen = _saved_screen
	Online.app_focused = _saved_focus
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
