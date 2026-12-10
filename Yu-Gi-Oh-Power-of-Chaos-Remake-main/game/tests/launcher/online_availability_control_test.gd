extends Node
## A player who chose لا can change back to نعم from the launcher without restarting.
## Run: godot --headless --path game res://tests/launcher/online_availability_control_test.tscn

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Assets.lang = "a"
	Online.force_launch_prompt = true
	var launcher: Node = load("res://scenes/launcher/launcher.gd").new()
	get_tree().root.add_child(launcher)
	await get_tree().process_frame
	var prompt: Node = launcher.get("_online_launch_prompt")
	var no_button: Button
	for button: Button in _buttons(prompt):
		if button.text == "لا":
			no_button = button
	_check("launch prompt has لا choice", is_instance_valid(no_button))
	var question_found := false
	for label: Label in _labels(prompt):
		if label.text == "هل ستلعب أونلاين؟": question_found = true
	_check("Arabic prompt question is localized", question_found)
	if is_instance_valid(no_button):
		no_button.emit_signal("pressed")
	_check("starting from لا sets offline", not Online.play_online_this_session)
	Assets.lang = "e"
	launcher.call("_show_online_launch_prompt")
	var english_question := false
	var english_buttons := []
	for label: Label in _labels(launcher.get("_online_launch_prompt")):
		if label.text == "Will you play online?": english_question = true
	for button: Button in _buttons(launcher.get("_online_launch_prompt")):
		english_buttons.append(button.text)
	_check("English prompt question is localized", english_question)
	_check("English prompt buttons are localized", english_buttons.has("Yes") and english_buttons.has("No"), str(english_buttons))
	var english_prompt: Node = launcher.get("_online_launch_prompt")
	english_prompt.queue_free()
	launcher.set("_online_launch_prompt", null)
	var availability: Button = launcher.get("_online_availability_button")
	_check("launcher exposes availability control while signed out", is_instance_valid(availability))
	Assets.lang = "a"
	launcher.call("_refresh_online_button")
	_check("control label matches Arabic offline state", availability.text == launcher.call("_availability_label"), availability.text)
	Assets.lang = "e"
	launcher.call("_refresh_online_button")
	_check("English offline label is localized", availability.text == "Online: No", availability.text)
	availability.emit_signal("pressed")
	_check("control returns the session to online", Online.play_online_this_session)
	_check("English online label is localized", availability.text == "Online: Yes", availability.text)
	Assets.lang = "a"
	launcher.call("_refresh_online_button")
	_check("Arabic online label is localized", availability.text == "أونلاين: نعم", availability.text)
	var hub: CanvasLayer = load("res://scenes/launcher/online_hub.gd").new()
	var dot := Label.new()
	hub.set("_hub_presence_dot", dot)
	hub.call("_update_hub_presence_marker")
	_check("marker is green after changing back to نعم", dot.modulate == Color(0.28, 0.88, 0.42), str(dot.modulate))
	Online.force_launch_prompt = false
	launcher.queue_free()
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _labels(node: Node) -> Array:
	var found: Array = []
	if node == null:
		return found
	if node is Label:
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_labels(child))
	return found


func _buttons(node: Node) -> Array:
	var found: Array = []
	if node == null:
		return found
	if node is Button:
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_buttons(child))
	return found
