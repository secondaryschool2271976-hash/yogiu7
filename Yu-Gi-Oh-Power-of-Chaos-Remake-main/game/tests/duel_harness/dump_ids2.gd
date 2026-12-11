extends Node
func _ready():
	Paths.data_dir = OS.get_environment("DATA")
	CardDB.load_db()
	for id in [2658,2666,2673,2679,2680,2704,2718,2719,2720,2724,2725,2729,2736,2737,2743,2747,2748,2752]:
		var c := CardDB.by_id(id)
		var d := ""
		for k in c.keys():
			if str(k).begins_with("desc") or str(k).find("text") >= 0 or str(k).find("effect") >= 0:
				d += " [" + str(k) + "]"
		print("IDS ", id, " | ", CardDB.text(c, "names", "ara"), " | ", CardDB.text(c, "names", "eng"), " | ", CardDB.text(c, "descs", "ara").replace("\n", " "), " |", d)
	get_tree().quit()
