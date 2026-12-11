extends Node
## Dev tool (scaffolding): a hub tab signed in as a guest against a local relay, with diagnostics that
## say where the deck count and the record come from at the moment the row is drawn.
##   godot --path game res://tests/hub_tab_signed_in.tscn -- --data=... --save=DIR --storage=DIR \
##       --relay=http://127.0.0.1:PORT --tab=profile --png=/abs/f.png --lang=a [--nologin=1] [--peer=ID]

var _shot := "/tmp/hub_tab.png"
var _relay := "http://127.0.0.1:8129"
var _lang := "a"
var _tab := "profile"
var _peer := ""
var _longname := false
var _nologin := false
var _hub: Node = null


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot = _arg("png", _shot)
	_relay = _arg("relay", _relay)
	_lang = _arg("lang", _lang)
	_tab = _arg("tab", _tab)
	_peer = _arg("peer", _peer)
	_nologin = _arg("nologin", "0") == "1"
	_longname = _arg("longname", "0") == "1"
	_run.call_deferred()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _texts(node: Node, out: Array) -> void:
	if node is Label or node is Button:
		var t: String = str(node.text).strip_edges()
		if t != "":
			out.append(t)
	for c in node.get_children():
		_texts(c, out)


func _deck_state(tag: String) -> void:
	var path: String = Paths.save_dir.path_join("system.json")
	var on_disk := "absent"
	if FileAccess.file_exists(path):
		on_disk = "%d bytes" % FileAccess.get_file_as_string(path).length()
	var od: Variant = SaveData.data.get("online_deck", null)
	var main_n := 0
	if od is Dictionary:
		main_n = ((od as Dictionary).get("main", []) as Array).size()
	print("STATE %s save_dir=%s system.json=%s deck_count=%d online_deck_main=%d record=%s profile_stats=%s" % [
		tag, Paths.save_dir, on_disk, SaveData.online_deck_main_count(), main_n,
		str(SaveData.shared_record()),
		str((Online.profile.get("stats", {}) as Dictionary)) if is_instance_valid(Online) else "no-online"])


func _run() -> void:
	Assets.lang = _lang
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	await _wait(0.4)
	_deck_state("BOOT")
	if not _nologin:
		Online.set_server_url(_relay)
		var login: Dictionary = await Online.login_guest("Watcher")
		print("LOGIN_OK ", bool(login.get("ok", false)), " id=", str((login.get("player", {}) as Dictionary).get("playerId", "")))
		await _wait(2.5)
		_deck_state("POST_LOGIN")
	_hub = load("res://scenes/launcher/online_hub.gd").new()
	add_child(_hub)
	await _wait(0.6)
	_hub._mode = "hub"
	_hub._backdrop.show()
	_hub._login_panel.hide()
	_hub._hub_panel.show()
	if _longname and is_instance_valid(Online):
		Online.display_name = "Tournamentist 900"
	_hub._switch_tab(_tab)
	await _wait(2.0)
	_deck_state("AT_DRAW")
	if _peer != "":
		_hub._open_profile_by_id(_peer)
		print("PEER_OPENED ", _peer)
		await _wait(2.5)
	var texts: Array = []
	_texts(_hub._hub_content, texts)
	print("TEXTS ", texts)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot)
	print("SHOT ", _shot, " ", img.get_size())
	get_tree().quit(0)
