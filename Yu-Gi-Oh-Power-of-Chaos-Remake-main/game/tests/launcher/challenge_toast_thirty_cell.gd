extends Node
## The challenge popup stays up for INVITE_TOAST_SECONDS, which the owner set to 30 on 2026-12-15
## (it was 10, and he had agreed 30 on 2026-12-14). Real seconds, no fake clock: the point of the cell
## is the wall-clock behaviour the player feels, so it waits.
##
## RED BEFORE THE CONSTANT CHANGE, GREEN AFTER: the constant row fails and the 29-second row fails,
## because a 10-second popup is already gone by then.
## Run: godot --headless --path game res://tests/launcher/challenge_toast_thirty_cell.tscn   (~35 s)

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Online.play_online_this_session = true
	Online._build_global_invite_toast()
	_check("INVITE_TOAST_SECONDS is 30", Online.INVITE_TOAST_SECONDS == 30, str(Online.INVITE_TOAST_SECONDS))

	Online._show_global_invite_toast("peer-2", "Peer Two", "222222", "yugi", "competitive")
	_check("the toast is on screen at the start", Online._global_invite_panel.visible)
	var shown_at := Time.get_ticks_msec()

	await get_tree().create_timer(29.0).timeout
	_check("still on screen 29 s after it appeared", Online._global_invite_panel.visible,
			"%d ms" % (Time.get_ticks_msec() - shown_at))

	await get_tree().create_timer(4.0).timeout
	_check("gone 33 s after it appeared", not Online._global_invite_panel.visible,
			"%d ms" % (Time.get_ticks_msec() - shown_at))

	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
