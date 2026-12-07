extends Node
## Dev tool: photograph the duel screen to check the level badge's rect and its pixels.
## The runner lives under the root, not under this scene: Game.open_normal_duel replaces the
## current scene, which would free the probe before it could shoot.
##   godot --path game res://tests/duel_badge_shot.tscn -- --data=... --shots=/abs/dir --game=yugi


class Runner extends Node:
	var shots := "/tmp/badge"
	var game := "yugi"
	var wait := 150

	func go() -> void:
		Game.open_normal_duel(game)
		for i in wait:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var path := "%s/duel_%s.png" % [shots, game]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
		var badge := get_tree().root.find_child("DuelLevelBadge", true, false)
		if badge == null:
			print("BADGE absent")
		else:
			var c: Dictionary = badge.get_script().get_script_constant_map()
			print("BADGE pos=", badge.position, " w=", c.get("BADGE_WIDTH", -1),
					" text=", badge.call("text"))
		get_tree().quit()


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var r := Runner.new()
	r.shots = _arg("shots", "/tmp/badge")
	r.game = _arg("game", "yugi")
	r.wait = int(_arg("wait", "150"))
	DirAccess.make_dir_recursive_absolute(r.shots)
	get_tree().root.add_child.call_deferred(r)
	r.go.call_deferred()
