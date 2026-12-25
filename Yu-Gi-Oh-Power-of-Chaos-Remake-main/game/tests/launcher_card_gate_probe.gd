extends Node
## Launcher card gate probe. Run it with the phone's own switches:
##   Godot --headless --path <game> res://tests/tmp_gate_probe.tscn -- \
##     --platform=android --data=<dir with inventory.json {"games":{"yugi":{},"kaiba":{},"joey":{}}}> \
##     --mobile-controls=true
## It opens the launcher, asserts the tooltip popup is up and what the gate says, then clicks the
## drawn centre of card 0 with NO motion in between and waits on a 1.0 s timer (the open sits behind
## a 0.4 s tween, so a frame budget can end before current_game is set).

func _ready() -> void:
	if is_instance_valid(Online):
		Online.startup_prompt_dismissed = true
	for i in 3:
		await get_tree().process_frame
	Game.open_launcher()
	for i in 12:
		await get_tree().process_frame
	var scr: Variant = Game._screen
	var pops := 0
	for subwin in get_tree().root.get_embedded_subwindows():
		if subwin.visible and subwin is PopupPanel:
			pops += 1
	var point: Vector2 = scr._logos[0].position
	print("A tooltip_popups=%d gate=%s hit=%d point=%s" % [pops, Game.has_active_root_dialog(), scr._hit(point), point])
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = point
	m.global_position = point
	m.pressed = true
	get_viewport().push_input(m, true)
	await get_tree().process_frame
	var m2 := InputEventMouseButton.new()
	m2.button_index = MOUSE_BUTTON_LEFT
	m2.position = point
	m2.global_position = point
	m2.pressed = false
	get_viewport().push_input(m2, true)
	await get_tree().create_timer(1.0).timeout
	# THE SCREEN CAN BE FREED BY THE CLICK THIS LINE REPORTS ON (2026-12-25). When the click opens the
	# game, the launcher screen goes away, and scr.get("_leaving") on a freed instance takes the whole
	# process down: measured rc=134 with no A/B/C lines at all, so the gate reported "the probe did not
	# print all three lines" instead of a reading. The flag is still worth printing when it is readable.
	var leaving: Variant = scr.get("_leaving") if is_instance_valid(scr) else "<screen freed by the open>"
	print("B click_no_motion leaving=%s current_game=%s" % [leaving, Game.current_game])
	var dlg := ConfirmationDialog.new()
	get_tree().root.add_child(dlg)
	dlg.popup_centered(Vector2i(300, 140))
	await get_tree().process_frame
	print("C real_dialog_gate=%s" % Game.has_active_root_dialog())
	dlg.hide()
	get_tree().quit()
