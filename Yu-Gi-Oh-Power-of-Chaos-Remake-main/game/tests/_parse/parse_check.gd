extends SceneTree

func _initialize() -> void:
	var targets: Array = []
	for a in OS.get_cmdline_user_args():
		targets.append(a)
	var bad := 0
	for p in targets:
		var res = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res == null:
			print("PARSE_FAIL ", p)
			bad += 1
		else:
			print("PARSE_OK ", p)
	print("PARSE_SUMMARY bad=", bad, " total=", targets.size())
	quit(1 if bad > 0 else 0)
