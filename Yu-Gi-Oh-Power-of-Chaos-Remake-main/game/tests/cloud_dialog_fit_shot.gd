extends Node
## Dev tool (tests/ is excluded from builds): photograph the cloud-sync dialog at a chosen window
## size and in a chosen state, and print the rect of everything that has to fit inside that window -
## the dialog, its body, its scroll area and every button - so a "the buttons are reachable" claim
## is checked against pixels and rects instead of against the source.
##
##   Xvfb :99 -screen 0 1280x591x24 &
##   DISPLAY=:99 godot --path game res://tests/cloud_dialog_fit_shot.tscn -- \
##       --shotfile=/tmp/cloud.png --size=1280x591 --lang=a --state=conflict --wait=2
##
## The flag is --shotfile, not --shot: autoload/debug.gd owns --shot and quits the tree when it
## fires, which would end this scene before it ever lays the dialog out.
##
## --state: off | setup | linking | conflict | idle | syncing | error
## --tree: also print the AcceptDialog's own children with their rects (what the engine lays out).
## --wheel=N: send N mouse-wheel-down events over the body before the shot, to prove it scrolls.
## --scroll-to-end: put the body at its last line before the shot, so the picture shows the end of it.
## The last action button is also hovered with a real pointer before the shot and the control the
## dialog reports under the pointer is printed: a button that is drawn but covered or out of the
## window does not answer that test.

const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")

var _shot := ""
var _size := Vector2i(1280, 591)
var _lang := "a"
var _state := "conflict"
var _wait := 2.0
var _tree := false
var _wheel := 0
var _scroll_to_end := false
var _fails := 0
var _dialog: AcceptDialog


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _flag(name: String) -> bool:
	return OS.get_cmdline_user_args().has("--%s" % name)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot = _arg("shotfile", "")
	var raw_size := _arg("size", "")
	if raw_size != "":
		var parts: PackedStringArray = raw_size.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	_lang = _arg("lang", "a")
	_state = _arg("state", "conflict")
	_wait = float(_arg("wait", "2"))
	_tree = _flag("tree")
	_wheel = int(_arg("wheel", "0"))
	_scroll_to_end = _flag("scroll-to-end")
	Assets.lang = _lang
	Paths.storage_error = false
	# The launcher's own stretch setup, so the dialog is laid out in the same units the game uses.
	get_tree().root.content_scale_size = Vector2i(800, 600)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if _size != Vector2i.ZERO:
		get_tree().root.size = _size
	_run.call_deferred()


func _setup_state() -> void:
	CloudSync.provider = "github"
	CloudSync.account_label = ""
	CloudSync.detail = ""
	CloudSync.user_code = ""
	CloudSync.verification_url = ""
	CloudSync.last_sync = 0
	CloudSync.conflict = {}
	match _state:
		"conflict":
			CloudSync.state = "conflict"
			CloudSync.conflict = {
				"local": {"device": "phone", "time": 1767132000, "cards": 2148, "distinct": 812,
						"wins": 431, "losses": 372, "online_deck": 42},
				"remote": {"device": "pc", "time": 1767128400, "cards": 2137, "distinct": 809,
						"wins": 428, "losses": 370, "online_deck": 41},
			}
		"linking":
			CloudSync.state = "linking"
			CloudSync.user_code = "WDJB-MJHT"
			CloudSync.verification_url = "https://github.com/login/device"
		"idle":
			CloudSync.state = "idle"
			CloudSync.account_label = "secondaryschool2271976"
			CloudSync.last_sync = 1767132000
			CloudSync.detail = "Sincronizado: 3 archivos."
		"syncing":
			CloudSync.state = "syncing"
			CloudSync.account_label = "secondaryschool2271976"
		"error":
			CloudSync.state = "error"
			CloudSync.account_label = "secondaryschool2271976"
			CloudSync.detail = "HTTP 401: Bad credentials (token caducado)."
		"off", "setup":
			CloudSync.state = "off"


