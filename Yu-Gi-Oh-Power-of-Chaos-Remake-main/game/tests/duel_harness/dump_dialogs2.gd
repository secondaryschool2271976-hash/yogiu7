extends Node
func _ready():
	var raw = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HOME") + "/w/data_full/common/db/dlg_eng.json"))
	var ar = ArabicDialogs.localize_dialog_array(raw)
	for i in [197, 204, 258, 259, 260, 269, 8, 251, 235]:
		print("DLG ", i, " | ", raw[i], " | ", ar[i])
	get_tree().quit()
