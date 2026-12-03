extends SceneTree
func _init():
	print("load ", ProjectSettings.load_resource_pack(OS.get_environment("HOME") + "/data/YU_GI_OH_DATA.pck", false))
	var n := 0
	var stack := ["res://data"]
	if not DirAccess.dir_exists_absolute("res://data"):
		print("no res://data"); var d0 := DirAccess.open("res://"); print(d0.get_directories()); quit(); return
	while stack.size() > 0:
		var p: String = stack.pop_back()
		var d := DirAccess.open(p)
		for sub in d.get_directories(): stack.push_back(p + "/" + sub)
		for f in d.get_files():
			var rel := (p + "/" + f).substr(len("res://data/"))
			var dest := OS.get_environment("HOME") + "/data2/" + rel
			DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
			var o := FileAccess.open(dest, FileAccess.WRITE)
			o.store_buffer(FileAccess.get_file_as_bytes(p + "/" + f)); o.close(); n += 1
	print("extracted ", n)
	quit()
