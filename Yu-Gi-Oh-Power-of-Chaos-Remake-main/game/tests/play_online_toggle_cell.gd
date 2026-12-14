extends Node
## Cell: the top-bar toggle really changes the launch answer, and the setting the rest of the game
## reads follows it - both directions, and on disk. Headless: no relay, no rendering.
##
##   godot --headless --path . res://tests/play_online_toggle_cell.tscn

var _fail := 0


func _check(name: String, ok: bool, detail: String) -> void:
	print("%s %s%s" % ["CHECK ok  " if ok else "CHECK FAIL", name, (" [" + detail + "]") if detail != "" else ""])
	if not ok:
		_fail += 1


func _ready() -> void:
	Online.server_url = "http://127.0.0.1:9"
	Online.token = "cell-token"
	Online.player_id = "469534"
	Online.display_name = "عبدالرحمن"
	Online.auth_provider = "guest"
	Online.startup_prompt_dismissed = true
	Assets.lang = "a"
	var menu: Node = load("res://scenes/launcher/launcher_android.gd").new()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	Online.set_online_available(true)
	menu.call("_refresh_online_controls")
	await get_tree().process_frame
	var btn: Button = menu.get("_play_online_button")
	# Visibility is gated on a real display server, like the rest of the bar, so the cell asks only that
	# the control exists and is wired: a headless box has no bar to put it in.
	_check("the toggle is in the bar", btn != null, "" if btn != null else "missing")
	if btn == null:
		print("CELL RESULT: FAIL (%d failed)" % _fail)
		get_tree().quit(1)
		return
	_check("it starts on the launch answer", Online.play_online_this_session == true, str(Online.play_online_this_session))
	_check("the word on it is the state", btn.text.contains("نعم"), btn.text)
	btn.pressed.emit()
	await get_tree().process_frame
	_check("pressing it turns online play off", Online.play_online_this_session == false, str(Online.play_online_this_session))
	_check("the game's own setting follows", LauncherSettings.online_available == false, str(LauncherSettings.online_available))
	_check("the word changes with it", btn.text.contains("لا"), btn.text)
	btn.pressed.emit()
	await get_tree().process_frame
	_check("pressing it again turns it back on", Online.play_online_this_session == true, str(Online.play_online_this_session))
	_check("and the setting follows back", LauncherSettings.online_available == true, str(LauncherSettings.online_available))
	var cfg := ConfigFile.new()
	cfg.load(str(Paths.settings_path()))
	_check("the answer is on disk", bool(cfg.get_value("online", "online_available", false)) == true,
			str(cfg.get_value("online", "online_available", "<absent>")))
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fail == 0 else "FAIL", _fail])
	get_tree().quit(0 if _fail == 0 else 1)
