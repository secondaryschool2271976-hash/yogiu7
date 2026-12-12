extends Node
## The chat box has to take the focus the way a player's finger reaches it.
##
## On Android the soft keyboard comes up from a LineEdit for one of two reasons, both inside
## the engine: NOTIFICATION_FOCUS_ENTER calls _edit(virtual_keyboard_show_on_focus), and a
## mouse release inside the box calls show_virtual_keyboard() (line_edit.cpp:613, 1680 in
## 4.7-stable). A box that is drawn but never focused and never clicked is a box that never
## raises the keyboard: the player sees the messages, taps the field, nothing happens.
##
## Two arms, because the duel opens the panel with no finger involved:
##   1. _toggle() open (the bubble was tapped) -> the box must hold the focus by itself.
##   2. a tap on the box while it already holds the focus -> the panel must ask for the
##      keyboard again. Godot does not do it for a box that is already focused
##      (scenes/deck_editor/deck_code_dialog.gd:414 measured this on Android: "un LineEdit
##      que ya tiene el foco no reacciona a otro grab_focus, y en Android el teclado no
##      vuelve a salir").
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_touch_cell.tscn
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")

var _fails := 0
var _checks := 0
var _panel: CanvasLayer

func _ready() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

## The click normal_duel._chat_forward_click pushes into the viewport for a touch that
## landed on the panel: press and release, left button, at the point in panel coordinates.
func _tap(point: Vector2) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.global_position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.device = InputEvent.DEVICE_ID_EMULATION
		get_viewport().push_input(click, true)

func _run() -> void:
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	var edit: LineEdit = _panel.get("_edit")
	var shown: PanelContainer = _panel.get("_panel")
	var button: Button = _panel.get("_button")
	_check("the panel starts closed and out of the way", shown != null and not shown.visible)

	# Arm 1: the bubble is tapped, the panel opens. No finger on the field yet.
	button.pressed.emit()
	await _frames(3)
	_check("the bubble opens the panel", bool(_panel.get("_open")) and shown.visible,
			"open=%s visible=%s" % [str(_panel.get("_open")), str(shown.visible)])
	_check("the chat box holds the focus as soon as the panel opens", edit.has_focus(),
			"focus=%s" % str(edit.has_focus()))
	_check("the panel asked for the keyboard when it opened", int(_panel.get("_keyboard_shown")) > 0,
			"asked=%d" % int(_panel.get("_keyboard_shown")))

	# Arm 2: the player taps the box itself, which already holds the focus. The engine does
	# nothing here; the panel has to ask again or the keyboard never comes back.
	var before := int(_panel.get("_keyboard_shown"))
	_panel.handle_touch(edit.get_global_rect().get_center(), true)
	_panel.handle_touch(edit.get_global_rect().get_center(), false)
	await _frames(3)
	_check("a tap on the box asks for the keyboard again", int(_panel.get("_keyboard_shown")) > before,
			"asked=%d before=%d" % [int(_panel.get("_keyboard_shown")), before])
	_check("a tap on the box keeps the focus and leaves the text alone",
			edit.has_focus() and edit.text == "", "focus=%s text=%s" % [str(edit.has_focus()), edit.text])

	# The box is reachable at all: the point the player taps is inside the panel the panel
	# claims to cover, which is what lets normal_duel forward the touch instead of the board
	# eating it.
	_check("the box sits inside the rect the panel covers", _panel.covers(edit.get_global_rect().get_center()),
			"box=%s panel=%s" % [str(edit.get_global_rect()), str(shown.get_global_rect())])

	# Closing must hand the keyboard back, or it sits over the board swallowing taps.
	button.pressed.emit()
	await _frames(3)
	_check("closing the panel drops the focus and hides the keyboard",
			not edit.has_focus() and int(_panel.get("_keyboard_hidden")) > 0,
			"focus=%s hidden=%d" % [str(edit.has_focus()), int(_panel.get("_keyboard_hidden"))])

	print("CHAT TOUCH: done, %d failed of %d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
