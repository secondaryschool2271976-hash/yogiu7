extends SceneTree
## Synthetic repro for the 3x duel record: record_result writes ONE shared count into all three title
## rows, so a real 30/11 shows up as three rows of 30/11. The payload used to SUM the rows and send
## 90/33 to the relay. This seeds the three rows and prints what the payload reports.
##   godot --headless --path . --script res://tests/repro_duel_record_once.gd
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var sd: Node = root.get_node("/root/SaveData")
	var row := {"wins": 30, "losses": 11, "draws": 0}
	sd.data["stats"] = {"yugi": row.duplicate(true), "kaiba": row.duplicate(true), "joey": row.duplicate(true)}
	var on: Node = root.get_node_or_null("/root/Online")
	if on == null:
		print("REPRO no Online autoload")
		quit(2)
		return
	var payload: Dictionary = on._build_collection_payload()
	var st: Dictionary = payload.get("stats", {})
	var w: int = int(st.get("wins", -1))
	var l: int = int(st.get("losses", -1))
	print("REPRO rows=3x30/11 payload_wins=%d payload_losses=%d" % [w, l])
	print("REPRO VERDICT %s" % ("CORRECT (30/11)" if w == 30 and l == 11 else "INFLATED (expected 30/11)"))
	quit(0)
