extends Node
## The appear-online answer is in the online section's own settings tab, and its control is the same
## flag the launch prompt, the top-bar chip and the profile panel write.
## Run: godot --headless --path game res://tests/launcher/challenge_online_row_cell.tscn

const Hub := preload("res://scenes/launcher/online_hub.gd")

var _failures := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_failures += 1


func _buttons(node: Node, out: Array[Button]) -> void:
	for child: Node in node.get_children():
		if child is Button:
			out.append(child as Button)
		_buttons(child, out)


func _labels(node: Node, out: Array[Label]) -> void:
	for child: Node in node.get_children():
		if child is Label:
			out.append(child as Label)
		_labels(child, out)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var hub: CanvasLayer = Hub.new()
	hub.set("_hub_content", VBoxContainer.new())
	add_child(hub)

	# The row the settings tab builds.
	var row: Control = hub.call("_online_answer_row")
	var btns: Array[Button] = []
	var lbls: Array[Label] = []
	_buttons(row, btns)
	_labels(row, lbls)
	_check("the settings tab has an online row", row != null and row.get_child_count() > 0)
	_check("the row carries one control", btns.size() == 1, str(btns.size()))
	_check("the row is labelled as the online answer", lbls.size() >= 1 and lbls[0].text == str(hub.call("_t", "set_online")), lbls[0].text if lbls.size() > 0 else "none")

	# The control reads and writes the one flag.
	var before: bool = Online.play_online_this_session
	var on_text: String = str(hub.call("_t", "set_on"))
	var off_text: String = str(hub.call("_t", "set_off"))
	_check("the control shows the current answer", btns[0].text == (on_text if before else off_text), btns[0].text)
	btns[0].pressed.emit()
	_check("pressing it flips the answer", Online.play_online_this_session == (not before), str(Online.play_online_this_session))
	_check("it writes the setting the rest of the game reads", LauncherSettings.online_available == Online.play_online_this_session, str(LauncherSettings.online_available))
	_check("the control now shows the new answer", btns[0].text == (off_text if before else on_text), btns[0].text)
	btns[0].pressed.emit()
	_check("pressing it again puts the answer back", Online.play_online_this_session == before, str(Online.play_online_this_session))

	# And it really is in the settings tab, not only constructible.
	hub.call("_build_settings_view")
	var built: Array[Label] = []
	_labels(hub.get("_hub_content"), built)
	var found := false
	for l: Label in built:
		if l.text == str(hub.call("_t", "set_online")):
			found = true
	_check("the settings view puts the online row on screen", found, str(built.size()) + " labels built")

	hub.queue_free()
	print("RESULT %s failures=%d" % ["GREEN" if _failures == 0 else "RED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
