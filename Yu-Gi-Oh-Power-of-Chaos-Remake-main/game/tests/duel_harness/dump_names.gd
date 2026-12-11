extends Node
func _ready():
	Paths.data_dir = OS.get_environment("DATA")
	CardDB.load_db()
	var n := 0
	for id in range(0, 4000):
		var c := CardDB.by_id(id)
		if c.is_empty(): continue
		var an := CardDB.text(c, "names", "ara")
		var en := CardDB.text(c, "names", "eng")
		if an.begins_with("كتاب") or en.to_lower().begins_with("book of") or en.to_lower().find("spellbook") >= 0 or en.to_lower().find("lawbook") >= 0 or an.find("كتاب") >= 0:
			print("CARD ", id, " | ", an, " | ", en, " | ", CardDB.text(c, "descs", "ara").replace("\n", " "), " | ", CardDB.text(c, "descs", "eng").replace("\n", " "), " | ", str(c.get("prop", c.get("type", ""))).substr(0, 60))
			n += 1
	print("N=", n)
	get_tree().quit()
