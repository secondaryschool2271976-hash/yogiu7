extends Node
## The duel chat box has to take the keyboard from the tap that means "I want to type", and the
## panel has to stay usable while the keyboard is up. Nothing else may happen when the panel opens.
##
## WHY THE TAP IS THE ARM THAT MATTERS. On Android the soft keyboard is raised by the engine from a
## LineEdit in one of two places: NOTIFICATION_FOCUS_ENTER calls _edit(virtual_keyboard_show_on_focus)
## and a mouse release inside the box calls show_virtual_keyboard() (line_edit.cpp:613, 1680 in
## 4.7-stable). What the engine will NOT do is raise it again for a box that already holds the focus,
## and this project measured that on a phone (scenes/deck_editor/deck_code_dialog.gd:414): the player
## taps the field, nothing happens, and he has no way to type. So the panel has to ask for itself,
## on the tap, every time - and that is what the arms below pin.
##
## WHAT IS DELIBERATELY NOT HERE. The panel must not take the focus or raise the keyboard when it
## opens. 30f4f780 did that and it is the change that was reverted: on a phone the IME came up over
## the duel the moment the chat was opened. The arm "opening the panel takes no focus and asks for no
## keyboard" is the guard against that coming back.
##
## A tap is driven the way the game drives it: normal_duel.chat_mobile_touch, on press and on release,
## calls handle_touch and then pushes a synthetic left click into the viewport. _tap_box() and
## _tap_bubble() below are that body, so the arms measure the path a finger takes, not a call to the
## function under test.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_touch_cell.tscn
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")

var _fails := 0
var _checks := 0
var _panel: CanvasLayer
var _finger := -1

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

## The synthetic click normal_duel._chat_forward_click pushes for a touch that landed on the chat.
func _forward(point: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.device = InputEvent.DEVICE_ID_EMULATION
	get_viewport().push_input(click, true)

## The body of normal_duel.chat_mobile_touch for one touch: press and release, both on the panel.
func _touch(point: Vector2, index: int) -> void:
	_finger = index
	_panel.handle_touch(point, true)
	_forward(point, true)
	_finger = -1
	_panel.handle_touch(point, false)
	_forward(point, false)

func _run() -> void:
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	var edit: LineEdit = _panel.get("_edit")
	var shown: PanelContainer = _panel.get("_panel")
	var button: Button = _panel.get("_button")
	_check("the panel starts closed and out of the way", shown != null and not shown.visible)

	# ---- the bubble -------------------------------------------------------
	# A touch on the bubble, driven as the game drives it. This is also the answer to "can the chat
	# still open at all": it is the same press and release that were forwarded before the change.
	_touch(button.get_global_rect().get_center(), 0)
	await _frames(3)
	_check("a tap on the bubble opens the panel", bool(_panel.get("_open")) and shown.visible,
			"open=%s visible=%s" % [str(_panel.get("_open")), str(shown.visible)])
	_check("opening the panel takes no focus by itself", not edit.has_focus(),
			"focus=%s" % str(edit.has_focus()))
	_check("opening the panel asks for no keyboard", int(_panel.get("_keyboard_shown")) == 0,
			"asked=%d" % int(_panel.get("_keyboard_shown")))
	_check("the open panel is the full height it has always been",
			is_equal_approx(shown.size.y, 584.0), "h=%s" % str(shown.size.y))

	# ---- the tap that means "I want to type" -------------------------------
	var box := edit.get_global_rect().get_center()
	_check("the box sits inside the rect the panel covers", _panel.covers(box),
			"box=%s panel=%s" % [str(edit.get_global_rect()), str(shown.get_global_rect())])
	_touch(box, 1)
	await _frames(2)
	_check("a tap on the box takes the focus", edit.has_focus(), "focus=%s" % str(edit.has_focus()))
	_check("a tap on the box asks for the keyboard", int(_panel.get("_keyboard_shown")) == 1,
			"asked=%d" % int(_panel.get("_keyboard_shown")))
	_check("a tap leaves the text alone", edit.text == "", "text=%s" % edit.text)

	# The player dismissed the IME with the back gesture; the box still holds the focus, so the
	# engine will not raise it again. This is the arm 1.6.4 and earlier failed on a phone.
	_touch(box, 2)
	await _frames(2)
	_check("a second tap on the box asks for the keyboard again",
			int(_panel.get("_keyboard_shown")) == 2 and edit.has_focus(),
			"asked=%d focus=%s" % [int(_panel.get("_keyboard_shown")), str(edit.has_focus())])

	# ---- the keyboard must not take the panel off the screen ---------------
	# The panel hangs from anchor_top 0 / anchor_bottom 1 with offset_top 8. Without a floor, a
	# keyboard taller than the window is worth lifts it past the screen and leaves a strip at its
	# own content minimum (125 px), with the chips and the box outside the usable area. These pairs
	# are real shapes: a landscape phone, a portrait phone, and a window already shortened by the IME.
	var smallest := 0.0
	var cases := [[1080, 480], [2400, 1200], [720, 340], [480, 600], [600, 700], [800, 300]]
	_panel.set_process(false)  # the panel re-applies the offset every frame; here the geometry is read
	for c: Array in cases:
		var lift: float = _panel._keyboard_lift(int(c[1]), int(c[0]))
		shown.offset_bottom = -8.0 - lift
		await _frames(1)
		var h: float = shown.size.y
		var inside: bool = shown.get_global_rect().has_point(edit.get_global_rect().get_center())
		smallest = h if smallest == 0.0 else minf(smallest, h)
		_check("keyboard %d px in a %d px window keeps the panel and its box on screen" % [int(c[1]), int(c[0])],
				h >= ChatPanel.MIN_PANEL_H - 0.5 and inside,
				"h=%.1f lift=%.1f inside=%s" % [h, lift, str(inside)])
	_check("no keyboard case can shrink the panel below its floor", smallest >= ChatPanel.MIN_PANEL_H - 0.5,
			"smallest=%.1f floor=%.1f" % [smallest, ChatPanel.MIN_PANEL_H])
	_panel.set_process(true)
	shown.offset_bottom = -8.0
	await _frames(1)

	# ---- closing ----------------------------------------------------------
	# The keyboard over the board would swallow the duel's own taps, so closing must hand it back.
	_touch(button.get_global_rect().get_center(), 3)
	await _frames(3)
	_check("a tap on the bubble closes the panel", not bool(_panel.get("_open")) and not shown.visible,
			"open=%s visible=%s" % [str(_panel.get("_open")), str(shown.visible)])
	_check("closing the panel drops the focus and hides the keyboard",
			not edit.has_focus() and int(_panel.get("_keyboard_hidden")) == 1,
			"focus=%s hidden=%d" % [str(edit.has_focus()), int(_panel.get("_keyboard_hidden"))])
	_check("closing leaves the panel where it opened", is_equal_approx(shown.offset_bottom, -8.0),
			"offset_bottom=%s" % str(shown.offset_bottom))

	print("CHAT TOUCH: done, %d failed of %d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
