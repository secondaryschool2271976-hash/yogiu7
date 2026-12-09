extends SceneTree
## Throwaway: copy the bundled pack's data folder out to disk for the harness.

var _n := 0

func _init() -> void:
	var pck := "/tmp/poc.pck"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pck="):
			pck = a.substr(6)
	print("pack load ", ProjectSettings.load_resource_pack(pck, false))
	_walk("res://data", "/tmp/data")
	print("copied ", _n, " files")
	quit()

func _walk(src: String, dst: String) -> void:
	var d := DirAccess.open(src)
	if d == null:
		print("cannot open ", src)
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var s := src.path_join(name)
		var t := dst.path_join(name)
		if d.current_is_dir():
			_walk(s, t)
		else:
			DirAccess.make_dir_recursive_absolute(dst)
			var bytes := FileAccess.get_file_as_bytes(s)
			if bytes.size() > 0:
				var f := FileAccess.open(t, FileAccess.WRITE)
				if f != null:
					f.store_buffer(bytes)
					f.close()
					_n += 1
		name = d.get_next()
	d.list_dir_end()
