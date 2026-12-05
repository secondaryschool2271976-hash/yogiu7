extends SceneTree
func _copy(p: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f in DirAccess.get_files_at(p):
		var b := FileAccess.get_file_as_bytes(p.path_join(f))
		var out := FileAccess.open(dst.path_join(f), FileAccess.WRITE)
		if out == null: continue
		out.store_buffer(b); out.close()
	for d in DirAccess.get_directories_at(p):
		_copy(p.path_join(d), dst.path_join(d))
func _init() -> void:
	print("mount=", ProjectSettings.load_resource_pack("/downloads/YU_GI_OH_DATA.pck", true))
	_copy("res://data", "/tmp/pckdata")
	quit()
