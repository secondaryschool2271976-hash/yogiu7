extends Node
## Dev tool: photograph the online hub's duel tab, so the classic LAN button is a picture and a
## list of the strings on it, not an assertion about the source.
##   godot --path game res://tests/online_hub_lan_shot.tscn -- --data=... --shot=/abs/file.png
## It instantiates the real hub script and drives the real duel tab. There is no server session
## here, so the panel is shown directly; nothing inside the panel is faked.

var _shot := "/tmp/online_hub_duel.png"
var _hub: Node = null


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot = _arg("shot", "/tmp/online_hub_duel.png")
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
	_hub = load("res://scenes/launcher/online_hub.gd").new()
	add_child(_hub)
	await _frames(4)

	_hub._mode = "hub"
	_hub._backdrop.show()
	_hub._login_panel.hide()
	_hub._hub_panel.show()
	_hub._switch_tab("duel")
	await _frames(8)

	# The wifi card sits below the fold; scroll to the bottom so the shot shows it.
	var scrolled := false
	for c in _hub._hub_content.get_children():
		if c is ScrollContainer:
			c.scroll_vertical = 100000
			scrolled = true
	await _frames(6)
	print("SCROLLED ", scrolled)

	# Press the real host control when asked, so the shot shows the address line a guest gets.
	if _arg("press", "1") == "1":
		_hub._on_duel_lan_host_pressed()
	await _frames(6)
	print("HOST_STATUS ", str(_hub._duel_lan_status.text))
	print("HOST_BTN ", str(_hub._duel_lan_host_btn.text), " hosting=", str(_hub._lan_hosting))

	get_viewport().get_texture().get_image().save_png(_shot)
	print("SHOT ", _shot)

	var texts: Array = []
	_texts(_hub._hub_panel, texts)
	print("HUB_TEXTS ", JSON.stringify(texts))
	var btn: Button = _hub._duel_classic_lan_btn
	print("CLASSIC_BTN present=%s visible=%s text=[%s]" % [
			str(btn != null), str(btn != null and btn.is_visible_in_tree()), str(btn.text) if btn != null else ""])
	print("CHECK classic_label_in_texts=%s" % str(texts.has(str(btn.text)) if btn != null else "false"))
	get_tree().quit(0)
