extends SceneTree
func _initialize() -> void:
	await process_frame
	var bad := 0
	var total := 0
	var stack := ["res://"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		var dir := DirAccess.open(d)
		if dir == null: continue
		dir.list_dir_begin()
		var n := dir.get_next()
		while n != "":
			if n.begins_with("."):
				n = dir.get_next(); continue
			var p := d.path_join(n)
			if dir.current_is_dir():
				stack.append(p)
			elif n.ends_with(".gd"):
				total += 1
				var r := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_REUSE)
				if r == null:
					bad += 1
					print("BAD ", p)
			n = dir.get_next()
		dir.list_dir_end()
	print("load scan: %d scripts, %d failed" % [total, bad])
	quit(0 if bad == 0 else 1)
