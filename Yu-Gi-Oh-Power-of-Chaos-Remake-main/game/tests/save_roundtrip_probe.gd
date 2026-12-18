extends Node

func _ready() -> void:
	var mode := "write"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr("--mode=".length())
	var sd = get_node_or_null("/root/SaveData")
	sd.load_or_create()
	print("RT load_error=", sd.load_error)
	print("RT path=", sd.path())
	print("RT data_keys=", sd.data.size())
	print("RT version=", str(sd.data.get("version", "<none>")))
	print("RT patched_key=", str(sd.data.get("patched_by_patch", "<absent>")))
	if mode == "write":
		sd.data["roundtrip_marker"] = "base-write"
		sd.data["version"] = 2
		print("RT write_ok=", sd.save())
		print("RT write_marker=", str(sd.data.get("roundtrip_marker", "<none>")))
		print("RT after_save_patched_key=", str(sd.data.get("patched_by_patch", "<absent>")))
	else:
		print("RT read_marker=", str(sd.data.get("roundtrip_marker", "<none>")))
	get_tree().quit()
