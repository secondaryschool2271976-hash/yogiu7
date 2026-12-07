extends SceneTree
## One-shot dev helper: copy the pack's card DB out to disk for the deck generator.

func _init() -> void:
	var pck := "/tmp/b100/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/bundled_data.pck"
	print("pack load ", ProjectSettings.load_resource_pack(pck, false))
	var p := "res://data/common/db/cards.json"
	print("exists ", FileAccess.file_exists(p))
	var t := FileAccess.get_file_as_string(p)
	print("len ", t.length())
	DirAccess.make_dir_recursive_absolute("/tmp/data/data/common/db")
	var f := FileAccess.open("/tmp/data/data/common/db/cards.json", FileAccess.WRITE)
	f.store_string(t)
	f.close()
	print("wrote /tmp/data/data/common/db/cards.json")
	quit()
