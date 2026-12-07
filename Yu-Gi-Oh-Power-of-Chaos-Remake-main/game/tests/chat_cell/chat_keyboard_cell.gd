extends Node
## The chat panel must hand the keyboard back when it closes.
##
## A focused LineEdit keeps the Android soft keyboard up, and a keyboard sitting over the board
## swallows the taps meant for the duel. The panel gets this right today by hiding itself: Godot
## releases focus when a Control becomes invisible, the box is a child of the hidden panel, and the
## keyboard height is only read while the panel is open (duel_chat_panel.gd:411). None of that can be
## seen on the rig - there is no virtual keyboard, and an IME's own behaviour on focus exit cannot be
## observed from here at all - so this is a guard, not a proof: it pins the behaviour the device
## depends on, so the next change to _toggle() cannot break it silently.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_keyboard_cell.tscn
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

func _run() -> void:
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	_panel._toggle()                      # open, as a player has it while typing
	await _frames(2)
	var edit: LineEdit = _panel.get("_edit")
	edit.grab_focus()
	edit.text = "hola"
	await _frames(3)
	_check("the chat box takes the focus while the panel is open", edit.has_focus(),
			"focus=%s" % str(edit.has_focus()))

	_panel._toggle()                      # close: the player's second tap on the bubble
	await _frames(3)
	_check("closing the chat drops the focus", not edit.has_focus(), "focus=%s" % str(edit.has_focus()))
	var shown: PanelContainer = _panel.get("_panel")
	_check("closing the chat hides the panel and closes the gate that polls the keyboard",
			not bool(_panel.get("_open")) and shown != null and not shown.visible,
			"open=%s visible=%s" % [str(_panel.get("_open")), str(shown.visible if shown != null else "n/a")])
	_check("the typed text is still in the box after closing", edit.text == "hola", "text=%s" % edit.text)

	print("KEYBOARD: done, %d failed of %d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
