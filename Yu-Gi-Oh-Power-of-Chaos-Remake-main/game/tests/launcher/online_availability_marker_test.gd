extends Node
## The existing hub presence dot follows the session's online choice.
## Run: godot --headless --path game res://tests/launcher/online_availability_marker_test.tscn

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var hub: CanvasLayer = load("res://scenes/launcher/online_hub.gd").new()
	var dot := Label.new()
	hub.set("_hub_presence_dot", dot)
	Online.play_online_this_session = true
	hub.call("_update_hub_presence_marker")
	_check("enabled session shows green presence dot", dot.text == "●" and dot.modulate == Color(0.28, 0.88, 0.42), "%s %s" % [dot.text, dot.modulate])
	Online.play_online_this_session = false
	hub.call("_update_hub_presence_marker")
	_check("disabled session shows red presence dot", dot.text == "●" and dot.modulate == Color(0.95, 0.24, 0.24), "%s %s" % [dot.text, dot.modulate])
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
