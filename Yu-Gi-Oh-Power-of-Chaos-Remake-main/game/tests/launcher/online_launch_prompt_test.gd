extends Node
## Headless proof of the launch prompt, its two choices and the session-only answer.
## Run: godot --headless --path game res://tests/launcher/online_launch_prompt_test.tscn

var _fails := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _collect(node: Node, type: String) -> Array:
	var found: Array = []
	if (type == "Button" and node is Button) or (type == "Label" and node is Label):
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_collect(child, type))
	return found


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Assets.lang = "a"
	Online.play_online_this_session = false
	Online.force_launch_prompt = true
	var launcher: Node = load("res://scenes/launcher/launcher.gd").new()
	get_tree().root.add_child(launcher)
	await get_tree().process_frame
	var prompt: Node = launcher.get("_online_launch_prompt")
	_check("forced headless launcher creates prompt", is_instance_valid(prompt))
	if not is_instance_valid(prompt):
		_finish(launcher)
		return
	var labels: Array = _collect(prompt, "Label")
	var question_found := false
	for label: Label in labels:
		if label.text == "هل ستلعب أونلاين؟":
			question_found = true
	_check("prompt asks the online question", question_found, str(labels.map(func(label: Label) -> String: return label.text)))
	var buttons: Array = _collect(prompt, "Button")
	var button_texts: Array[String] = []
	var no_button: Button
	var yes_button: Button
	for button: Button in buttons:
		button_texts.append(button.text)
		if button.text == "لا": no_button = button
		if button.text == "نعم": yes_button = button
	_check("prompt has exactly two buttons", buttons.size() == 2, str(button_texts))
	_check("buttons are نعم and لا", button_texts.has("نعم") and button_texts.has("لا"), str(button_texts))
	if is_instance_valid(no_button):
		no_button.emit_signal("pressed")
	_check("pressing لا leaves session answer false", Online.play_online_this_session == false, str(Online.play_online_this_session))
	await get_tree().process_frame
	launcher.call("_show_online_launch_prompt")
	await get_tree().process_frame
	prompt = launcher.get("_online_launch_prompt")
	buttons = _collect(prompt, "Button") if is_instance_valid(prompt) else []
	yes_button = null
	for button: Button in buttons:
		if button.text == "نعم": yes_button = button
	_check("prompt can be shown again", is_instance_valid(yes_button))
	if is_instance_valid(yes_button):
		yes_button.emit_signal("pressed")
	_check("pressing نعم leaves session answer true", Online.play_online_this_session == true, str(Online.play_online_this_session))
	_finish(launcher)


func _finish(launcher: Node) -> void:
	Online.force_launch_prompt = false
	launcher.queue_free()
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