func _run() -> void:
	await _frames(4)
	_setup_state()
	_dialog = load("res://scenes/launcher/cloud_dialog.gd").new()
	DialogTheme.apply(_dialog)
	add_child(_dialog)
	await _frames(2)
	for other in get_tree().root.get_children():
		if other is Window and other != _dialog and (other as Window).visible:
			print("FIT hiding other window %s" % other.name)
			(other as Window).hide()
	_dialog.popup_centered()
	await _frames(int(maxf(1.0, _wait * 60.0)))
	if _wheel > 0:
		var body: Control = _dialog.get("_scroll")
		var at: Vector2 = body.get_global_rect().get_center()
		for i in _wheel:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
			ev.pressed = true
			ev.position = at
			ev.global_position = at
			Input.parse_input_event(ev)
			await _frames(2)
		await _frames(4)
	var scroll: Control = _dialog.get("_scroll")
	if scroll is ScrollContainer:
		var sc := scroll as ScrollContainer
		print("FIT scroll before: scroll_vertical=%d v_max=%d page=%d bar_visible=%s" % [
				sc.scroll_vertical, int(sc.get_v_scroll_bar().max_value),
				int(sc.get_v_scroll_bar().page), str(sc.get_v_scroll_bar().visible)])
		if _scroll_to_end:
			sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
			await _frames(4)
			print("FIT scroll after scroll-to-end: scroll_vertical=%d" % sc.scroll_vertical)
	await _report()
	await RenderingServer.frame_post_draw
	if _shot != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT %s %dx%d" % [_shot, img.get_width(), img.get_height()])
	print("== cloud dialog fit: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _rect(c: Control) -> String:
	var r: Rect2 = c.get_global_rect()
	return "%.0f,%.0f %.0fx%.0f" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _wrect(w: Window) -> String:
	return "%.0f,%.0f %.0fx%.0f" % [w.position.x, w.position.y, w.size.x, w.size.y]


## A Control inside an embedded subwindow reports its rect in that window's own space, so a button
## is inside the canvas only when the dialog's own position is added to it first.
func _on_canvas(c: Control) -> bool:
	var r: Rect2 = c.get_global_rect()
	var moved := Rect2(Vector2(_dialog.position) + r.position, r.size)
	return Rect2(Vector2.ZERO, Vector2(_size)).encloses(moved)


func _report() -> void:
	var win: Rect2 = Rect2(Vector2.ZERO, Vector2(_dialog.size))
	print("FIT canvas=%dx%d window=%s state=%s lang=%s" % [_size.x, _size.y,
			str(DisplayServer.window_get_size()), _state, _lang])
	print("FIT dialog visible=%s rect=%s min_size=%s" % [str(_dialog.visible), _wrect(_dialog),
			str(_dialog.min_size)])
	var body: Control = _dialog.get("_scroll")
	if body != null:
		print("FIT scroll visible=%s rect=%s" % [str(body.visible), _rect(body)])
	var blabel: Label = _dialog.get("_body_label")
	var bodybox: Control = _dialog.get("_body")
	if blabel != null and bodybox != null:
		print("FIT body rect=%s min=%s | body_label rect=%s min=%s lines=%d" % [_rect(bodybox),
				str(bodybox.get_combined_minimum_size()), _rect(blabel),
				str(blabel.get_minimum_size()), blabel.get_line_count()])
	var box: Control = _dialog.get("_box")
	if box != null:
		print("FIT box visible=%s rect=%s" % [str(box.visible), _rect(box)])
	var label: Label = _dialog.get_label()
	print("FIT dialog_label visible=%s rect=%s text_len=%d" % [str(label.visible), _rect(label),
			label.text.length()])
	var ok_button := _dialog.get_ok_button()
	print("FIT ok_button rect=%s in_dialog=%s in_canvas=%s" % [_rect(ok_button),
			str(win.encloses(_rect2(ok_button))), str(_on_canvas(ok_button))])
	var i := 0
	for b in _dialog.get_ok_button().get_parent().get_children():
		if b is Button:
			var btn := b as Button
			print("FIT action_button[%d] '%s' action=%s rect=%s in_dialog=%s in_canvas=%s" % [i,
					btn.text, str(btn.get_meta("action", "")), _rect(btn),
					str(win.encloses(_rect2(btn))), str(_on_canvas(btn))])
			i += 1
	# The pointer test: warp a real pointer onto the last action button and ask the dialog which
	# control it reports there. Out of the window, covered, or clipped all answer something else.
	var bar: Node = _dialog.get_ok_button().get_parent()
	for b in bar.get_children():
		if not (b is Button):
			continue
		var btn := b as Button
		var at: Vector2 = Vector2(_dialog.position) + btn.get_global_rect().get_center()
		Input.warp_mouse(at)
		await _frames(3)
		var hovered: Control = _dialog.gui_get_hovered_control()
		_check(hovered == btn, "the pointer at %s reaches '%s' (got %s)" % [str(at), btn.text,
				(str(hovered.name) + " '" + (hovered as Button).text + "'") if hovered is Button else str(hovered)])
	if _tree:
		_dump(_dialog, 0)


func _rect2(c: Control) -> Rect2:
	return c.get_global_rect()


func _dump(n: Node, depth: int) -> void:
	var pad := "  ".repeat(depth)
	if n is Control:
		var c := n as Control
		print("TREE %s%s <%s> vis=%s rect=%s min=%s" % [pad, c.name, c.get_class(),
				str(c.visible), _rect(c), str(c.get_combined_minimum_size())])
	else:
		print("TREE %s%s <%s>" % [pad, n.name, n.get_class()])
	for child in n.get_children(true):
		_dump(child, depth + 1)
