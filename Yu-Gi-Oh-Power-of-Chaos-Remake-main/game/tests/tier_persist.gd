extends Node
## Dev tool: the difficulty tier must survive a restart, in its own key, next to the progression.
##   godot --path game res://tests/tier_persist.tscn -- --storage=... --set=hard
##   godot --path game res://tests/tier_persist.tscn -- --storage=... --expect=hard


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	var set_to := _arg("set")
	var expect := _arg("expect")
	if set_to != "":
		LauncherSettings.set_offline_tier("yugi", set_to)
		LauncherSettings.set_offline_setup("yugi", "new", "", "")
		print("SET tier=%s prog=%s" % [LauncherSettings.get_offline_tier("yugi"), LauncherSettings.get_offline_progression("yugi")])
		get_tree().quit(0)
		return
	var tier := LauncherSettings.get_offline_tier("yugi")
	var prog := LauncherSettings.get_offline_progression("yugi")
	print("READ tier=%s prog=%s" % [tier, prog])
	var ok := tier == expect and prog == "new"
	print("PERSIST %s" % ("ok" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
