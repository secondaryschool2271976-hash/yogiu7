extends Node
## Dev tool (tests/ is excluded from builds): photograph the ONLINE edition picker and print every string it shows,
## so "no Joey in online" is a picture plus a list, not an assertion about the source.
##   godot --path game res://tests/online_picker_shot.tscn -- --data=... --shots=/abs/dir
## It instantiates the real hub script and drives the real picker panel (open_game_picker() is behind the login
## gate and there is no server session here, so the panel is shown directly; nothing about the panel is faked).

var _shots := "/tmp/online_picker"
var _hub: Node = null


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/online_picker")
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _texts(node: Node, out: Array) -> void:
	if node is Label or node is Button:
		var t: String = str(node.text).strip_edges()
		if t != "":
			out.append(t)
	for c in node.get_children():
		_texts(c, out)


func _run() -> void:
	var hub_script: Script = load("res://scenes/launcher/online_hub.gd")
	_hub = hub_script.new()
	add_child(_hub)
	await _frames(4)

	_hub._mode = "pick_game"
	_hub._backdrop.show()
	_hub._login_panel.hide()
	_hub._hub_panel.hide()
	_hub._picker_panel.show()
	_hub._refresh_picker_cards()
	await _frames(6)

	var path := "%s/online_picker.png" % _shots
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)

	var texts: Array = []
	_texts(_hub._picker_panel, texts)
	print("PICKER_TEXTS ", JSON.stringify(texts))
	var bad: Array = []
	for t in texts:
		var low: String = str(t).to_lower()
		if low.contains("joey") or str(t).contains("جوي"):
			bad.append(t)
	print("JOEY_TEXTS ", JSON.stringify(bad))
	print("CHECK cards=%d joey_mentions=%d" % [_hub._picker_cards_row.get_child_count(), bad.size()])
	get_tree().quit(0 if bad.is_empty() else 1)
