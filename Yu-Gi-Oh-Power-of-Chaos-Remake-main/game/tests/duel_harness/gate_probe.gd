extends Node
func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback
func _ready() -> void:
	_run.call_deferred()
func _scr() -> String:
	var s = Game._screen
	return s.get_script().resource_path if s != null and s.get_script() != null else "none"
func _run() -> void:
	var game := _arg("game", "yugi")
	Paths.data_dir = _arg("data")
	await get_tree().process_frame
	LauncherSettings.fast_play = true
	print("GATE game=", game, " has_game=", Paths.has_game(game))
	var title_ok := false
	if _arg("title", "1") == "1":
		Game.open_title(game)
		for i in 60:
			await get_tree().process_frame
		print("GATE title screen=", _scr())
		title_ok = _scr().ends_with("title_screen.gd")
		print("GATE title_ok=", title_ok)
	if _arg("duel", "1") == "1":
		if _arg("direct","0") == "1":
			Game.rival_deck = Game.choose_rival_deck(game)
			Game.open_normal_duel(game, 1)
		else:
			Game.start_normal_duel(game)
		for i in int(_arg("frames", "900")):
			await get_tree().process_frame
			if i % 300 == 0:
				print("GATE frame ", i, " screen=", _scr())
		var scr = Game._screen
		print("GATE duel screen=", _scr(), " has_duel=", scr != null and scr.get("_duel") != null)
	print("GATE done game=", game)
	get_tree().quit(0)
