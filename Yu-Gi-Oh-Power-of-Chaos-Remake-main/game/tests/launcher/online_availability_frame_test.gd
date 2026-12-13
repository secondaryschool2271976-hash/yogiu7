extends Node
## The answer the relay holds is the answer the session sends: the presence frame and the live
## availability frame are built from the same field, so a player who said no cannot open a session
## that says yes (or flip the settings switch and leave the relay on the old answer).
## Run: godot --headless --path game res://tests/launcher/online_availability_frame_test.tscn

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Online.token = "test-token"
	Online.play_online_this_session = false
	var p_off: Dictionary = Online._presence_frame()
	var a_off: Dictionary = Online._availability_frame()
	_check("presence frame carries the no", p_off.get("available") == false, str(p_off))
	_check("presence frame still carries the token", str(p_off.get("token", "")) == "test-token", str(p_off))
	_check("availability frame carries the no", a_off.get("available") == false, str(a_off))

	Online.set_online_available(true)
	var p_on: Dictionary = Online._presence_frame()
	var a_on: Dictionary = Online._availability_frame()
	_check("the switch moves the session answer", Online.play_online_this_session)
	_check("presence frame carries the yes after the switch", p_on.get("available") == true, str(p_on))
	_check("availability frame carries the yes after the switch", a_on.get("available") == true, str(a_on))
	_check("frames name the message type the relay routes on",
		str(p_off.get("type", "")) == "presence" and str(a_off.get("type", "")) == "availability",
		"%s %s" % [p_off.get("type", ""), a_off.get("type", "")])

	Online.set_online_available(false)
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
