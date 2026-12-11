extends Node
## Dev tool: photograph the duel board with a card really hovered, to judge the level badge
## against the detail panel at its FULLEST (name, type, effect text, ATK/DEF), not empty.
## The runner lives under the root: Game.open_normal_duel replaces the current scene, which
## would free a probe parented to it.
##   godot --path game res://tests/duel_badge_shot.tscn -- --data=... --shots=/abs/dir --game=yugi --hover=1 --size=800x600
## Prints the hovered card id and its detail text, and exits 1 if no hover ever registered.


class Runner extends Node:
	var shots := "/tmp/badge"
	var game := "yugi"
	var lang := ""
	var wait := 120
	var hover := true
	var size := ""
	var force := 0
	var ok := 0

	func _duel() -> Node:
		# open_normal_duel no fija current_scene: se busca por capacidad, no por nombre.
		for n in get_tree().root.get_children():
			if n.has_method("_set_preview"):
				return n
		return null

	func go() -> void:
		if lang != "":
			Assets.set_language(lang)
		Game.open_normal_duel(game)
		for i in wait:
			await get_tree().process_frame
		var duel := _duel()
		for tries in 20:
			if duel != null:
				break
			for f in 10:
				await get_tree().process_frame
			duel = _duel()
		if duel == null:
			print("!! NO DUEL SCENE (root children: ", get_tree().root.get_children(), ")")
			get_tree().quit(1)
			return
		var tag := "w%d" % get_viewport().get_visible_rect().size.x
		if not hover:
			await _shoot(duel, "%s_plain" % tag, "no hover")
		else:
			var count := 5
			for i in count:
				var canvas: Vector2 = DuelGeometry.hand(0, i, count)
				for off in [Vector2(20, 24), Vector2(20, 8), Vector2(16, 16)]:
					Input.warp_mouse(get_viewport().get_final_transform() * (canvas + off))
					for f in 18:
						await get_tree().process_frame
					if int(duel.get("_preview_card_id")) > 0:
						break
				var id := int(duel.get("_preview_card_id"))
				if id <= 0:
					print("!! HOVER %d did not register (preview id -1)" % i)
					continue
				var text: String = str(duel.get("_description").text).replace("\n", " / ")
				print("HOVER %d card=%d text=%s" % [i, id, text.substr(0, 90)])
				await _shoot(duel, "%s_hand%d" % [tag, i], "card %d" % id)
				ok += 1
		if ok == 0 and force > 0:
			duel.call("_set_preview", force)
			for f in 20:
				await get_tree().process_frame
			print("FORCED card ", force, " ", str(duel.get("_description").text).substr(0, 60))
			await _shoot(duel, tag + "_forced", "forced card")
			ok += 1
		print("DONE shots=%d ok=%d" % [ok, ok])
		get_tree().quit(0 if ok > 0 or not hover else 1)

	func _shoot(duel: Node, name: String, why: String) -> void:
		var badge := get_tree().root.find_child("DuelLevelBadge", true, false)
		var rect := "absent"
		if badge != null:
			var c: Dictionary = badge.get_script().get_script_constant_map()
			rect = "%s %sx%s" % [badge.position, c.get("BADGE_WIDTH", -1), c.get("HEIGHT", -1)]
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s.png" % [shots, name]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_size(), " badge=", rect, " why=", why)
		ok += 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		if parts.size() == 2:
			DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))
			get_tree().root.size = Vector2i(int(parts[0]), int(parts[1]))
	var r := Runner.new()
	r.shots = _arg("shots", "/tmp/badge")
	r.game = _arg("game", "yugi")
	r.wait = int(_arg("wait", "120"))
	r.hover = _arg("hover", "1") == "1"
	r.force = int(_arg("force", "0"))
	r.lang = _arg("lang", "")
	DirAccess.make_dir_recursive_absolute(r.shots)
	get_tree().root.add_child.call_deferred(r)
	r.go.call_deferred()
