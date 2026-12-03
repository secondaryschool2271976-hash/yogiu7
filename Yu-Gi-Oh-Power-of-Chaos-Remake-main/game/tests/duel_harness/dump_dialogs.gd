extends Node
func _ready():
	Paths.data_dir = OS.get_environment("DATA")
	for l in ["a", "e"]:
		Assets.lang = l
		var tv = Assets.dialog_texts(); print("type ", typeof(tv)); var t: Array = tv if tv is Array else []
		print("LANG ", l, " text_language=", Assets.text_language(), " n=", t.size())
		for i in [259, 260, 8, 101, 251, 258, 204, 235, 7, 9]:
			print("  ", i, ": ", t[i] if i < t.size() else "?")
	get_tree().quit()
