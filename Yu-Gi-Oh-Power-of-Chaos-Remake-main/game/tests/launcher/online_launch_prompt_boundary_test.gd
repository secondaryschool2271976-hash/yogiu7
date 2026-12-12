extends Node
## The online-launch question must not outlive the answer that dismissed it.
##
## WHAT THIS WITNESSES, and what it does not:
##   - It DOES witness the state the handler leaves behind when it returns: the prompt node is
##     hidden (or already freed) and the field is nulled, in the same call stack as the Yes press,
##     before any idle. That is the state the deferred login is guaranteed to see, because nothing
##     else runs between the handler's return and the idle cycle.
##   - It DOES witness that the deferred login does not open a hub on this path at all: the handler
##     sets Online.startup_prompt_dismissed = true one line before it defers _open_startup_login,
##     and that function returns early on the same flag. So no login screen is built, and the
##     one-frame coexistence the hide defends against cannot be reached from here.
##   - It does NOT witness a frame in which the question and the sign-in are both on screen. On this
##     path no such frame exists; the hide is defence in depth for the ordering inside the idle
##     cycle, which a test cannot sample.
## WHICH CASE THIS IS, from git rather than from reading: the guard predates the hide. The
## startup_prompt_dismissed check in _open_startup_login arrived in 8c6db374, the handler began
## setting that flag in 15cc8411, and the hide in f27376ec came after both. So on every build from
## 15cc8411 onward the deferred login cannot run from the Yes path, which means the overlap the
## players reported is NOT explained by this path on a current build. It was reachable before
## 15cc8411, when the guard existed but nothing set the flag: there the login did run while the
## question was only queue_free'd and still visible, and that is the window the flag closed a day
## before the hide landed. The hide is belt and braces.
## Run with a display, not --headless: _ensure_online_hub refuses in headless by design, so the
## second half would pass there for the wrong reason. The test says so instead of passing quietly.
##   xvfb-run -a godot --path game res://tests/launcher/online_launch_prompt_boundary_test.tscn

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
	Online.startup_prompt_dismissed = false
	Online.force_launch_prompt = true
	var launcher: Node = load("res://scenes/launcher/launcher.gd").new()
	get_tree().root.add_child(launcher)
	await get_tree().process_frame
	var prompt: Node = launcher.get("_online_launch_prompt")
	_check("the launch prompt is open before the answer", is_instance_valid(prompt))
	if not is_instance_valid(prompt):
		_finish(launcher)
		return
	var yes_button: Button = null
	for button: Button in _collect(prompt, "Button"):
		if button.text == "نعم":
			yes_button = button
	_check("the prompt offers Yes", is_instance_valid(yes_button))
	if not is_instance_valid(yes_button):
		_finish(launcher)
		return
	yes_button.emit_signal("pressed")
	# --- the boundary: the handler has returned, no idle has run yet ---
	var field_after: Variant = launcher.get("_online_launch_prompt")
	_check("the handler nulls the prompt field before it returns", field_after == null, str(field_after))
	var hidden_now := (not is_instance_valid(prompt)) or (not (prompt as CanvasLayer).visible)
	_check("the prompt is hidden or freed at the handler's return, not one frame later", hidden_now)
	# --- the deferred login, one idle later ---
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		print("SKIP the deferred-login half: headless, and _ensure_online_hub refuses there by design")
	else:
		var hub: Variant = launcher.get("_online_hub")
		# open_login() is what would put the sign-in under the question: it sets _mode = "login" and
		# shows _login_panel. Assert the mode, not the existence of the hub - other launcher code
		# builds the hub for its own reasons and that is not this defect.
		var mode := "" if hub == null else str(hub.get("_mode"))
		_check("the sign-in is not open under the question", mode != "login", mode)
		var panel: Variant = null if hub == null else hub.get("_login_panel")
		_check("the login panel is not visible", panel == null or not (panel as Control).visible)
	_check("the prompt node is gone a frame later", not is_instance_valid(prompt) or not (prompt as CanvasLayer).is_inside_tree())
	_finish(launcher)


func _finish(launcher: Node) -> void:
	Online.force_launch_prompt = false
	launcher.queue_free()
	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
