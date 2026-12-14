extends Node
## The decline ladder: warning, then 15 minutes, then one hour, with his exact texts, a counter that
## returns to the first step after DECLINE_RESET_WINDOW_SEC, and a record that survives a restart.
## Run: godot --headless --path game res://tests/launcher/challenge_penalty_ladder_cell.tscn

var _failures := 0
var _saved_dir := ""
var _cell_dir := ""


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _wipe() -> void:
	ChallengePenalty.backend().clear(int(Time.get_unix_time_from_system()))


func _run() -> void:
	_saved_dir = Paths.save_dir
	_cell_dir = ProjectSettings.globalize_path("user://challenge_penalty_ladder_cell")
	DirAccess.make_dir_recursive_absolute(_cell_dir)
	Paths.save_dir = _cell_dir
	ChallengePenalty.reset_backend()

	var now := 1_800_000_000
	_check("the reset window is 24 hours", ChallengePenalty.DECLINE_RESET_WINDOW_SEC == 86400, str(ChallengePenalty.DECLINE_RESET_WINDOW_SEC))
	_check("nothing is recorded before the first decline", int(ChallengePenalty.load_state(now).get("step", -1)) == 0)
	_check("and nobody is banned", not bool(ChallengePenalty.backend().verdict(now).get("banned", true)))

	# Step 1: a warning, no ban.
	_wipe()
	var one: Dictionary = ChallengePenalty.backend().note_decline(now)
	_check("first decline is step 1", int(one.get("step", 0)) == 1, str(one))
	_check("first decline bans for nothing", int(one.get("ban_seconds", -1)) == 0, str(one))
	_check("first decline shows the warning text", str(one.get("text", "")) == ChallengePenalty.MSG_FIRST_DECLINE, str(one.get("text", "")))
	_check("the warning text is his first-decline wording", str(one.get("text", "")).begins_with("لقد رفضت التحدي"), str(one.get("text", "")))
	_check("step 1 is not a ban", not bool(ChallengePenalty.backend().verdict(now).get("banned", true)))

	# Step 2: fifteen minutes, and it blocks both directions.
	var two: Dictionary = ChallengePenalty.backend().note_decline(now + 60)
	_check("second decline is step 2", int(two.get("step", 0)) == 2, str(two))
	_check("second decline bans for 15 minutes", int(two.get("ban_seconds", 0)) == 900, str(two))
	_check("second decline shows his 15-minute text", str(two.get("text", "")) == ChallengePenalty.MSG_SECOND_DECLINE, str(two.get("text", "")))
	_check("the 15-minute text names the minutes", str(two.get("text", "")).contains("15 دقيقة"), str(two.get("text", "")))
	var v2: Dictionary = ChallengePenalty.backend().verdict(now + 120)
	_check("the 15-minute ban is live", bool(v2.get("banned", false)), str(v2))
	_check("with about 13 minutes left", int(v2.get("seconds_left", 0)) > 700 and int(v2.get("seconds_left", 0)) <= 900, str(v2))
	_check("the ban ends when its time is up", not bool(ChallengePenalty.backend().verdict(now + 60 + 900 + 1).get("banned", true)))

	# Step 3: one hour, and the ladder stops there.
	var three: Dictionary = ChallengePenalty.backend().note_decline(now + 120)
	_check("third decline is step 3", int(three.get("step", 0)) == 3, str(three))
	_check("third decline bans for one hour", int(three.get("ban_seconds", 0)) == 3600, str(three))
	_check("third decline shows his one-hour text", str(three.get("text", "")) == ChallengePenalty.MSG_THIRD_DECLINE, str(three.get("text", "")))
	var four: Dictionary = ChallengePenalty.backend().note_decline(now + 180)
	_check("a fourth decline stays at step 3", int(four.get("step", 0)) == 3, str(four))
	_check("a fourth decline is still one hour, not longer", int(four.get("ban_seconds", 0)) == 3600, str(four))

	# The record survives a restart: a fresh backend reads the same step off the disk.
	ChallengePenalty.reset_backend()
	_check("the record survives a new backend", int(ChallengePenalty.load_state(now + 200).get("step", 0)) == 3, str(ChallengePenalty.load_state(now + 200)))

	# The 24-hour reset, his instruction: a full window with no decline returns to the first step.
	var inside: int = now + 180 + ChallengePenalty.DECLINE_RESET_WINDOW_SEC - 1
	_check("one second short of the window is still step 3", int(ChallengePenalty.load_state(inside).get("step", 0)) == 3, str(ChallengePenalty.load_state(inside)))
	var after: int = now + 180 + ChallengePenalty.DECLINE_RESET_WINDOW_SEC + 1
	_check("a full window with no decline returns to zero", int(ChallengePenalty.load_state(after).get("step", 0)) == 0, str(ChallengePenalty.load_state(after)))
	_check("and the next decline is a warning again", int(ChallengePenalty.load_state(after).get("step", 0)) + 1 == 1)
	var fresh: Dictionary = ChallengePenalty.backend().note_decline(after)
	_check("after the window the ladder starts over at step 1", int(fresh.get("step", 0)) == 1, str(fresh))
	_check("after the window it is a warning, not a ban", int(fresh.get("ban_seconds", -1)) == 0, str(fresh))

	# The texts themselves, verbatim, including his spelling.
	_check("first text is his, word for word",
			ChallengePenalty.MSG_FIRST_DECLINE == "لقد رفضت التحدي مع انك وافقت على اللعب اونلاين هذا تحذير لك ان تتكررت فعلتك سيتم حظرك لمدة معينه من السيرفر",
			ChallengePenalty.MSG_FIRST_DECLINE)
	_check("second text is his, word for word",
			ChallengePenalty.MSG_SECOND_DECLINE == "لقد تم تحظيرك مسبقا لقد تم حظرك لمدة 15 دقيقة من السيرفر لا يمكنك ارسال التحديات او استقبالها",
			ChallengePenalty.MSG_SECOND_DECLINE)
	_check("third text is his, word for word",
			ChallengePenalty.MSG_THIRD_DECLINE == "لقد تكررت فعلتك لقد تم حظرك لمدة ساعة من السيرفر لا يمكنك استقبال التحديات او ارسالها",
			ChallengePenalty.MSG_THIRD_DECLINE)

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
