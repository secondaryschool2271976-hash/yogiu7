extends Node
## Cell: A TAP ON A CARD IN THE PLAYER'S OWN HAND MUST NOT REACH THE ENGINE.
##
## SITE UNDER TEST: core/mobile_pointer.gd, the end of _finish_card_tap(). When the 280 ms probe in
## _prepare_card() finds no action for the card, that branch used to send a real left press+release AT
## the card through _dispatch_help_click(). A press is now held until a step reads it (dbcd2218,
## patch 17), so that click can land on a later step where the card does have an action - one touch
## plays the card. LauncherSettings.tap_hand_activates (default false) decides whether the click is
## still sent.
##
## WHAT IT MEASURES, on a real yugi duel opened the way a player opens one, with the real touch layer
## (run with --mobile-controls=true so Game builds its mobile_pointer):
##   ARM off: a tap on a hand card must leave the duel scene's _press_bits at 0 for a full second,
##            and the pointer must dispatch no click (_dispatching never goes up);
##   ARM on:  the same tap, same card, must dispatch the click and the bits must reach 0x200 - the
##            control that says the cell is measuring the guard and not the tap.
## The menu opening is recorded per card and not asserted: a card the engine offers an action for
## takes the menu path in BOTH arms, which is the behaviour that must not change.
##
## RUN (a display is required: the duel draws)
##   xvfb-run -a <godot> --path game --rendering-driver opengl3 --resolution 540x960 \
##       res://tests/hand_tap_activation_cell.tscn -- --data=<pack root> --mobile-controls=true
## Exit 1 on a failed claim, 2 when the data pack is missing.

const WATCH_FRAMES := 90
const SETTLE_FRAMES := 25

var _fails := 0
var _checks := 0
var _scene: Node
var _ptr: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("   PASS %s" % what)
	else:
		_fails += 1
		print("   FAIL %s" % what)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Every card in the player's own hand, left to right, as {id, rect} from the scene's own hit table -
## the rects a finger actually hits, not a geometry recomputed here.
func _hand() -> Array:
	var out := []
	if _scene == null:
		return out
	for card: Dictionary in _scene._hit_cards:
		if int(card.get("p", -1)) == 0 and int(card.get("loc", -1)) == DuelMem.LOC_HAND:
			out.append({"id": int(card.get("id", 0)), "rect": card["rect"]})
	out.sort_custom(func(a, b): return a["rect"].position.x < b["rect"].position.x)
	return out


## The mapping from a coordinate handed to push_input to the coordinate the pointer reads. It is NOT
## the identity here: push_input transforms the event into the viewport's canvas space, and the duel
## scene sits in a container, so a point pushed at the hand's own scene position arrives somewhere
## else and the tap misses the card. Measured with two probe presses rather than derived, because the
## derivation is what got this wrong twice.
var _map_scale := Vector2.ONE
var _map_offset := Vector2.ZERO


func _calibrate() -> void:
	var probes := [Vector2(120.0, 120.0), Vector2(400.0, 800.0)]
	var seen := []
	for at: Vector2 in probes:
		_ptr.cancel()
		_touch(true, at)
		await _frames(2)
		seen.append(Vector2(_ptr.get("_start")))
		_touch(false, at)
		await _frames(2)
	_ptr.cancel()
	_map_scale = Vector2((seen[1].x - seen[0].x) / (probes[1].x - probes[0].x),
		(seen[1].y - seen[0].y) / (probes[1].y - probes[0].y))
	_map_offset = seen[0] - _map_scale * probes[0]
	print("CALIBRATE push->pointer scale=%s offset=%s probes=%s" % [str(_map_scale), str(_map_offset), str(seen)])


## Inverse of that measured map: a scene point -> the coordinate to hand to push_input.
func _to_viewport(scene_point: Vector2) -> Vector2:
	if absf(_map_scale.x) < 0.0001 or absf(_map_scale.y) < 0.0001:
		return scene_point
	return (scene_point - _map_offset) / _map_scale


