extends Node
## A handoff to an online duel that ends without a duel says why before it sends the player back. His
## own cancel says nothing, because telling him his cancel failed is worse than silence.
## Run: godot --headless --path game res://tests/launcher/lan_exit_notice_cell.tscn

const Hub := preload("res://scenes/launcher/online_hub.gd")

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Every code that can end a handoff has words, and none of them is empty.
	for code: String in ["timeout", "connect_failed", "not_found", "not_your_room", "room_full", "game_mismatch", "expired", "version_mismatch", "sender_banned", "target_banned", "peer_left", "something_this_build_never_saw"]:
		var text: String = Online.lan_failure_text(code, "yugi")
		_check("a code has words: " + code, text.strip_edges() != "", text)
	_check("an unknown code falls back to a sentence, not to silence",
			Online.lan_failure_text("something_this_build_never_saw") == Online.lan_failure_text("connect_failed"),
			Online.lan_failure_text("something_this_build_never_saw"))
	_check("the two relay ban codes are not the fallback",
			Online.lan_failure_text("sender_banned") != Online.lan_failure_text("connect_failed")
			and Online.lan_failure_text("target_banned") != Online.lan_failure_text("connect_failed"))

	# The funnel's decision: a failure speaks, a cancel does not.
	_check("a timeout is announced", Game.lan_exit_notice("timeout", "", false) != "")
	_check("a failed connect is announced", Game.lan_exit_notice("connect_failed", "", false) != "")
	_check("an unknown reason is announced with the fallback", Game.lan_exit_notice("weird_code", "", false) != "")
	_check("a session that ended with no reason is announced as the opponent leaving",
			Game.lan_exit_notice("", "", false) != "" and Game.lan_exit_notice("", "", false) == Online.lan_failure_text("peer_left"),
			Game.lan_exit_notice("", "", false))
	_check("HIS OWN CANCEL SAYS NOTHING", Game.lan_exit_notice("", "", true) == "", Game.lan_exit_notice("", "", true))

	# The notice itself, on screen: the same call the funnel makes, with the layer built the way the
	# game builds it (a headless run skips it in _ready).
	Online._build_global_invite_toast()
	var words: String = Game.lan_exit_notice("timeout", "", false)
	Online.show_top_notice(words, 9.0)
	_check("the notice layer exists", is_instance_valid(Online._top_notice))
	_check("the notice is on screen", is_instance_valid(Online._top_notice) and Online._top_notice.visible)
	_check("and it says the reason", is_instance_valid(Online._top_notice_label) and Online._top_notice_label.text == words, Online._top_notice_label.text if is_instance_valid(Online._top_notice_label) else "none")
	Online._top_notice.hide()

	# One table: the hub's room errors return the same words the funnel would show, so the two cannot
	# drift apart for the codes they share.
	var hub: CanvasLayer = Hub.new()
	for code: String in ["timeout", "not_found", "room_full", "expired", "version_mismatch"]:
		_check("the hub and the funnel say the same for " + code,
				str(hub.call("_lan_error_text", code)) == Online.lan_failure_text(code, Lan.status_detail),
				str(hub.call("_lan_error_text", code)) + " vs " + Online.lan_failure_text(code, Lan.status_detail))
	_check("the hub has words for a banned sender too",
			str(hub.call("_lan_error_text", "sender_banned")) == Online.lan_failure_text("sender_banned"),
			str(hub.call("_lan_error_text", "sender_banned")))
	hub.queue_free()

	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
