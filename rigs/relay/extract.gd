extends SceneTree
## Extract res://data from a Godot pck to a plain folder for --data=.
var _n := 0

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var ok: bool = ProjectSettings.load_resource_pack("/tmp/data.pck", false)
	print("load_resource_pack=", ok)
	var has := DirAccess.open("res://data")
	print("res://data open=", has != null)
	_walk("res://data", "/tmp/data")
	print("EXTRACTED ", _n)
	quit(0)

func _walk(src: String, dst: String) -> void:
	var dir := DirAccess.open(src)
	if dir == null:
		print("!! no dir ", src)
		return
	DirAccess.make_dir_recursive_absolute(dst)
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if dir.current_is_dir():
			_walk(src.path_join(name), dst.path_join(name))
		else:
			var bytes := FileAccess.get_file_as_bytes(src.path_join(name))
			if bytes.size() > 0:
				var f := FileAccess.open(dst.path_join(name), FileAccess.WRITE)
				if f != null:
					f.store_buffer(bytes)
					f.close()
					_n += 1
		name = dir.get_next()
	dir.list_dir_end()
