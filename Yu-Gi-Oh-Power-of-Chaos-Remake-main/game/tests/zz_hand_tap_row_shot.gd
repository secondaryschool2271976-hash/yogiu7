extends Node2D
## Frames the WHOLE launcher settings panel at a phone aspect so the new hand-tap row
## «لمسة الكارت تفعّله» can be LOOKED AT: it is the last row of a hand-drawn positional list, and a
## one-row addition is exactly where a panel breaks two rows down. Prints the geometry it shows.
##   xvfb-run godot --path . res://tests/zz_hand_tap_row_shot.tscn -- --lang=a --size=540x960 --shot=/tmp/panel.png

var _controls: Node2D
var _lang := "a"
var _size := Vector2i(540, 960)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="): _lang = a.split("=")[1]
		elif a.begins_with("--size="):
			var p := a.split("=")[1].split("x")
			_size = Vector2i(int(p[0]), int(p[1]))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame


func _run() -> void:
	var root := get_tree().root
	var assets: Node = root.get_node("/root/Assets")
	assets.set("lang", _lang)
	root.size = _size
	root.content_scale_size = Vector2i(540, 600)
	_controls = load("res://scenes/launcher/launcher_controls.gd").new()
	root.add_child(_controls)
	await _frames(2)
	_controls._open_panel(true)
	await _frames(8)
	var panel: Rect2 = _controls._panel_rect()
	print("PANEL lang=%s canvas=%s panel=%s rows=%d" % [_lang, str(_size), str(panel), _controls._last_row() + 1])
	for row in _controls._last_row() + 1:
		print("PANEL row%d %s" % [row, str(_controls._row_rect(row))])
	print("PANEL labels=%s" % str(_controls.option_values()))
