extends Node
func _ready():
	Paths.data_dir = OS.get_environment("DATA")
	CardDB.load_db()
	for id in [1079, 960, 641, 1080]:
		var c := CardDB.by_id(id)
		print("ID ", id, " | ", CardDB.text(c, "names", "eng"), " | ", CardDB.text(c, "descs", "eng").replace("\n", " "))
	get_tree().quit()