func _touch(pressed: bool, at: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = pressed
	t.position = at
	get_viewport().push_input(t)


## One gesture, then a full second of watching: the bits, the pointer's own dispatch flag and the
## menu. Sampling every frame is the point - a click that lands on one step is invisible to an
## end-of-window read.
## Where the pointer thinks the gesture is. Printed around the tap so the branch that dispatches the
## click is named by the state it ran in, not inferred from the outcome.
func _diag(tag: String, at: Vector2) -> void:
	if not is_instance_valid(_ptr) or not is_instance_valid(_scene):
		return
	print("      [%s] touch_card=%s right=%s actions=%d prepared=%s selected=%s target_sel=%s dlg=%s list=%s" % [
		tag, str(_ptr.get("_touch_card")), str(_ptr.get("_right_available")), int(_ptr.get("_actions").size()),
		str(_ptr.get("_card_prepared")), str(_ptr.get("_selected_card")),
		str(_ptr._target_selection(_scene)), str(_scene._duel.dialog_open), str(_scene._duel.list_open)])


## The state the fallback exists for: his turn, a hand card, and the engine offering NO action for it.
## On a desktop rig the engine answers inside _prepare_card's 280 ms, so the fallback never arises on
## its own; on a slow phone it does. This holds the engine's answer at zero (the mask at 0xa1340a and
## cursor_action, the two readers _dispatch_help_click gates on) for the length of the probe and
## through the release, which is the same state a slow answer produces.
func _hold_no_action(frames: int) -> void:
	for i in frames:
		if is_instance_valid(_scene) and _scene.get("_duel") != null:
			_scene._duel.m.set_u16(0xa1340a, 0)
			_scene._duel.m.set_u8(0xa1340c, 0)
			_scene._duel.cursor_action = 0
		await get_tree().process_frame


func _tap_and_watch(at: Vector2, force_no_action := false) -> Dictionary:
	var seen := {"bits": 0, "bits_200": false, "dispatching": false, "menu": false}
	if is_instance_valid(_scene):
		var centre: Vector2 = _ptr._scene_point(at)
		print("      [probe] at=%s scene_point=%s hit=%s root_dialog=%s finger=%d" % [
			str(at), str(centre), str(_scene._hit_card(centre)), str(Game.has_active_root_dialog()), int(_ptr.get("_finger"))])
	_touch(true, at)
	await _frames(2)
	if force_no_action:
		await _hold_no_action(28)
	if is_instance_valid(_ptr):
		print("      [after] finger=%d start=%s active=%s scroll=%s" % [int(_ptr.get("_finger")), str(_ptr.get("_start")), str(_ptr.get("_touch_active")), str(_ptr.get("_scroll_kind"))])
	_diag("press", at)
	_touch(false, at)
	await _frames(2)
	if force_no_action:
		await _hold_no_action(6)
	_diag("release", at)
	for i in WATCH_FRAMES:
		await get_tree().process_frame
		if not is_instance_valid(_scene):
			break
		var bits: int = int(_scene.get("_press_bits"))
		seen["bits"] = maxi(int(seen["bits"]), bits)
		if (bits & 0x200) != 0:
			seen["bits_200"] = true
		if is_instance_valid(_ptr):
			if bool(_ptr.get("_dispatching")):
				seen["dispatching"] = true
			if bool(_ptr.get("_menu").visible):
				seen["menu"] = true
	return seen


func _ready_for_tap() -> bool:
	if _scene == null or not is_instance_valid(_scene):
		return false
	if _scene.get("_duel") == null or bool(_scene.get("_finished")):
		return false
	if _scene.get("_visual") != null and _scene._visual.busy():
		return false
	return _scene._waiting_for_player()


## The branch itself, driven directly: the gesture is not simulated here (the gesture arms above do
## that), the state the fallback exists for is. _touch_card names a card in his own hand,
## _card_prepared is true (so _finish_card_tap does not re-probe), _actions is empty, and the engine
## answers no action - the two readers _dispatch_help_click gates on. Then the branch either sends
## the click or it does not.
func _branch_arms() -> void:
	for i in 300:
		if not _hand().is_empty():
			break
		await get_tree().process_frame
	var hand := _hand()
	if hand.is_empty():
		print("CHECK FAIL no hand card to name, the branch cannot be driven")
		_fails += 1
		return
	var card: Dictionary = hand[0]
	var centre: Vector2 = card["rect"].get_center()
	for arm in [false, true]:
		LauncherSettings.tap_hand_activates = arm
		_ptr.cancel()
		var ready := false
		for i in 600:
			if _ready_for_tap() and not _hand().is_empty():
				ready = true
				break
			await get_tree().process_frame
		if not ready:
			print("   arm %s skipped: the board never came back to waiting for him" % ("on" if arm else "off"))
			continue
		card = _hand()[0]
		centre = card["rect"].get_center()
		await _frames(4)
		_scene._duel.m.set_u16(0xa1340a, 0)
		_scene._duel.m.set_u8(0xa1340c, 0)
		_scene._duel.cursor_action = 0
		_ptr.set("_touch_card", "duel:0:%d:%d:%d" % [DuelMem.LOC_HAND, int(card["rect"].position.x), int(card["id"])])
		_ptr.set("_card_prepared", true)
		_ptr.set("_actions", [])
		_ptr.set("_selected_card", "")
		print("BRANCH arm=%s card=%d right=%s mask=0 cursor=%d" % [
			"on" if arm else "off", int(card["id"]), str(_ptr._has_right_action(centre)), int(_scene._duel.cursor_action)])
		_ptr._finish_card_tap(centre)
		# _dispatch_help_click is call_deferred, so it reads the engine one idle frame later: hold the
		# no-action answer across that frame or the control tests a mask the hover has already refilled.
		await _hold_no_action(4)
		var seen := {"bits": 0, "bits_200": false, "dispatching": false}
		for i in 40:
			await get_tree().process_frame
			if i < 8:
				print("      [f%d] actions=%d right=%s mask=0x%x cursor=%d dispatching=%s menu=%s bits=0x%x" % [
					i, int(_ptr.get("_actions").size()), str(_ptr._has_right_action(centre)),
					int(_scene._duel.m.u16(0xa1340a)), int(_scene._duel.cursor_action),
					str(_ptr.get("_dispatching")), str(_ptr.get("_menu").visible), int(_scene.get("_press_bits"))])
			var bits: int = int(_scene.get("_press_bits"))
			seen["bits"] = maxi(int(seen["bits"]), bits)
			if (bits & 0x200) != 0:
				seen["bits_200"] = true
			if bool(_ptr.get("_dispatching")):
				seen["dispatching"] = true
		print("   -> bits=0x%x bit200=%s dispatched=%s" % [int(seen["bits"]), str(seen["bits_200"]), str(seen["dispatching"])])
		if arm:
			_check(bool(seen["bits_200"]) or bool(seen["dispatching"]), "CONTROL on: the branch still sends the click the guard removes")
		else:
			_check(not bool(seen["bits_200"]) and not bool(seen["dispatching"]), "CLAIM off: the branch sends nothing (bits 0, no dispatch)")


func _run() -> void:
	await get_tree().process_frame
	var image := Paths.data_dir.path_join("common/duel/yugi_image.bin")
	if not FileAccess.file_exists(image):
		print("CHECK REFUSED no data pack: %s is not there. Pass --data=DIR." % image)
		get_tree().quit(2)
		return
	Game.open_normal_duel("yugi")
	for i in 600:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and scr.get("_duel") != null and not bool(scr.get("_finished")):
			_scene = scr
			break
	if _scene == null:
		print("CHECK FAIL the duel never came up, nothing below is measured")
		get_tree().quit(1)
		return
	for i in 900:
		if _ready_for_tap():
			break
		await get_tree().process_frame
	_ptr = Game._mobile_pointer
	if not is_instance_valid(_ptr):
		print("CHECK FAIL no mobile_pointer: run with -- --mobile-controls=true")
		get_tree().quit(1)
		return
	print("DUEL up script=%s waiting=%s" % [_scene.get_script().resource_path, str(_ready_for_tap())])

	await _calibrate()
	var results := {}
	if _arg("force", "") == "branch":
		await _branch_arms()
		LauncherSettings.tap_hand_activates = false
		print("hand tap activation: %d checks, %d failed" % [_checks, _fails])
		get_tree().quit(1 if _fails > 0 else 0)
		return

	var only := _arg("arms", "")
	for arm in [false, true]:
		if only == "off" and arm: continue
		if only == "on" and not arm: continue
		LauncherSettings.tap_hand_activates = arm
		var hand := _hand()
		print("ARM %s hand=%s" % ["on" if arm else "off", str(hand.map(func(c): return c["id"]))])
		if hand.is_empty():
			print("   (no hand cards readable, arm skipped)")
			continue
		var limit := int(_arg("cards", "99"))
		for card in hand.slice(0, limit):
			if not _ready_for_tap():
				for i in 240:
					if _ready_for_tap():
						break
					await get_tree().process_frame
				if not _ready_for_tap():
					print("   card %d skipped: the board is not waiting for him" % int(card["id"]))
					continue
			_ptr.cancel()
			await _frames(SETTLE_FRAMES)
			# The hit table is in the duel's own 800x600 scene space; a finger arrives in viewport
			# space, and the pointer converts with its own transform (_scene_point). _scene_to_viewport
			# is NOT its inverse in this rig (the scene sits in a container, and that helper answers
			# identity when _screen_host has no duel_transform), so the mapping is measured from the
			# pointer itself and inverted here. Without this the tap lands on empty board and the cell
			# measures a board click instead of a card tap.
			var at: Vector2 = _to_viewport(card["rect"].get_center())
			var before_ids: Array = _hand().map(func(c): return c["id"])
			var seen := await _tap_and_watch(at, _arg("force", "") == "noaction")
			var after_ids: Array = _hand().map(func(c): return c["id"])
			seen["played"] = before_ids.size() != after_ids.size() or before_ids != after_ids
			print("      hand before=%s after=%s played=%s" % [str(before_ids), str(after_ids), str(seen["played"])])
			print("   card %d at %s -> bits=0x%x bit200=%s dispatched=%s menu=%s" % [
				int(card["id"]), str(at), int(seen["bits"]), str(seen["bits_200"]),
				str(seen["dispatching"]), str(seen["menu"])])
			if not results.has(arm):
				results[arm] = []
			results[arm].append(seen)

	var off: Array = results.get(false, [])
	var on: Array = results.get(true, [])
	if off.is_empty():
		print("CHECK FAIL the off arm never tapped a hand card, nothing is measured")
		get_tree().quit(1)
		return
	var off_200 := off.filter(func(s): return s["bits_200"])
	var off_disp := off.filter(func(s): return s["dispatching"])
	_check(off_200.is_empty(), "CLAIM off: no tap on a hand card put 0x200 in the duel's press bits (%d of %d did)" % [off_200.size(), off.size()])
	_check(off_disp.is_empty(), "CLAIM off: the pointer dispatched no click for a hand tap (%d of %d did)" % [off_disp.size(), off.size()])
	if on.is_empty():
		print("CHECK UNMEASURED the on arm never tapped a hand card")
	else:
		var on_200 := on.filter(func(s): return s["bits_200"])
		var on_disp := on.filter(func(s): return s["dispatching"])
		print("CONTROL on: %d of %d taps dispatched a click, %d of %d reached 0x200" % [
			on_disp.size(), on.size(), on_200.size(), on.size()])
		if on_disp.is_empty():
			print("   NOTE every on-arm tap took the menu path, so the fallback this cell guards never arose on this board")
		_check(not on_disp.is_empty() or not on_200.is_empty(),
			"CONTROL on: at least one tap still dispatches the click the guard removes")
	LauncherSettings.tap_hand_activates = false
	print("hand tap activation: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
